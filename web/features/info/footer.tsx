import Link from "next/link";
import { buttonClass } from "@/components/ui";
import type { Dictionary } from "@/lib/dictionary";
import type { Locale } from "@/lib/i18n";

/** Staff get only the legal links: they have no booking pages. */
export function Footer({ t, lang, staff }: { t: Dictionary; lang: Locale; staff: boolean }) {
  const { info, nav, common } = t;
  const legal = [["terms", nav.terms], ["privacy", nav.privacy], ["refunds", info.linkRefunds]];
  const company = [["about", info.aboutTitle], ["order", info.ctaBook], ["track", info.linkTrack], ["faq", info.faqTitle], ["contact", info.contact]];
  const services = [["prices", nav.prices], ["prices", info.linkBashts], ["prices", info.linkBedding], ["business", info.linkBusiness]];
  const column = (title: string, links: string[][]) => (
    <nav aria-label={title}>
      <h2 className="text-base">{title}</h2>
      <ul>
        {links.map(([path, text]) => (
          <li key={text}><Link className="inline-flex min-h-11 items-center text-white/80 hover:text-lime" href={`/${lang}/${path}`}>{text}</Link></li>
        ))}
      </ul>
    </nav>
  );
  return (
    <footer className="mt-12 bg-navy text-white">
      <div className="mx-auto grid max-w-6xl grid-cols-2 gap-8 px-4 py-10 lg:grid-cols-5">
        <div className="col-span-2 space-y-3 lg:order-last lg:col-span-1">
          <strong className="inline-block rounded-2xl bg-white px-4 py-2 font-heading text-xl text-navy">{common.brand}</strong>
          <p className="text-sm text-white/80">{info.footerAbout}</p>
          <ul aria-label={info.safePayTitle} className="flex flex-wrap gap-2 text-xs font-bold" dir="ltr">
            {["Visa", "mada", "Apple Pay", "Mastercard"].map((name) => <li key={name} className="rounded-md border border-white/30 px-2 py-1">{name}</li>)}
          </ul>
        </div>
        {!staff && (
          <div className="space-y-3">
            <h2 className="text-base">{info.footerContact}</h2>
            <Link href={`/${lang}/contact`} className={buttonClass("lime")}>{info.contact}</Link>
            <p className="text-sm text-white/80">{info.contactHours}</p>
          </div>
        )}
        {column(info.footerLegal, legal)}
        {!staff && column(info.footerCompany, company)}
        {!staff && column(info.footerServices, services)}
      </div>
      <div className="mx-auto flex max-w-6xl flex-wrap justify-between gap-2 border-t border-white/15 px-4 py-4 text-sm text-white/70">
        <span>{common.vat}</span>
        <span>{info.rights}</span>
      </div>
    </footer>
  );
}
