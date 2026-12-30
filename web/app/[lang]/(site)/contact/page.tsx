import type { Metadata } from "next";
import { buttonClass, Notice } from "@/components/ui";
import { contactPhone } from "@/features/info/contact";
import { pageContext } from "@/lib/page";

export async function generateMetadata({ params }: PageProps<"/[lang]/contact">): Promise<Metadata> {
  return { title: (await pageContext(params)).t.info.contact };
}

export default async function Page({ params }: PageProps<"/[lang]/contact">) {
  const { t } = await pageContext(params);
  const { info } = t;
  return (
    <article className="mx-auto max-w-2xl space-y-5 px-4 pt-8 text-lg">
      <h1 className="text-3xl">{info.contact}</h1>
      <p>{info.contactHours}</p>
      {contactPhone ? (
        <div className="flex flex-wrap gap-3">
          <a className={buttonClass("primary")} href={`https://wa.me/${contactPhone.slice(1)}`} target="_blank" rel="noreferrer">{info.contactWhatsapp}</a>
          <a className={buttonClass("outline")} href={`tel:${contactPhone}`}>{info.contactCall}</a>
        </div>
      ) : <Notice>{info.contactSoon}</Notice>}
    </article>
  );
}
