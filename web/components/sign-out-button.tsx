"use client";
import { useAction } from "@/components/use-action";
import { signOut } from "@/features/account/actions";
import type { Dictionary } from "@/lib/dictionary";
import { errorText } from "@/lib/errors";
import type { Locale } from "@/lib/i18n";

export function SignOutButton({ lang, label, errors, className }: { lang: Locale; label: string; errors: Dictionary["errors"]; className: string }) {
  const { pending, code, run } = useAction();
  const leave = async () => {
    const result = await run(signOut);
    // A full page load drops everything the signed-in page kept in memory.
    // eslint-disable-next-line @next/next/no-location-assign-relative-destination
    if (result.ok) window.location.assign(`/${lang}`);
  };
  return (
    <>
      <button type="button" className={className} disabled={pending} onClick={leave}>{label}</button>
      {code && <span role="alert">{errorText(code, errors)}</span>}
    </>
  );
}
