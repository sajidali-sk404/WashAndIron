import type { Metadata } from "next";
import { pageContext } from "@/lib/page";

export async function generateMetadata({ params }: PageProps<"/[lang]/about">): Promise<Metadata> {
  return { title: (await pageContext(params)).t.info.aboutTitle };
}

export default async function Page({ params }: PageProps<"/[lang]/about">) {
  const { info } = (await pageContext(params)).t;
  return (
    <article className="mx-auto max-w-2xl space-y-5 px-4 pt-8 text-lg">
      <h1 className="text-3xl">{info.aboutTitle}</h1>
      <p>{info.about1}</p>
      <p>{info.about2}</p>
    </article>
  );
}
