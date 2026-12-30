import Link from "next/link";
import { Garment } from "@/components/garment";
import { buttonClass, Card } from "@/components/ui";
import { getCatalogue } from "@/features/catalogue/queries";
import { CallToAction, Faq, Safety } from "@/features/info/sections";
import { money } from "@/lib/format";
import { fill, nameOf } from "@/lib/i18n";
import { keepStaffOut } from "@/lib/auth/require-role";
import { pageContext } from "@/lib/page";

/** Soap bubbles behind the banner: size, place and when each starts. */
const bubbles = [
  "-start-16 -top-10 size-56",
  "start-[38%] top-6 size-10 bubble-lime [animation-delay:-3s]",
  "end-[6%] -bottom-12 size-44 [animation-delay:-5s]",
  "end-[30%] bottom-10 size-6 bubble-lime [animation-delay:-2s]",
  "start-[12%] -bottom-8 size-24 [animation-delay:-7s]",
  "end-8 top-8 size-16 [animation-delay:-4s]",
];

export default async function HomePage({ params }: PageProps<"/[lang]">) {
  const { lang, t } = await pageContext(params);
  await keepStaffOut(lang);
  const catalogue = await getCatalogue();
  const main = catalogue?.services[0];
  const popular = catalogue?.items.filter((item) => main && item.prices[main.id]).slice(0, 4) ?? [];
  const steps = [
    [t.home.s1, t.home.s1t], [t.home.s2, t.home.s2t], [t.home.s3, t.home.s3t], [t.home.s4, t.home.s4t],
  ];

  return (
    <>
      <section className="banner pt-10 pb-20 text-white">
        {bubbles.map((bubble) => <span key={bubble} aria-hidden="true" className={`bubble ${bubble}`} />)}
        <div className="relative mx-auto grid max-w-6xl items-center px-4 gap-10 md:grid-cols-[1.2fr_1fr]">
          <div className="stagger space-y-5">
            <p className="inline-block rounded-full bg-lime px-4 py-1 text-sm font-bold text-navy">{t.home.badge}</p>
            <h1 className="text-4xl leading-snug md:text-6xl md:leading-snug">{t.home.title}</h1>
            <p className="max-w-xl text-lg">{t.home.text}</p>
            <div className="flex flex-wrap gap-3">
              <Link href={`/${lang}/order`} className={buttonClass("lime")}>{t.home.cta}</Link>
              <Link href={`/${lang}/prices`} className={buttonClass("outline")}>{t.home.seePrices}</Link>
            </div>
          </div>
          <ul className="stagger space-y-4 rounded-[2rem] border border-white/20 bg-white/10 p-6 shadow-2xl backdrop-blur">
            {[t.home.p1, t.home.p2, t.home.p3].map((text) => (
              <li key={text} className="flex items-center gap-3 text-lg font-bold">
                <svg viewBox="0 0 24 24" className="size-7 flex-none" aria-hidden="true">
                  <circle cx="12" cy="12" r="12" fill="#C8F169" />
                  <path d="M7 12.5l3.2 3.2L17 9" fill="none" stroke="#0D1B36" strokeWidth="2.4" strokeLinecap="round" strokeLinejoin="round" />
                </svg>
                {text}
              </li>
            ))}
          </ul>
        </div>
      </section>

      <div className="mx-auto max-w-6xl space-y-14 px-4 pt-12">
        {popular.length > 0 && main && (
          <section className="space-y-5">
            <h2 className="text-2xl">{t.home.popular}</h2>
            <ul className="stagger grid grid-cols-2 gap-3 md:grid-cols-4">
              {popular.map((item) => (
                <li key={item.id} className="lift space-y-2 rounded-3xl bg-white p-3">
                  <Garment item={item} className="w-full" />
                  <div className="px-1 pb-1">
                    <h3 className="text-lg">{nameOf(item, lang)}</h3>
                    <p className="text-muted">{money(item.prices[main.id], lang)}</p>
                  </div>
                </li>
              ))}
            </ul>
          </section>
        )}

        {catalogue && (
          <section className="space-y-5">
            <h2 className="text-2xl">{t.home.services}</h2>
            <ul className="grid gap-3 md:grid-cols-3">
              {catalogue.services.map((service) => {
                const lowest = Math.min(...catalogue.items.flatMap((i) => i.prices[service.id] ?? []));
                return (
                  <li key={service.id} className="lift reveal space-y-2 rounded-3xl border-t-4 border-blue bg-white p-5">
                    <h3 className="text-xl">{nameOf(service, lang)}</h3>
                    {Number.isFinite(lowest) && <p className="font-bold text-blue">{fill(t.home.from, { price: money(lowest, lang) })}</p>}
                    {service.turnaround_hours && <p className="text-muted">{fill(t.home.hours, { hours: service.turnaround_hours })}</p>}
                  </li>
                );
              })}
            </ul>
          </section>
        )}

        <section className="space-y-5">
          <h2 className="text-2xl">{t.home.how}</h2>
          <ol className="grid gap-3 sm:grid-cols-2 lg:grid-cols-4">
            {steps.map(([title, text], index) => (
              <li key={title} className="lift reveal space-y-2 rounded-3xl bg-white p-5">
                <span className="flex size-10 items-center justify-center rounded-full bg-blue font-heading text-lg font-bold text-white">{index + 1}</span>
                <h3 className="text-lg">{title}</h3>
                <p className="text-muted">{text}</p>
              </li>
            ))}
          </ol>
        </section>

        <Card className="reveal flex flex-wrap items-center justify-between gap-5 p-7 shadow-md md:p-10">
          <div className="max-w-2xl space-y-2">
            <h2 className="text-2xl">{t.business.title}</h2>
            <p className="text-lg text-muted">{t.business.text}</p>
          </div>
          <Link href={`/${lang}/business`} className={buttonClass("outline")}>{t.business.more}</Link>
        </Card>

        <Card className="reveal space-y-3 bg-lime p-7 md:p-10">
          <h2 className="text-2xl md:text-3xl">{t.home.promiseTitle}</h2>
          <p className="max-w-3xl text-lg">{t.home.promiseText}</p>
        </Card>

        <Safety t={t} />
        <Faq t={t} lang={lang} catalogue={catalogue} />
        <CallToAction t={t} lang={lang} />
      </div>
    </>
  );
}
