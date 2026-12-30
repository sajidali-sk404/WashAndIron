// The API's front door: routing, CORS, files and the calls to outside services.
import { createHmac, timingSafeEqual } from "node:crypto";
import { Fail, sha256, secretToken } from "./core.ts";
import type { Reply } from "./db.ts";
import type { Env } from "./env.ts";
import { fileStore } from "./files.ts";
import { placesProvider } from "./providers/places.ts";
import { z } from "./valid.ts";

export { Laundry } from "./db.ts";

/** One company, one database. Placed as near Saudi Arabia as Cloudflare allows (a hint, not a guarantee). */
const database = (env: Env) => env.DB.get(env.DB.idFromName("main"), { locationHint: "me" });

const STATUS: Record<string, number> = { not_allowed: 403, signed_out: 401, not_found: 404, too_many_codes: 429, internal_error: 500 };
const error = (code: string, status = STATUS[code] ?? 400) => Response.json({ error: { code } }, { status });
const send = (reply: Reply) => "error" in reply
  ? Response.json(reply, { status: STATUS[reply.error.code] ?? 400 })
  : Response.json(reply);

const bearer = (request: Request) => /^Bearer (.+)$/.exec(request.headers.get("Authorization") ?? "")?.[1] ?? null;
const sign = (env: Env, value: string) => createHmac("sha256", env.TOKEN_SECRET).update(value).digest("base64url");
const signed = (env: Env, value: string, signature: string) => {
  const want = Buffer.from(sign(env, value)), got = Buffer.from(signature);
  return want.length === got.length && timingSafeEqual(want, got);
};

const BUCKETS: Record<string, { type: string; max: number; path: RegExp; magic: (b: Uint8Array) => boolean }> = (() => {
  const uuid = "[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}";
  const jpeg = { type: "image/jpeg", max: 5_242_880, path: new RegExp(`^${uuid}/${uuid}/${uuid}\\.jpg$`),
    magic: (b: Uint8Array) => b[0] === 0xff && b[1] === 0xd8 && b[2] === 0xff };
  return {
    "item-photos": jpeg, "issue-photos": jpeg,
    catalogue: { type: "image/webp", max: 2_097_152, path: new RegExp(`^${uuid}/${uuid}\\.webp$`),
      magic: (b) => String.fromCharCode(...b.slice(0, 4)) === "RIFF" && String.fromCharCode(...b.slice(8, 12)) === "WEBP" },
  };
})();

async function files(request: Request, env: Env, url: URL, bucket: string, path: string): Promise<Response> {
  const rule = BUCKETS[bucket];
  if (!rule || !rule.path.test(path)) return error("not_found");
  const key = `${bucket}/${path}`;
  const store = fileStore(env, () => database(env));
  if (request.method === "GET") {
    if (bucket !== "catalogue") {
      const expires = url.searchParams.get("expires") ?? "";
      if (Number(expires) < Date.now() / 1000 || !signed(env, `${key}:${expires}`, url.searchParams.get("signature") ?? "")) return error("not_allowed");
    }
    const file = await store.get(key);
    if (!file) return error("not_found");
    return new Response(file.body as BodyInit, { headers: { "Content-Type": rule.type, "X-Content-Type-Options": "nosniff",
      "Cache-Control": bucket === "catalogue" ? "public, max-age=31536000, immutable" : "private, no-store" } });
  }
  if (request.method === "DELETE") {
    // Pickup and issue photos are evidence: no client can remove them.
    if (bucket !== "catalogue") return error("not_allowed");
    const allowed = await database(env).canUpload(bearer(request), bucket, path);
    if ("error" in allowed) return send(allowed);
    await store.delete(key);
    return Response.json({ data: null });
  }
  if (request.method !== "PUT") return error("not_found");
  const allowed = await database(env).canUpload(bearer(request), bucket, path);
  if ("error" in allowed) return send(allowed);
  if (Number(request.headers.get("Content-Length") ?? 0) > rule.max) return error("file_too_large", 413);
  const body = new Uint8Array(await request.arrayBuffer());
  if (body.length > Math.min(rule.max, store.max)) return error("file_too_large", 413);
  if (!rule.magic(body)) return error("invalid_input");
  // Never overwrite: a retake is a new file.
  const stored = await store.put(key, body, rule.type, (request.headers.get("X-Captured-At") ?? "").slice(0, 40));
  return stored ? Response.json({ data: null }) : error("already_exists", 409);
}

/** Signed links last minutes. */
async function signLinks(request: Request, env: Env, origin: string): Promise<Response> {
  const body = z.object({ bucket: z.enum(["item-photos", "issue-photos"]), paths: z.array(z.string().max(200)).max(300) }).parse(await request.json());
  const reply = (await (database(env) as any).canRead(bearer(request), body.bucket, body.paths)) as Reply;
  if ("error" in reply) return send(reply);
  const expires = Math.floor(Date.now() / 1000) + 600;
  return Response.json({ data: (reply.data as string[]).map((path) => ({
    path, url: `${origin}/files/${body.bucket}/${path}?expires=${expires}&signature=${sign(env, `${body.bucket}/${path}:${expires}`)}`,
  })) });
}

const allowedRedirect = (env: Env, target: string) =>
  env.APP_REDIRECTS.split(",").includes(target.split("?")[0])
  || env.WEB_ORIGINS.split(",").some((o) => target.startsWith(`${o}/auth/callback`));

async function google(request: Request, env: Env, url: URL): Promise<Response> {
  if (!env.GOOGLE_CLIENT_ID || !env.GOOGLE_SECRET) return error("google_failed");
  const callback = `${url.origin}/auth/google/callback`;
  if (url.pathname === "/auth/google") {
    const redirect = url.searchParams.get("redirect") ?? "", challenge = url.searchParams.get("challenge") ?? "";
    if (!allowedRedirect(env, redirect) || !/^[0-9a-f]{64}$/.test(challenge)) return error("invalid_input");
    const nonce = secretToken();
    const payload = Buffer.from(JSON.stringify({ redirect, challenge, nonce: sha256(nonce), expires: Date.now() + 600_000 })).toString("base64url");
    const next = new URL("https://accounts.google.com/o/oauth2/v2/auth");
    next.search = String(new URLSearchParams({ client_id: env.GOOGLE_CLIENT_ID, redirect_uri: callback, response_type: "code",
      scope: "openid email profile", state: `${payload}.${sign(env, payload)}` }));
    return new Response(null, { status: 302, headers: { Location: next.toString(),
      // Ties the answer to the browser that asked.
      "Set-Cookie": `wi_oauth=${nonce}; Path=/auth/google; Max-Age=600; HttpOnly; SameSite=Lax${url.protocol === "https:" ? "; Secure" : ""}` } });
  }
  const [payload, signature = ""] = (url.searchParams.get("state") ?? "").split(".");
  if (!payload || !signed(env, payload, signature)) return error("google_failed");
  const state = JSON.parse(Buffer.from(payload, "base64url").toString()) as { redirect: string; challenge: string; nonce: string; expires: number };
  const back = (query: string) => new Response(null, { status: 302, headers: { Location: `${state.redirect}${state.redirect.includes("?") ? "&" : "?"}${query}` } });
  const cookie = /(?:^|;\s*)wi_oauth=([^;]+)/.exec(request.headers.get("Cookie") ?? "")?.[1];
  const code = url.searchParams.get("code");
  if (!code || state.expires < Date.now() || !cookie || sha256(cookie) !== state.nonce) return back("error=google_failed");
  const token = await fetch("https://oauth2.googleapis.com/token", { method: "POST", body: new URLSearchParams({
    client_id: env.GOOGLE_CLIENT_ID, client_secret: env.GOOGLE_SECRET, code, grant_type: "authorization_code", redirect_uri: callback }) });
  if (!token.ok) return back("error=google_failed");
  // Read straight from Google over TLS, so its signature need not be checked again.
  const { id_token } = await token.json<{ id_token?: string }>();
  const claims = JSON.parse(Buffer.from(id_token?.split(".")[1] ?? "", "base64url").toString() || "{}") as
    { aud?: string; iss?: string; sub?: string; email?: string; email_verified?: boolean; name?: string };
  if (claims.aud !== env.GOOGLE_CLIENT_ID || !claims.iss?.endsWith("accounts.google.com") || !claims.sub || !claims.email_verified) return back("error=google_failed");
  const reply = (await (database(env) as any).googleSignIn(claims.sub, claims.email!, claims.name ?? null, state.challenge)) as Reply;
  return "error" in reply ? back("error=google_failed") : back(`code=${encodeURIComponent(reply.data as string)}`);
}

async function places(request: Request, env: Env): Promise<Response> {
  const point = { latitude: z.number().min(16.2).max(32.3), longitude: z.number().min(34.4).max(55.8), lang: z.enum(["ar", "en"]) };
  const body = z.discriminatedUnion("action", [
    z.object({ action: z.literal("search"), query: z.string().trim().min(2).max(120), ...point }),
    z.object({ action: z.literal("reverse"), ...point }),
  ]).parse(await request.json());
  const allowed = await database(env).allowSearch(bearer(request));
  if ("error" in allowed) return send(allowed);
  const provider = placesProvider(env), at = { latitude: body.latitude, longitude: body.longitude };
  return Response.json({ data: body.action === "search"
    ? { places: await provider.search(body.query, body.lang, at) } : await provider.reverse(at, body.lang) });
}

/** Where the payment page sends the customer. Records what the provider says, then shows the way back. */
async function paymentReturn(env: Env, url: URL): Promise<Response> {
  const order = z.guid().parse(url.searchParams.get("order"));
  const reply = (await (database(env) as any).checkPayment(null, order, false)) as Reply;
  const to = url.searchParams.get("to");
  if (to && env.WEB_ORIGINS.split(",").some((o) => to.startsWith(`${o}/`))) return Response.redirect(to, 303);
  const paid = "data" in reply && (reply.data as { paid: boolean }).paid;
  const [ar, en] = paid ? ["تم الدفع. ارجع إلى التطبيق.", "Payment received. Go back to the app."]
    : ["لم يتم الدفع بعد. ارجع إلى التطبيق وحاول مرة أخرى.", "Not paid yet. Go back to the app and try again."];
  return new Response(`<!doctype html><meta charset="utf-8"><meta name="viewport" content="width=device-width">
<body style="font-family:sans-serif;background:#F3F5FA;color:#0D1B36;text-align:center;padding:48px 24px">
<h1 dir="rtl">${ar}</h1><p>${en}</p>`, { headers: { "Content-Type": "text/html; charset=utf-8",
    "Content-Security-Policy": "default-src 'none'; style-src 'unsafe-inline'; frame-ancestors 'none'" } });
}

/** This computer, the local network, or a reserved test name. */
const LOCAL = /^(localhost|127\.\d+\.\d+\.\d+|\[::1\]|10\.\d+\.\d+\.\d+|192\.168\.\d+\.\d+|172\.(1[6-9]|2\d|3[01])\.\d+\.\d+|[a-z0-9.-]+\.(test|localhost))$/;

async function route(request: Request, env: Env): Promise<Response> {
  const url = new URL(request.url);
  // Fake SMS means a known sign-in code and open sample data. Never answer the internet like that.
  if (env.SMS_PROVIDER === "fake" && !LOCAL.test(url.hostname)) return error("not_allowed");
  const [, first, ...rest] = url.pathname.split("/");
  const post = request.method === "POST";
  const json = async () => (post ? ((await request.json().catch(() => ({}))) as Record<string, any>) : {});

  if (first === "files") return files(request, env, url, rest[0], rest.slice(1).join("/"));
  if (first === "live") return database(env).fetch(request);
  if (first === "auth" && rest[0] === "google") return google(request, env, url);
  if (first === "payments" && rest[0] === "return") return paymentReturn(env, url);
  if (!post) return error("not_found");
  if (first === "rpc") return send(await database(env).rpc(bearer(request), rest[0], await json()));
  if (first === "sign") return signLinks(request, env, url.origin);
  if (first === "places") return places(request, env);
  if (first === "auth") {
    const body = await json();
    const phone = String(body.phone ?? "");
    if (rest[0] === "code") return send(await database(env).sendCode(bearer(request), phone, request.headers.get("CF-Connecting-IP") ?? "local"));
    if (rest[0] === "verify") return send(await database(env).verifyCode(bearer(request), phone, String(body.code ?? "")));
    if (rest[0] === "exchange") return send(await database(env).exchange(String(body.code ?? ""), String(body.verifier ?? "")));
    if (rest[0] === "signout") return send(await database(env).signOut(bearer(request) ?? ""));
  }
  if (first === "payments" && (rest[0] === "start" || rest[0] === "check")) {
    const body = z.object({ order_id: z.guid(), return_to: z.string().max(300).optional() }).parse(await json());
    if (rest[0] === "check") return send(await database(env).checkPayment(bearer(request), body.order_id, true));
    // The website names its own page to come back to; the app has none.
    const to = body.return_to && env.WEB_ORIGINS.split(",").some((o) => body.return_to!.startsWith(`${o}/`)) ? body.return_to : "";
    const back = `${url.origin}/payments/return?order=${body.order_id}${to && `&to=${encodeURIComponent(to)}`}`;
    return send(await database(env).startPayment(bearer(request), body.order_id, back));
  }
  if (first === "webhooks" && rest[0] === "moyasar") {
    const event = z.object({ id: z.string().min(1).max(100), type: z.string(), secret_token: z.string(), data: z.object({ id: z.string().max(100).optional() }) }).parse(await json());
    if (!env.MOYASAR_WEBHOOK_SECRET || sha256(event.secret_token) !== sha256(env.MOYASAR_WEBHOOK_SECRET)) return error("not_allowed", 401);
    if (!["payment_paid", "payment_failed"].includes(event.type) || !event.data.id) return Response.json({ ignored: true });
    const reply = await database(env).settle(event.data.id, event.id);
    // A payment that is not ours must not be retried forever.
    return "error" in reply && ["not_found", "payment_mismatch"].includes(reply.error.code) ? Response.json({ ignored: true }) : send(reply);
  }
  // Development data. Impossible once a real SMS provider is set.
  if (first === "dev" && rest[0] === "seed" && env.SMS_PROVIDER === "fake") return Response.json({ data: await database(env).seed() });
  // Stands in for Google on this computer, for tests.
  if (first === "dev" && rest[0] === "google" && env.SMS_PROVIDER === "fake") {
    const body = await json(), verifier = secretToken();
    const started = (await (database(env) as any).googleSignIn(body.sub, body.email, body.name ?? null, sha256(verifier))) as Reply;
    return "error" in started ? send(started) : send(await database(env).exchange(started.data, verifier));
  }
  return error("not_found");
}

export default {
  async fetch(request, env) {
    const origin = request.headers.get("Origin");
    const allowed = origin && env.WEB_ORIGINS.split(",").includes(origin) ? origin : null;
    const cors: Record<string, string> = allowed ? { "Access-Control-Allow-Origin": allowed, Vary: "Origin" } : {};
    if (request.method === "OPTIONS") {
      return new Response(null, { status: 204, headers: { ...cors, "Access-Control-Allow-Methods": "GET, POST, PUT, DELETE",
        "Access-Control-Allow-Headers": "Authorization, Content-Type, X-Captured-At", "Access-Control-Max-Age": "86400" } });
    }
    let response: Response;
    try {
      response = await route(request, env);
    } catch (e) {
      response = e instanceof z.ZodError || e instanceof SyntaxError ? error("invalid_input")
        : e instanceof Fail ? error(e.code) : (console.error("request_error", (e as Error)?.name), error("internal_error"));
    }
    if (response.status === 101) return response;
    const headers = new Headers(response.headers);
    for (const [k, v] of Object.entries(cors)) headers.set(k, v);
    headers.set("X-Content-Type-Options", "nosniff");
    headers.set("Referrer-Policy", "no-referrer");
    headers.set("Strict-Transport-Security", "max-age=31536000");
    return new Response(response.body, { status: response.status, headers });
  },
  async scheduled(event, env) {
    if (event.cron === "30 0 * * *") await database(env).retention();
    else await database(env).processOutbox();
  },
} satisfies ExportedHandler<Env>;
