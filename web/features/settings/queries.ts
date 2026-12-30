import "server-only";
import { read } from "@/lib/api/server";
import type { StaffRole } from "@/lib/types";

type Names = { name_ar: string; name_en: string };
type Row = Names & { id: string; active: boolean };
interface PriceList {
  id: string; delivery_fee_halalas: number; effective_from: string; published_at: string; published_by: string | null;
  price_list_entries: { service_id: string; item_type_id: string; price_halalas: number }[];
}

/** Items, including hidden ones, with the prices in force. */
export async function getPriceSettings() {
  const data = await read<{
    services: (Row & { turnaround_hours: number | null; sort_order: number })[];
    items: (Row & { image_path: string | null; sort_order: number })[];
    lists: PriceList[];
    names: { id: string; full_name: string | null }[];
  }>("price_settings");
  const now = new Date().toISOString();
  return {
    services: data.services, items: data.items, lists: data.lists,
    current: data.lists.find((l) => l.effective_from <= now) ?? null,
    names: new Map(data.names.map((p) => [p.id, p.full_name ?? ""])),
  };
}
export type PriceSettings = Awaited<ReturnType<typeof getPriceSettings>>;

export interface PriceChange { itemId: string; serviceId: string; before: number | null; after: number | null }

/** What one published list changed compared with the one before it. */
export function priceChanges(after: PriceList, before: PriceList): PriceChange[] {
  const key = (e: { item_type_id: string; service_id: string }) => `${e.item_type_id}|${e.service_id}`;
  const old = new Map(before.price_list_entries.map((e) => [key(e), e.price_halalas]));
  const fresh = new Map(after.price_list_entries.map((e) => [key(e), e.price_halalas]));
  return [...new Set([...old.keys(), ...fresh.keys()])].flatMap((k) => {
    const [itemId, serviceId] = k.split("|");
    const change = { itemId, serviceId, before: old.get(k) ?? null, after: fresh.get(k) ?? null };
    return change.before === change.after ? [] : [change];
  });
}

export const getPlaces = () => read<{
  branches: Row[];
  zones: (Row & { branch_id: string; latitude: number | null; longitude: number | null; radius_m: number | null })[];
  slots: { id: string; branch_id: string; weekday: number; starts_at: string; ends_at: string; capacity: number; active: boolean }[];
}>("places");

export const getStaffList = () => read<{
  staff: { user_id: string; role: StaffRole; active: boolean; branch_id: string | null; profiles: { full_name: string | null; phone: string | null } | null; branches: Names | null }[];
  branches: (Names & { id: string })[];
}>("staff_list");
