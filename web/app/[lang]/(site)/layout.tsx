import Link from "next/link";
import { LanguageLink, NavLink } from "@/components/site-chrome";
import { Footer } from "@/features/info/footer";
import { getStaff, getUserId, homeFor } from "@/lib/auth/require-role";
import { pageContext } from "@/lib/page";

export default async function SiteLayout({ children, params }: LayoutProps<"/[lang]">) {
  const { lang, t } = await pageContext(params);
  const [userId, staff] = await Promise.all([getUserId(), getStaff()]);
  // Staff reach this shell only for sign-in, "no access" and the legal pages.
  const links = staff ? (staff.role === "rider" ? [] : [{ href: homeFor(staff.role, lang), text: t.nav.staff, exact: false }]) : [
    { href: `/${lang}`, text: t.nav.home, exact: true },
    { href: `/${lang}/prices`, text: t.nav.prices },
    { href: `/${lang}/order`, text: t.nav.order },
    { href: `/${lang}/business`, text: t.nav.business },
    { href: `/${lang}/track`, text: userId ? t.nav.track : t.nav.trackGuest },
    { href: `/${lang}/account`, text: userId ? t.nav.account : t.nav.signIn },
  ];
  return (
    <>
      <header className="bg-navy text-white">
        <div className="mx-auto flex max-w-6xl flex-wrap items-center gap-x-4 gap-y-1 px-4 py-3">
          <Link href={`/${lang}`} className="inline-flex min-h-11 items-center font-heading text-xl font-bold">{t.common.brand}</Link>
          <LanguageLink lang={lang} label={t.common.language} className="ms-auto inline-flex min-h-11 items-center rounded-full px-3 font-bold underline underline-offset-4 md:order-last md:ms-0" />
          <nav aria-label={t.common.menu} className="-mx-4 flex w-[calc(100%+2rem)] overflow-x-auto px-2 text-[0.9375rem] sm:gap-1 sm:px-4 sm:text-base md:mx-0 md:ms-auto md:w-auto md:px-0">
            {links.map((link) => <NavLink key={link.href} href={link.href} exact={link.exact}>{link.text}</NavLink>)}
          </nav>
        </div>
      </header>
      <main id="main" className="flex-1">{children}</main>
      <Footer t={t} lang={lang} staff={Boolean(staff)} />
    </>
  );
}
