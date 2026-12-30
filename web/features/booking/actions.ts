"use server";
import { z } from "zod";
import { getUserId } from "@/lib/auth/require-role";
import { callRpc, rpc } from "@/lib/api/server";
import { failure, type Result, success } from "@/lib/errors";

export interface Slot {
  pickup_date: string;
  slot_id: string;
  starts_at: string;
  ends_at: string;
}

export async function findSlots(zoneId: string): Promise<Result<Slot[]>> {
  if (!(await getUserId())) return failure("signed_out");
  if (!z.guid().safeParse(zoneId).success) return failure("invalid_input");
  return rpc<Slot[]>("available_slots", { p_zone_id: zoneId, p_days: 30 });
}

const Booking = z.object({
  orderId: z.guid(),
  serviceId: z.guid(),
  items: z.array(z.object({ item_type_id: z.guid(), quantity: z.int().min(1).max(2000) })).min(1).max(100),
  addressId: z.guid(),
  slotId: z.guid(),
  pickupDate: z.iso.date(),
  pickupTime: z.string().regex(/^\d{2}:\d{2}$/),
  priceListId: z.guid(),
  notes: z.string().trim().max(500),
  organizationId: z.guid().nullable(),
});

/** The database prices the order. `orderId` makes a repeated request harmless. */
export async function bookOrder(input: z.input<typeof Booking>): Promise<Result<{ order_id: string }>> {
  const booking = Booking.safeParse(input);
  if (!booking.success) return failure("invalid_input");
  const b = booking.data;
  const result = await callRpc("book_order", {
    p_order_id: b.orderId, p_service_id: b.serviceId, p_items: b.items, p_address_id: b.addressId,
    p_slot_id: b.slotId, p_pickup_date: b.pickupDate, p_pickup_time: b.pickupTime, p_price_list_id: b.priceListId,
    p_notes: b.notes || undefined,
    p_organization_id: b.organizationId ?? undefined,
  });
  return result.ok ? success({ order_id: b.orderId }) : result;
}
