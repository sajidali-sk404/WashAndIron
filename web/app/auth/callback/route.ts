import { cookies } from "next/headers";
import type { NextRequest } from "next/server";
import { request as call } from "@/lib/api/shared";
import { sessionCookie } from "@/lib/env";
import { defaultLocale, hasLocale, safeNext } from "@/lib/i18n";

/** Google returns here with a one-time code. Sign-in then asks for a mobile number if it is missing. */
export async function GET(request: NextRequest) {
  const query = request.nextUrl.searchParams;
  const store = await cookies();
  const saved = store.get("lang")?.value;
  const next = safeNext(query.get("next"), `/${saved && hasLocale(saved) ? saved : defaultLocale}/login`);
  const code = query.get("code"), verifier = store.get("wi_verifier")?.value;
  const result = code && verifier ? await call<{ token: string; suggested_name: string | null }>("/auth/exchange", { code, verifier }) : null;
  // A path only, so the browser stays on the address it is using.
  const headers = new Headers({ Location: result?.ok ? next : `/${next.split("/")[1]}/login?problem=google` });
  const secure = request.nextUrl.protocol === "https:" ? "; Secure" : "";
  if (result?.ok) headers.append("Set-Cookie", `${sessionCookie}=${result.data.token}; Path=/; Max-Age=2592000; SameSite=Lax${secure}`);
  // Google's name, for the person to confirm on the next screen.
  if (result?.ok && result.data.suggested_name) headers.append("Set-Cookie", `wi_name=${encodeURIComponent(result.data.suggested_name)}; Path=/; Max-Age=600; SameSite=Lax${secure}`);
  headers.append("Set-Cookie", "wi_verifier=; Path=/; Max-Age=0");
  return new Response(null, { status: 303, headers });
}
