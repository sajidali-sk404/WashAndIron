import { Webhook } from "npm:standardwebhooks@1.0.0";
import { moyasarWebhook } from "../moyasar-webhook/handler.ts";
import { processOutbox } from "../process-outbox/handler.ts";
import { purgeExpiredPhotos } from "../retention-job/handler.ts";
import { sendSms } from "../send-sms-hook/handler.ts";
import { serverClient } from "../send-sms-hook/server_client.ts";
import { staffAdmin } from "../staff-admin/handler.ts";
import { AppError, errorResponse, fromDb } from "./errors.ts";
import { places } from "../places/handler.ts";
import { FakePlacesProvider, PhotonProvider } from "./providers/places.ts";
import { FakePaymentProvider, MoyasarProvider } from "./providers/payment.ts";
import { normaliseDigits } from "./validate.ts";

function equal(actual: unknown, expected: unknown) {
  const [a, b] = [JSON.stringify(actual), JSON.stringify(expected)];
  if (a !== b) throw new Error(`expected ${b}, got ${a}`);
}

async function codeOf(run: () => Promise<unknown>): Promise<string> {
  try {
    await run();
    return "no_error";
  } catch (error) {
    return error instanceof AppError ? error.code : "other";
  }
}

const post = (body: unknown, headers: Record<string, string> = {}) =>
  new Request("http://x", {
    method: "POST",
    body: typeof body === "string" ? body : JSON.stringify(body),
    headers,
  });

function fakeAdmin(results: Record<string, unknown> = {}) {
  const calls: [string, unknown][] = [];
  return {
    calls,
    rpc(name: string, args: unknown) {
      calls.push([name, args]);
      return Promise.resolve({ data: results[name] ?? null, error: null });
    },
  };
}

const PAYMENT = "40000000-0000-4000-8000-000000000001";

Deno.test("database codes become stable error bodies", async () => {
  equal(
    fromDb({ code: "P0001", message: "price_changed" }).code,
    "price_changed",
  );
  equal(
    fromDb({ code: "42501", message: "permission denied for table x" }).code,
    "not_allowed",
  );
  equal(
    fromDb({ code: "XX000", message: "secret detail" }).code,
    "internal_error",
  );
  equal(await errorResponse(new Error("+966500000001")).json(), {
    code: "internal_error",
    message: "internal_error",
  });
});

Deno.test("Arabic and Persian digits are normalised", () => {
  equal(normaliseDigits("+٩٦٦۵00"), "+966500");
});

Deno.test("Moyasar payment is read with basic auth", async () => {
  let seen: [string, string] = ["", ""];
  const provider = new MoyasarProvider("sk_test_x", (url, init) => {
    seen = [
      String(url),
      (init?.headers as Record<string, string>).Authorization,
    ];
    return Promise.resolve(Response.json({
      id: "p1",
      status: "captured",
      amount: 3100,
      refunded: 0,
      currency: "SAR",
      metadata: { payment_id: PAYMENT },
    }));
  });
  const payment = await provider.fetchPayment("p1");
  equal(seen, [
    "https://api.moyasar.com/v1/payments/p1",
    `Basic ${btoa("sk_test_x:")}`,
  ]);
  equal([payment.status, payment.amountHalalas, payment.paymentId], [
    "paid",
    3100,
    PAYMENT,
  ]);
});

Deno.test("Moyasar errors do not pass the provider body through", async () => {
  const provider = new MoyasarProvider(
    "k",
    () => Promise.resolve(new Response("x", { status: 500 })),
  );
  equal(
    await codeOf(() => provider.fetchPayment("p1")),
    "payment_provider_error",
  );
});

const webhookDeps = (admin: ReturnType<typeof fakeAdmin>) => ({
  secret: "hook-secret",
  admin,
  provider: new FakePaymentProvider(),
});
const event = (token: string) => ({
  id: "evt_1",
  type: "payment_paid",
  secret_token: token,
  data: { id: `fake_paid_3100_${PAYMENT}` },
});

Deno.test("webhook with a wrong secret changes nothing", async () => {
  const admin = fakeAdmin();
  equal(
    await codeOf(() =>
      moyasarWebhook(post(event("wrong")), webhookDeps(admin))
    ),
    "not_allowed",
  );
  equal(admin.calls.length, 0);
});

Deno.test("webhook records the fetched payment, not the body", async () => {
  const admin = fakeAdmin({ record_payment_result: "paid" });
  const response = await moyasarWebhook(
    post(event("hook-secret")),
    webhookDeps(admin),
  );
  equal(await response.json(), { status: "paid" });
  equal(admin.calls[0][1], {
    p_payment_id: PAYMENT,
    p_provider_payment_id: `fake_paid_3100_${PAYMENT}`,
    p_status: "paid",
    p_amount_halalas: 3100,
    p_currency: "SAR",
    p_event_id: "evt_1",
  });
});

const HOOK_SECRET = btoa("0123456789abcdef0123456789abcdef");

function signed(payload: unknown): Request {
  const body = JSON.stringify(payload);
  const now = new Date();
  return post(body, {
    "webhook-id": "msg_1",
    "webhook-timestamp": String(Math.floor(now.getTime() / 1000)),
    "webhook-signature": new Webhook(HOOK_SECRET).sign("msg_1", now, body),
  });
}

async function runSms(request: Request, allowed: boolean) {
  const sent: string[] = [];
  const response = await sendSms(request, {
    secret: `v1,whsec_${HOOK_SECRET}`,
    admin: fakeAdmin({ register_sms_send: allowed }),
    sms: {
      send: (phone) => {
        sent.push(phone);
        return Promise.resolve();
      },
    },
  });
  await response.body?.cancel();
  return [response.status, sent];
}

const otp = { user: { phone: "966500000001" }, sms: { otp: "123456" } };

Deno.test("SMS hook sends only for signed, allowed, Saudi requests", async () => {
  equal(await runSms(signed(otp), true), [200, ["+966500000001"]]);
  equal(await runSms(signed(otp), false), [429, []]);
  equal(await runSms(post(otp), true), [401, []]);
  equal(
    await runSms(signed({ ...otp, user: { phone: "14155550100" } }), true),
    [400, []],
  );
});

Deno.test("staff-admin refuses anyone but the owner", async () => {
  const user = {
    from: () => {
      const query = {
        select: () => query,
        eq: () => query,
        maybeSingle: () => Promise.resolve({ data: null, error: null }),
      };
      return query;
    },
  };
  const run = () =>
    staffAdmin(post({}), { callerId: "u", user, admin: fakeAdmin() });
  equal(await codeOf(run), "not_allowed");
});

Deno.test("a failed outbox row is kept for retry", async () => {
  const admin = fakeAdmin({
    claim_outbox: [{ id: "1", topic: "nope", payload: {} }],
  });
  const response = await processOutbox({
    admin,
    push: { send: () => Promise.resolve() },
    invoices: { issue: () => Promise.resolve({ reference: "r" }) },
    payments: new FakePaymentProvider(),
  });
  equal(await response.json(), { processed: 0, failed: 1 });
  equal(admin.calls[1], ["complete_outbox", {
    p_id: "1",
    p_error: "unknown_topic",
  }]);
});

Deno.test("retention keeps the row if the file cannot be deleted", async () => {
  const admin = {
    ...fakeAdmin({
      expired_photos: [{ photo_id: "p", storage_path: "a/b/c.jpg" }],
    }),
    storage: {
      from: () => ({
        remove: () => Promise.resolve({ error: new Error("x") }),
      }),
    },
  };
  equal(await codeOf(() => purgeExpiredPhotos(admin)), "storage_error");
  equal(admin.calls.map((c) => c[0]), ["expired_photos"]);
});

Deno.test("SMS hook calls the database with the secret key in apikey", async () => {
  Deno.env.set("SUPABASE_URL", "http://db.test");
  Deno.env.set("SUPABASE_SECRET_KEYS", '{"default":"sb_secret_test"}');
  let seen: unknown[] = [];
  const client = serverClient((url, init) => {
    seen = [String(url), init?.headers, init?.body];
    return Promise.resolve(Response.json(true));
  });
  equal(await client.rpc("register_sms_send", { p_phone: "x" }), {
    data: true,
    error: null,
  });
  equal(seen, [
    "http://db.test/rest/v1/rpc/register_sms_send",
    { apikey: "sb_secret_test", "Content-Type": "application/json" },
    '{"p_phone":"x"}',
  ]);

  const failing = serverClient(() =>
    Promise.resolve(new Response("x", { status: 500 }))
  );
  equal(
    (await failing.rpc("register_sms_send", {})).error?.message,
    "request_failed",
  );
});

Deno.test("places accepts only points in Saudi Arabia", async () => {
  const ask = (body: unknown) => places(post(body), new FakePlacesProvider());
  const riyadh = { lang: "ar", latitude: 24.69, longitude: 46.68 };
  const found = await ask({ action: "search", query: "العليا", ...riyadh });
  equal((await found.json()).places.length, 1);
  const paris = { lang: "en", latitude: 48.85, longitude: 2.35 };
  equal(
    await codeOf(() => ask({ action: "reverse", ...paris })),
    "invalid_input",
  );
  equal(
    await codeOf(() => ask({ action: "search", query: "x", ...riyadh })),
    "invalid_input",
  );
});

Deno.test("place search drops duplicates and other countries", async () => {
  const feature = (name: string, countrycode = "SA") => ({
    geometry: { coordinates: [46.68, 24.69] },
    properties: { name, city: "Riyadh", countrycode },
  });
  let asked = "";
  const provider = new PhotonProvider("http://photon.test", (url) => {
    asked = String(url);
    return Promise.resolve(Response.json({
      features: [feature("Olaya"), feature("Olaya"), feature("Doha", "QA")],
    }));
  });
  const near = { latitude: 24.7, longitude: 46.7 };
  equal(await provider.search("a&b", "en", near), [{
    title: "Olaya",
    subtitle: "Riyadh",
    latitude: 24.69,
    longitude: 46.68,
  }]);
  equal(asked.includes("q=a%26b") && asked.includes("bbox="), true);

  const down = new PhotonProvider(
    "http://photon.test",
    () => Promise.reject(new Error("private detail")),
  );
  equal(await codeOf(() => down.reverse(near, "ar")), "places_unavailable");
});

Deno.test("place search looks nearby before the whole country", async () => {
  const boxes: (string | null)[] = [];
  const provider = new PhotonProvider("http://photon.test", (url) => {
    boxes.push(new URL(String(url)).searchParams.get("bbox"));
    return Promise.resolve(Response.json({ features: [] }));
  });
  await provider.search("x", "ar", { latitude: 24.7, longitude: 46.7 });
  equal(boxes, [
    "46.2000,24.2000,47.2000,25.2000",
    "34.4000,16.2000,55.8000,32.3000",
  ]);
});
