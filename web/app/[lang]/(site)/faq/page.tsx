import type { Metadata } from "next";
import { getCatalogue } from "@/features/catalogue/queries";
import { Questions } from "@/features/info/sections";
import { pageContext } from "@/lib/page";

export async function generateMetadata({ params }: PageProps<"/[lang]/faq">): Promise<Metadata> {
  return { title: (await pageContext(params)).t.info.faqTitle };
}

export default async function Page({ params }: PageProps<"/[lang]/faq">) {
  const { lang, t } = await pageContext(params);
  const catalogue = await getCatalogue();
  return (
    <article className="mx-auto max-w-2xl space-y-5 px-4 pt-8">
      <h1 className="text-3xl">{t.info.faqTitle}</h1>
      <Questions t={t} lang={lang} catalogue={catalogue} />
    </article>
  );
}
