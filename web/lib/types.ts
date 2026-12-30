/** The same names the backend uses. */
export type StaffRole = "rider" | "laundry_staff" | "dispatcher" | "branch_manager" | "owner";
export type OrderStatus =
  | "booked" | "rider_assigned" | "itemizing" | "awaiting_confirmation" | "confirmed"
  | "received" | "processing" | "ready" | "out_for_delivery" | "delivered" | "cancelled";
export type IssueKind = "stain" | "tear" | "damage" | "missing" | "other";
