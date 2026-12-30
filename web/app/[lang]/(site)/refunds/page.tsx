import type { Metadata } from "next";
import { Notice } from "@/components/ui";
import { pageContext } from "@/lib/page";

export async function generateMetadata({ params }: PageProps<"/[lang]/refunds">): Promise<Metadata> {
  return { title: (await pageContext(params)).t.info.refundTitle };
}

export default async function Page({ params }: PageProps<"/[lang]/refunds">) {
  const { t } = await pageContext(params);
  const { info } = t;
  return (
    <article className="mx-auto max-w-2xl space-y-5 px-4 pt-8 text-lg">
      <h1 className="text-3xl">{info.refundTitle}</h1>
      <Notice>{t.legal.draft}</Notice>
      {[info.refund1, info.refund2, info.refund3, info.refund4].map((text) => <p key={text}>{text}</p>)}
    </article>
  );
}
