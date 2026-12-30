import Link from "next/link";
import { buttonClass } from "@/components/ui";
import type { Catalogue } from "@/features/catalogue/queries";
import type { Dictionary } from "@/lib/dictionary";
import { money } from "@/lib/format";
import { fill, type Locale, nameOf } from "@/lib/i18n";

const icons = {
  lock: "M7 11V8a5 5 0 0 1 10 0v3M6 11h12v9H6z",
  card: "M3 6h18v12H3zM3 10h18",
  pin: "M12 21s-7-6-7-11a7 7 0 0 1 14 0c0 5-7 11-7 11zm0-9a2 2 0 1 0 0-4 2 2 0 0 0 0 4z",
  invoice: "M7 3h10v18l-2.5-1.5L12 21l-2.5-1.5L7 21zM10 8h4M10 12h4",
};

export function Safety({ t }: { t: Dictionary }) {
  const { info } = t;
  const cards = [
    [icons.lock, info.safeOrderTitle, info.safeOrderText],
    [icons.card, info.safePayTitle, info.safePayText],
    [icons.pin, info.safeTrackTitle, info.safeTrackText],
    [icons.invoice, info.safeInvoiceTitle, info.safeInvoiceText],
  ];
  return (
    <section className="reveal grid items-center gap-8 rounded-[2rem] bg-navy p-6 text-white md:p-10 lg:grid-cols-[1fr_1.6fr]">
      <div className="space-y-3">
        <p className="text-sm font-bold text-lime">{info.safetyTag}</p>
        <h2 className="text-3xl">{info.safetyTitle}</h2>
        <p className="text-white/80">{info.safetyText}</p>
      </div>
      <ul className="grid gap-3 sm:grid-cols-2">
        {cards.map(([path, title, text]) => (
          <li key={title} className="space-y-2 rounded-2xl bg-white/10 p-4">
            <svg viewBox="0 0 24 24" className="size-7 text-lime" fill="none" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
              <path d={path} />
            </svg>
            <h3 className="text-base">{title}</h3>
            <p className="text-sm text-white/80">{text}</p>
          </li>
        ))}
      </ul>
    </section>
  );
}

/** The fee and the hours come from the current price list, so they never go out of date. */
export function Questions({ t, lang, catalogue }: { t: Dictionary; lang: Locale; catalogue: Catalogue | null }) {
  const { info, home } = t;
  const fee = catalogue?.deliveryFee;
  const questions = [
    [info.faqWhenQ, info.faqWhenA],
    ...(fee === undefined ? [] : [[info.faqFeeQ, fee === 0 ? info.faqFeeFree : fill(info.faqFeeA, { fee: money(fee, lang) })]]),
    [info.faqPayQ, info.faqPayA],
    [info.faqTrackQ, info.faqTrackA],
    [info.faqBadQ, info.faqBadA],
  ];
  return (
    <ul className="space-y-2">
      {questions.map(([question, answer], index) => (
        <li key={question}>
          <details className="group rounded-2xl bg-white px-4" open={index === 0}>
            <summary className="flex min-h-12 list-none items-center gap-3 py-2 font-bold [&::-webkit-details-marker]:hidden">
              <span aria-hidden="true" className="text-2xl text-blue transition-transform duration-200 group-open:rotate-45">+</span>
              {question}
            </summary>
            <div className="rise space-y-1 pb-4 ps-7 text-muted">
              <p>{answer}</p>
              {question === info.faqWhenQ && catalogue?.services.map((service) => service.turnaround_hours && (
                <p key={service.id}>{nameOf(service, lang)}: {fill(home.hours, { hours: service.turnaround_hours })}</p>
              ))}
            </div>
          </details>
        </li>
      ))}
    </ul>
  );
}

export function Faq(props: { t: Dictionary; lang: Locale; catalogue: Catalogue | null }) {
  const { info } = props.t;
  return (
    <section className="reveal grid gap-6 lg:grid-cols-[1fr_2fr]">
      <div className="space-y-3">
        <h2 className="text-3xl">{info.faqTitle}</h2>
        <p className="text-muted">{info.faqText}</p>
        <Link href={`/${props.lang}/faq`} className="inline-flex min-h-11 items-center font-bold text-blue underline underline-offset-4">{info.faqAll}</Link>
      </div>
      <Questions {...props} />
    </section>
  );
}

export function CallToAction({ t, lang }: { t: Dictionary; lang: Locale }) {
  const { info } = t;
  return (
    <section className="reveal flex flex-wrap items-center justify-between gap-6 rounded-[2rem] bg-lime p-7 md:p-10">
      <h2 className="max-w-xl text-2xl md:text-3xl">{info.ctaTitle}</h2>
      <div className="flex flex-wrap gap-3">
        <Link href={`/${lang}/order`} className={buttonClass("primary", "bg-navy! hover:brightness-125")}>{info.ctaBook}</Link>
        <Link href={`/${lang}/contact`} className="inline-flex min-h-12 items-center justify-center rounded-full border-2 border-navy px-6 font-bold">{info.contact}</Link>
      </div>
    </section>
  );
}
