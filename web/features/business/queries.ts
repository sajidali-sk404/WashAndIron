import "server-only";
import { cache } from "react";
import { z } from "zod";
import { read } from "@/lib/api/server";
import { getUserId } from "@/lib/auth/require-role";

export interface Business { id: string; name: string; cr_number: string; vat_number: string | null }

export const getBusiness = cache(async (): Promise<Business | null> => (await getUserId()) ? read<Business | null>("my_business") : null);

const Copied = z.object({ name: z.string(), cr_number: z.string(), vat_number: z.string().nullish() });
/** The business details an order was booked with, or null for a personal order. */
export const businessOf = (value: unknown) => Copied.safeParse(value).data ?? null;
