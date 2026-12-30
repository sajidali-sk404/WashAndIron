import "server-only";
import { notFound } from "next/navigation";
import { cache } from "react";
import { z } from "zod";
import { latestPhotos } from "@/lib/orders";
import { post, read, rpc } from "@/lib/api/server";
import type { IssueKind, OrderStatus } from "@/lib/types";

type Names = { name_ar: string; name_en: string };
type Status = "pending" | "succeeded" | "failed";

interface OrderBase {
  id: string; order_number: string; customer_id: string; status: OrderStatus; capture_route: "door" | "laundry" | null;
  pickup_date: string; address: unknown; business: unknown; estimate: unknown; notes: string | null; payment_method: "online" | "cash";
  service_id: string; subtotal_halalas: number; delivery_fee_halalas: number; total_halalas: number; items_revision: number; estimated_total_halalas: number;
  confirmed_revision: number | null; cancel_reason: string | null; created_at: string;
  services: Names; branches: Names; time_slots: { starts_at: string; ends_at: string } | null;
}
export interface Issue {
  id: string; item_id: string; kind: IssueKind; note: string | null; photo_paths: string[];
  decision: "proceed" | "return" | "found" | null; created_at: string;
}
interface RawOrder extends OrderBase {
  order_items: {
    id: string; item_type_id: string; unit_price_halalas: number; conditions: string[]; condition_note: string | null;
    count_only: boolean; removed_at: string | null; returned_at: string | null; created_at: string;
    item_types: Names & { image_path: string | null };
    item_photos: { id: string; view_no: number; version: number; storage_path: string }[];
    item_issues: Issue[];
  }[];
  confirmations: { revision: number; created_at: string }[];
  order_events: { seq: number; to_status: OrderStatus; note: string | null; created_at: string; actor_id: string | null }[];
  payments: { id: string; method: "online" | "cash"; status: "initiated" | "paid" | "failed"; amount_halalas: number; paid_at: string | null }[];
  refunds: { id: string; amount_halalas: number; status: Status; payments: { method: "online" | "cash" } }[];
  complaints: { id: string; message: string; response: string | null; closed_at: string | null; created_at: string }[];
  invoices: { id: string; kind: "invoice" | "credit_note"; status: "requested" | "issued" | "failed"; amount_halalas: number }[];
  rider_jobs: { kind: "pickup" | "delivery"; status: "active" | "completed" | "cancelled"; rider_id: string }[];
}

/** Short-lived links for private photos, by storage path. */
export async function signPhotos(bucket: "item-photos" | "issue-photos", paths: string[]): Promise<Map<string, string>> {
  if (!paths.length) return new Map();
  const result = await post<{ path: string; url: string }[]>("/sign", { bucket, paths });
  return new Map(result.ok ? result.data.map((d) => [d.path, d.url] as const) : []);
}

export type MyOrder = OrderBase & { item_issues: { decision: string | null }[] };
export const getMyOrders = async (userId: string): Promise<MyOrder[]> => (userId ? read<MyOrder[]>("my_orders") : []);

/** One order with everything the caller may see. The backend leaves out the rest. */
export const getOrder = cache(async (id: string) => {
  if (!z.guid().safeParse(id).success) notFound();
  const result = await rpc<RawOrder>("order_detail", { p_order_id: id });
  if (!result.ok && result.code === "not_found") notFound();
  if (!result.ok) throw new Error("order_unavailable");
  const data = result.data;

  const rows = data.order_items.filter((i) => !i.removed_at).sort((a, b) => a.created_at.localeCompare(b.created_at) || a.id.localeCompare(b.id));
  const [photoLinks, issueLinks] = await Promise.all([
    signPhotos("item-photos", rows.flatMap((i) => latestPhotos(i.item_photos).map((p) => p.storage_path))),
    signPhotos("issue-photos", rows.flatMap((i) => i.item_issues.flatMap((s) => s.photo_paths))),
  ]);
  const items = rows.map((item) => ({
    ...item,
    photos: latestPhotos(item.item_photos).flatMap((p) => photoLinks.get(p.storage_path) ?? []),
    issues: item.item_issues
      .sort((a, b) => a.created_at.localeCompare(b.created_at))
      .map((issue) => ({ ...issue, photos: issue.photo_paths.flatMap((p) => issueLinks.get(p) ?? []) })),
  }));

  const sum = (list: { amount_halalas: number }[]) => list.reduce((total, row) => total + row.amount_halalas, 0);
  const paid = sum(data.payments.filter((p) => p.status === "paid")) - sum(data.refunds.filter((r) => r.status !== "failed"));
  return {
    ...data, items, paid,
    due: data.status === "cancelled" ? 0 : Math.max(0, data.total_halalas - paid),
    events: data.order_events.sort((a, b) => a.seq - b.seq),
  };
});
export type OrderDetail = Awaited<ReturnType<typeof getOrder>>;
export type OrderItem = OrderDetail["items"][number];

/** The address is copied into the order as JSON. */
const Address = z.object({
  district: z.string().nullish(), street: z.string().nullish(), building: z.string().nullish(), notes: z.string().nullish(),
});
export function addressText(address: unknown, separator: string): string {
  const parsed = Address.safeParse(address);
  if (!parsed.success) return "";
  const { district, street, building, notes } = parsed.data;
  return [district, street, building, notes].filter(Boolean).join(separator);
}

/** Opens the pin in the phone's or computer's map. */
export function mapLink(address: unknown): string | null {
  const pin = z.object({ latitude: z.number(), longitude: z.number() }).safeParse(address).data;
  return pin ? `https://www.google.com/maps/search/?api=1&query=${pin.latitude},${pin.longitude}` : null;
}
