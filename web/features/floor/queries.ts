import "server-only";
import { notFound } from "next/navigation";
import { z } from "zod";
import { signPhotos } from "../orders/queries";
import { type IssueKind, latestPhotos, type OrderStatus } from "@/lib/orders";
import { read, rpc } from "@/lib/api/server";

export interface QueuedOrder {
  order_id: string; order_number: string; status: OrderStatus; capture_route: "door" | "laundry" | null; service_id: string;
  pickup_date: string; items_count: number; open_issues: number; items_revision: number; updated_at: string;
}
export const getQueue = () => read<QueuedOrder[]>("staff_order_queue");

/** What staff_order_detail returns: never a name, phone number or address. */
interface Detail {
  order_id: string;
  order_number: string;
  status: OrderStatus;
  capture_route: "door" | "laundry" | null;
  service_id: string;
  items_revision: number;
  correction: string | null;
  bags: { id: string; seal_code: string }[];
  items: { id: string; item_type_id: string; bag_id: string | null; conditions: string[]; condition_note: string | null; count_only: boolean; returned_at: string | null }[];
  photos: { id: string; item_id: string; view_no: number; version: number; storage_path: string }[];
  issues: { id: string; item_id: string; kind: IssueKind; note: string | null; photo_paths: string[]; decision: "proceed" | "return" | "found" | null }[];
}

export async function getFloorOrder(id: string) {
  if (!z.guid().safeParse(id).success) notFound();
  const [detail, menu] = await Promise.all([
    rpc<Detail>("staff_order_detail", { p_order_id: id }),
    read<{ item_types: { id: string; name_ar: string; name_en: string; image_path: string | null }[] }>("catalogue"),
  ]);
  if (!detail.ok && detail.code === "not_allowed") notFound();
  if (!detail.ok) throw new Error("order_unavailable");
  const order = detail.data;
  const [links, issueLinks] = await Promise.all([
    signPhotos("item-photos", order.photos.map((p) => p.storage_path)),
    signPhotos("issue-photos", order.issues.flatMap((i) => i.photo_paths)),
  ]);
  return {
    ...order,
    items: order.items.map((item) => ({
      ...item,
      type: menu.item_types.find((type) => type.id === item.item_type_id),
      photos: latestPhotos(order.photos.filter((p) => p.item_id === item.id)).flatMap((p) => links.get(p.storage_path) ?? []),
      issues: order.issues.filter((i) => i.item_id === item.id)
        .map((issue) => ({ ...issue, photos: issue.photo_paths.flatMap((p) => issueLinks.get(p) ?? []) })),
    })),
  };
}
export type FloorOrder = Awaited<ReturnType<typeof getFloorOrder>>;
