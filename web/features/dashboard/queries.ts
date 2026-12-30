import "server-only";
import { read } from "@/lib/api/server";
import type { OrderStatus } from "@/lib/orders";

export const pageSize = 25;

type Names = { name_ar: string; name_en: string };
export interface ListedOrder {
  id: string; order_number: string; status: OrderStatus; capture_route: "door" | "laundry" | null; branch_id: string;
  pickup_date: string; total_halalas: number; created_at: string; address: unknown; business: unknown;
  services: Names; branches: Names; time_slots: { starts_at: string; ends_at: string } | null;
  profiles: { full_name: string | null; phone: string | null } | null;
  rider_jobs: { kind: "pickup" | "delivery"; status: "active" | "completed" | "cancelled"; rider_id: string }[];
  item_issues: { decision: string | null }[];
}

export const listOrders = (filter: { status?: OrderStatus; open?: boolean; search?: string; page: number }) =>
  read<{ orders: ListedOrder[]; more: boolean }>("list_orders", filter);

/** Everything a dispatcher acts on, oldest pickup first. */
export async function dispatchBoard() {
  const board = await read<{ orders: ListedOrder[]; riders: { user_id: string; branch_id: string; full_name: string | null; jobs: number }[] }>("dispatch_board");
  return {
    orders: board.orders,
    riders: board.riders.map((r) => ({ id: r.user_id, branchId: r.branch_id, name: r.full_name ?? "", jobs: r.jobs })),
  };
}
export type Rider = Awaited<ReturnType<typeof dispatchBoard>>["riders"][number];

/** Names for user ids the caller may see. */
export async function namesOf(ids: (string | null)[]): Promise<Map<string, string>> {
  const unique = [...new Set(ids.filter((id): id is string => Boolean(id)))];
  if (!unique.length) return new Map();
  const found = await read<{ id: string; full_name: string | null }[]>("names_of", { ids: unique });
  return new Map(found.map((p) => [p.id, p.full_name ?? ""]));
}

export async function listCustomers(search: string) {
  const found = await read<{ id: string; full_name: string | null; phone: string | null; created_at: string; orders: number }[]>("customers", { search });
  return found.map((c) => ({ ...c, orders: [{ count: c.orders }] }));
}

export const report = (from: string, to: string) =>
  read<{ branch_id: string; orders_booked: number; orders_delivered: number; orders_cancelled: number; delivered_total_halalas: number; branch: Names | null }[]>(
    "report_summary", { p_from: from, p_to: to });
