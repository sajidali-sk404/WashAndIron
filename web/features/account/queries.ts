import "server-only";
import { cache } from "react";
import { read } from "@/lib/api/server";
import { getMe, getUserId } from "@/lib/auth/require-role";
import type { Zone } from "./address-form";

export const getProfile = getMe;

export interface Address {
  id: string; label: string | null; district: string; street: string; building: string | null; notes: string | null;
  zone_id: string; zones: { name_ar: string; name_en: string };
}

export const getAddresses = cache(async (): Promise<Address[]> => (await getUserId()) ? read<Address[]>("my_addresses") : []);

export const getZones = cache(async (): Promise<Zone[]> => (await read<{ zones: Zone[] }>("catalogue")).zones);

/** What sign-in still has to ask: Google gives no phone number, and new phone customers have no name. */
export const missingFrom = (profile: { full_name: string | null; phone: string | null } | null) =>
  !profile ? null : !profile.phone ? "phone" as const : !profile.full_name ? "name" as const : null;
