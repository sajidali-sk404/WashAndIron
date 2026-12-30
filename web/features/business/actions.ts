"use server";
import { refresh } from "next/cache";
import { z } from "zod";
import { rpc } from "@/lib/api/server";
import { getUserId } from "@/lib/auth/require-role";
import { failure, type Result, success } from "@/lib/errors";
import { latinDigits } from "@/lib/format";

const digits = z.string().transform((v) => latinDigits(v).replace(/\s/g, ""));
const Business = z.object({
  name: z.string().trim().min(2).max(160),
  cr_number: digits.pipe(z.string().regex(/^\d{10}$/)),
  vat_number: digits.pipe(z.string().regex(/^(3\d{13}3)?$/)).transform((v) => v || null),
});

/** One business for each account. Saving again changes it; booked orders keep the old details. */
export async function saveBusiness(input: z.input<typeof Business>): Promise<Result<{ id: string }>> {
  const userId = await getUserId();
  if (!userId) return failure("signed_out");
  const business = Business.safeParse(input);
  if (!business.success) {
    const field = business.error.issues[0].path[0];
    return failure(field === "cr_number" ? "bad_cr" : field === "vat_number" ? "bad_vat" : "bad_business_name");
  }
  const saved = await rpc<{ id: string }>("save_business", business.data);
  if (!saved.ok) return saved;
  refresh();
  return success(saved.data);
}
