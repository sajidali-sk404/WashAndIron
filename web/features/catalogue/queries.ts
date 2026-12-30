import "server-only";
import { cache } from "react";
import { read } from "@/lib/api/server";

export interface CatalogueItem {
  id: string;
  name_ar: string;
  name_en: string;
  image_path: string | null;
  /** Halalas by service id. A missing service is not offered. */
  prices: Record<string, number>;
}
export interface Service {
  id: string;
  code: string;
  name_ar: string;
  name_en: string;
  turnaround_hours: number | null;
}
export interface Catalogue {
  priceListId: string;
  deliveryFee: number;
  services: Service[];
  items: CatalogueItem[];
}

interface Menu {
  price_list: { id: string; delivery_fee_halalas: number } | null;
  services: Service[];
  item_types: Omit<CatalogueItem, "prices">[];
  entries: { service_id: string; item_type_id: string; price_halalas: number }[];
}

/** Active services and items with today's prices. Null when nothing is published. */
export const getCatalogue = cache(async (): Promise<Catalogue | null> => {
  const menu = await read<Menu>("catalogue");
  if (!menu.price_list) return null;
  const prices = new Map<string, Record<string, number>>();
  for (const entry of menu.entries) {
    const row = prices.get(entry.item_type_id) ?? {};
    row[entry.service_id] = entry.price_halalas;
    prices.set(entry.item_type_id, row);
  }
  return {
    priceListId: menu.price_list.id,
    deliveryFee: menu.price_list.delivery_fee_halalas,
    services: menu.services,
    items: menu.item_types.flatMap((item) => {
      const row = prices.get(item.id);
      // A signed-in person also receives retired items, which are not for sale.
      return row && (item as { active?: boolean }).active !== false ? [{ ...item, prices: row }] : [];
    }),
  };
});
