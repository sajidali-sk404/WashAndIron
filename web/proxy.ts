import { type NextRequest, NextResponse } from "next/server";
import { defaultLocale, hasLocale } from "@/lib/i18n";

// Language redirect only. Access is checked in every page,
// action and database policy.
export async function proxy(request: NextRequest) {
  const { pathname } = request.nextUrl;
  if (!hasLocale(pathname.split("/")[1])) {
    const saved = request.cookies.get("lang")?.value;
    const url = request.nextUrl.clone();
    url.pathname = `/${saved && hasLocale(saved) ? saved : defaultLocale}${pathname === "/" ? "" : pathname}`;
    return NextResponse.redirect(url);
  }
  return NextResponse.next();
}

export const config = { matcher: ["/((?!_next/|api/|auth/|.*\\.[a-z0-9]+$).*)"] };
