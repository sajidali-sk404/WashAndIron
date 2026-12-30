import Link from "next/link";
import { buttonClass, Card } from "@/components/ui";
import { SignOutButton } from "@/components/sign-out-button";
import { getStaff, getUserId, homeFor } from "@/lib/auth/require-role";
import { pageContext } from "@/lib/page";

export default async function NoAccessPage({ params }: PageProps<"/[lang]/no-access">) {
  const { lang, t } = await pageContext(params);
  const [staff, userId] = await Promise.all([getStaff(), getUserId()]);
  return (
    <Card className="mx-auto mt-10 max-w-md space-y-4 p-8 text-center">
      <h1 className="text-2xl">{t.auth.noAccess}</h1>
      <p className="text-muted">{staff?.role === "rider" ? t.auth.riderText : t.auth.noAccessText}</p>
      {staff?.role !== "rider" && <Link href={homeFor(staff?.role, lang)} className={buttonClass()}>{t.common.home}</Link>}
      {userId && <SignOutButton lang={lang} label={t.nav.signOut} errors={t.errors} className="block w-full min-h-11 font-bold underline underline-offset-4" />}
    </Card>
  );
}
