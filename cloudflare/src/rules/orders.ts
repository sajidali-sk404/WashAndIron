// The order workflow. Each function is the port of the Postgres function with the same
// name, and runs in one transaction inside the Durable Object.
import { randomInt, scryptSync, randomBytes, timingSafeEqual } from "node:crypto";
import {
  activeJob, type Ctx, deny, digits, enqueue, fail, hasRole, now, requireBranch, riyadh, riyadhDate,
  type Row, staffBranch, user, uuid, worksIn,
} from "../core.ts";
import { notify } from "../notifications.ts";
import { id, optional, parse, text, z } from "../valid.ts";

export function getOrder(c: Ctx, orderId: string): Row {
  return c.db.one("select * from orders where id = ?", parse(id, orderId)) ?? fail("not_found");
}

export function transitionAllowed(route: string | null, from: string, to: string): boolean {
  switch (to) {
    case "rider_assigned": return from === "booked";
    case "itemizing": return from === "awaiting_confirmation" || (route === "door" && from === "rider_assigned")
      || (route === "laundry" && from === "received");
    case "awaiting_confirmation": return from === "itemizing";
    case "confirmed": return from === "awaiting_confirmation";
    case "received": return (route === "door" && from === "confirmed") || (route === "laundry" && from === "rider_assigned");
    case "processing": return (route === "door" && from === "received") || (route === "laundry" && from === "confirmed")
      || from === "ready"; // a new problem puts a ready order back
    case "ready": return from === "processing";
    case "out_for_delivery": return from === "ready";
    case "delivered": return from === "out_for_delivery";
    // Only while the items are still with the customer.
    case "cancelled": return from === "booked" || from === "rider_assigned"
      || (route === "door" && (from === "itemizing" || from === "awaiting_confirmation"));
    default: return false;
  }
}

/** The only place that changes an order's status. */
function setStatus(c: Ctx, orderId: string, to: string, note: string | null = null) {
  const order = getOrder(c, orderId);
  if (!transitionAllowed(order.capture_route, order.status, to)) fail("invalid_status", `${order.status} -> ${to}`);
  c.db.run("update orders set status = ?, updated_at = ?, delivered_at = coalesce(?, delivered_at) where id = ?",
    to, now(), to === "delivered" ? now() : null, orderId);
  c.db.insert("order_events", { order_id: orderId, from_status: order.status, to_status: to,
    actor_id: c.me?.id ?? null, note, created_at: now() });
  enqueue(c, "order_status_changed", `status:${orderId}:${uuid()}`, { order_id: orderId, status: to });
  announce(c, order, to);
}

/** Who hears about each step. `order` is as it was before the step. */
function announce(c: Ctx, order: Row, to: string) {
  const id = order.id as string, door = order.capture_route === "door";
  switch (to) {
    case "itemizing":
      if (order.status === "awaiting_confirmation") notify(c, id, "correction_requested", "managers", door ? "pickup_rider" : "floor");
      break;
    case "awaiting_confirmation": notify(c, id, "approval_needed", "customer"); break;
    case "confirmed": notify(c, id, "order_approved", "managers", door ? "pickup_rider" : "floor"); break;
    case "received":
      notify(c, id, "received", "customer");
      notify(c, id, "items_arrived", "floor");
      break;
    case "processing":
      // Back from ready means an item is on hold, which has its own notification.
      if (order.status !== "ready") notify(c, id, "cleaning_started", "customer");
      break;
    case "ready":
      notify(c, id, "ready", "customer");
      notify(c, id, "ready_to_deliver", "desk", "delivery_rider");
      break;
    case "out_for_delivery": notify(c, id, "out_for_delivery", "customer"); break;
    case "delivered":
      notify(c, id, "delivered", "customer");
      notify(c, id, "delivery_done", "desk");
      break;
    case "cancelled": notify(c, id, "cancelled", "customer", "desk", "pickup_rider"); break;
  }
}

/** Marks the order as changed, so open screens fetch it again. */
function touch(c: Ctx, orderId: string) {
  c.db.run("update orders set updated_at = ? where id = ?", now(), orderId);
}

function recalculate(c: Ctx, orderId: string) {
  const { s } = c.db.one(
    "select coalesce(sum(unit_price_halalas), 0) as s from order_items where order_id = ? and removed_at is null and returned_at is null",
    orderId)!;
  c.db.run("update orders set subtotal_halalas = ?, total_halalas = ? + delivery_fee_halalas, updated_at = ? where id = ?",
    s, s, now(), orderId);
}
function bumpRevision(c: Ctx, orderId: string) {
  c.db.run("update orders set items_revision = items_revision + 1 where id = ?", orderId);
  recalculate(c, orderId);
}

/** Money received minus money returned or being returned. */
export function netPaid(c: Ctx, orderId: string): number {
  return c.db.one(`select
    (select coalesce(sum(amount_halalas), 0) from payments where order_id = ?1 and status = 'paid')
    - (select coalesce(sum(amount_halalas), 0) from refunds where order_id = ?1 and status <> 'failed') as n`, orderId)!.n;
}

function endJobs(c: Ctx, orderId: string, kind: string, status: string) {
  c.db.run("update rider_jobs set status = ?, completed_at = ? where order_id = ? and kind = ? and status = 'active'",
    status, now(), orderId, kind);
}

/** Who may list items: the rider at the door, or laundry staff for sealed bags. */
function requireItemWorker(c: Ctx, order: Row, status = order.status) {
  const may = worksIn(c, order.branch_id, "branch_manager")
    || (order.capture_route === "door" && activeJob(c, order.id, "pickup"))
    || (order.capture_route === "laundry" && worksIn(c, order.branch_id, "laundry_staff"));
  if (!may) deny();
  if (status !== "itemizing") fail("invalid_status");
}

/** A period that ends at or before it starts runs past midnight. */
const within = (slot: Row, time: string) => time >= slot.starts_at && (slot.ends_at <= slot.starts_at || time <= slot.ends_at);

/** Booking costs nothing until approval, so unfinished orders are limited. */
const MAX_OPEN_ORDERS = 20;

const Booking = z.object({
  p_order_id: id, p_service_id: id, p_address_id: id, p_slot_id: id, p_price_list_id: z.string().max(60),
  p_pickup_date: z.iso.date(), p_pickup_time: z.string().regex(/^([01]\d|2[0-3]):[0-5]\d$/),
  // Payment is online only.
  p_payment_method: z.literal("online").optional(), p_notes: optional(500),
  p_organization_id: id.nullish(),
  p_items: z.array(z.object({ item_type_id: id, quantity: z.int().min(1).max(2000) })).min(1).max(100),
});

export const currentPriceList = (c: Ctx): Row | null =>
  c.db.one("select * from price_lists where published_at is not null and effective_from <= ? order by effective_from desc, published_at desc limit 1", now());

export function book_order(c: Ctx, args: Row) {
  const me = user(c);
  const a = parse(Booking, args, "invalid_items");
  const done = c.db.one("select * from orders where id = ?", a.p_order_id);
  if (done) {
    if (done.customer_id !== me.id) deny();
    return { order_id: done.id, order_number: done.order_number, total_halalas: done.estimated_total_halalas };
  }
  if (!c.db.one("select 1 from profiles where id = ? and full_name is not null and phone is not null", me.id)) {
    fail("profile_incomplete");
  }
  let business: Row | null = null;
  if (a.p_organization_id) {
    business = c.db.one("select * from organizations where id = ? and owner_id = ?", a.p_organization_id, me.id)
      ?? fail("business_not_found");
  }
  if (c.db.one("select count(*) as n from orders where customer_id = ? and status not in ('delivered','cancelled')", me.id)!.n >= MAX_OPEN_ORDERS) {
    fail("too_many_orders");
  }
  const list = currentPriceList(c);
  if (!list || a.p_price_list_id !== list.id) fail("price_changed", list?.id ?? "");
  const address = c.db.one("select * from addresses where id = ? and customer_id = ? and deleted_at is null", a.p_address_id, me.id)
    ?? fail("address_not_found");
  const zone = c.db.one("select z.* from zones z join branches b on b.id = z.branch_id and b.active = 1 where z.id = ? and z.active = 1", address.zone_id)
    ?? fail("zone_unavailable");
  if (!c.db.one("select 1 from services where id = ? and active = 1", a.p_service_id)) fail("service_unavailable");

  const slot = c.db.one("select * from time_slots where id = ? and active = 1 and branch_id = ?", a.p_slot_id, zone.branch_id);
  const weekday = new Date(`${a.p_pickup_date}T00:00:00Z`).getUTCDay();
  if (!slot || weekday !== slot.weekday || a.p_pickup_date > riyadhDate(30)
    || !within(slot, `${a.p_pickup_time}:00`)
    || `${a.p_pickup_date}T${a.p_pickup_time}:00` <= riyadh().slice(0, 19)) fail("slot_unavailable");
  const taken = c.db.one("select count(*) as n from orders where pickup_slot_id = ? and pickup_date = ? and status <> 'cancelled'",
    slot.id, a.p_pickup_date)!.n;
  if (taken >= slot.capacity) fail("slot_full");

  const most = a.p_organization_id ? 2000 : 200;
  const basket = new Map<string, number>();
  for (const item of a.p_items) {
    if (item.quantity > most) fail("invalid_items");
    basket.set(item.item_type_id, (basket.get(item.item_type_id) ?? 0) + item.quantity);
  }
  let subtotal = 0;
  const estimate = [...basket].map(([item_type_id, quantity]) => {
    const price = c.db.one(`select e.price_halalas as p from price_list_entries e join item_types t on t.id = e.item_type_id and t.active = 1
      where e.price_list_id = ? and e.service_id = ? and e.item_type_id = ?`, list.id, a.p_service_id, item_type_id)
      ?? fail("item_not_offered");
    subtotal += price.p * quantity;
    return { item_type_id, quantity, unit_price_halalas: price.p };
  });
  // One million riyals is a typing mistake, not an order.
  if (subtotal > 100_000_000) fail("invalid_items");

  c.db.run("insert into counters (name, value) values ('order', 1001) on conflict (name) do update set value = value + 1");
  const number = `WI-${c.db.one("select value from counters where name = 'order'")!.value}`;
  const total = subtotal + list.delivery_fee_halalas;
  c.db.insert("orders", {
    id: a.p_order_id, order_number: number, customer_id: me.id, branch_id: zone.branch_id, zone_id: zone.id,
    service_id: a.p_service_id, price_list_id: list.id, pickup_date: a.p_pickup_date, pickup_slot_id: slot.id,
    // Copied, so later edits of the address do not move the order.
    address: JSON.stringify({ district: address.district, street: address.street, building: address.building,
      notes: address.notes, latitude: address.latitude, longitude: address.longitude }),
    notes: a.p_notes, payment_method: "online", estimate: JSON.stringify(estimate),
    estimated_total_halalas: total, delivery_fee_halalas: list.delivery_fee_halalas, total_halalas: total,
    organization_id: a.p_organization_id ?? null,
    business: business && JSON.stringify({ name: business.name, cr_number: business.cr_number, vat_number: business.vat_number }),
    created_at: now(), updated_at: now(),
  });
  c.db.insert("order_pickup_times", { order_id: a.p_order_id, time: `${a.p_pickup_time}:00` });
  c.db.insert("order_events", { order_id: a.p_order_id, to_status: "booked", actor_id: me.id, created_at: now() });
  enqueue(c, "order_status_changed", `status:${a.p_order_id}:booked`, { order_id: a.p_order_id, status: "booked" });
  notify(c, a.p_order_id, "new_order", "desk");
  return { order_id: a.p_order_id, order_number: number, total_halalas: total };
}

export function cancel_order(c: Ctx, args: Row) {
  const me = user(c);
  const order = getOrder(c, args.p_order_id);
  if (order.customer_id !== me.id) requireBranch(c, order.branch_id, "branch_manager", "dispatcher");
  if (order.status === "cancelled") return null;
  const reason = parse(optional(500), args.p_reason);
  setStatus(c, order.id, "cancelled", reason);
  c.db.run("update orders set cancel_reason = ? where id = ?", reason, order.id);
  endJobs(c, order.id, "pickup", "cancelled");
  return null;
}

const parseJson = (value: string) => JSON.parse(value);

export function confirm_order(c: Ctx, args: Row) {
  const me = user(c);
  const order = getOrder(c, args.p_order_id);
  const revision = parse(z.int(), args.p_revision);
  if (order.customer_id !== me.id) deny();
  if (order.confirmed_revision === revision && order.items_revision === revision
    && c.db.one("select 1 from confirmations where order_id = ? and revision = ?", order.id, revision)) return null;
  if (order.status !== "awaiting_confirmation") fail("invalid_status");
  if (revision !== order.items_revision) fail("stale_revision", String(order.items_revision));

  const items = c.db.all("select * from order_items where order_id = ? and removed_at is null and returned_at is null order by created_at, id", order.id)
    .map((i) => ({
      item_id: i.id, item_type_id: i.item_type_id, unit_price_halalas: i.unit_price_halalas,
      conditions: parseJson(i.conditions), condition_note: i.condition_note, count_only: !!i.count_only,
      // The newest version of each view.
      photos: c.db.all("select id as photo_id, view_no, max(version) as version from item_photos where item_id = ? group by view_no order by view_no", i.id),
    }));
  c.db.insert("confirmations", { id: uuid(), order_id: order.id, revision, total_halalas: order.total_halalas,
    snapshot: JSON.stringify({ delivery_fee_halalas: order.delivery_fee_halalas, subtotal_halalas: order.subtotal_halalas,
      total_halalas: order.total_halalas, items }), confirmed_by: me.id, created_at: now() });
  c.db.run("update orders set confirmed_revision = ? where id = ?", revision, order.id);
  setStatus(c, order.id, "confirmed");
  return null;
}

export function request_correction(c: Ctx, args: Row) {
  const me = user(c);
  const order = getOrder(c, args.p_order_id);
  if (order.customer_id !== me.id && !worksIn(c, order.branch_id, "branch_manager")
    && !(order.capture_route === "door" && activeJob(c, order.id, "pickup"))
    && !(order.capture_route === "laundry" && worksIn(c, order.branch_id, "laundry_staff"))) deny();
  if (order.status === "itemizing") return null;
  if (order.status !== "awaiting_confirmation") fail("invalid_status");
  setStatus(c, order.id, "itemizing", typeof args.p_note === "string" ? args.p_note.slice(0, 500) : null);
  return null;
}

/** Applies a decision on one item. The order's confirmation stays valid. */
function applyDecision(c: Ctx, issueId: string, decision: "proceed" | "return" | "found") {
  const issue = c.db.one("select * from item_issues where id = ?", issueId) ?? fail("not_found");
  if (issue.decision) {
    if (issue.decision === decision) return;
    fail("already_decided");
  }
  c.db.run("update item_issues set decision = ?, decided_by = ?, decided_at = ? where id = ?", decision, c.me?.id ?? null, now(), issueId);
  touch(c, issue.order_id);
  notify(c, issue.order_id, "issue_decided", "managers", "floor");
  if (decision !== "return") return;

  c.db.run("update order_items set returned_at = ? where id = ?", now(), issue.item_id);
  recalculate(c, issue.order_id);
  const order = getOrder(c, issue.order_id);
  // Refund whatever was paid above the new total.
  let excess = netPaid(c, order.id) - order.total_halalas;
  for (const payment of c.db.all(`select p.id, p.amount_halalas - (select coalesce(sum(amount_halalas), 0) from refunds r
      where r.payment_id = p.id and r.status <> 'failed') as left_over from payments p
      where p.order_id = ? and p.status = 'paid' order by p.paid_at desc`, order.id)) {
    if (excess <= 0) break;
    const part = Math.min(excess, payment.left_over);
    if (part <= 0) continue;
    const refundId = uuid();
    c.db.insert("refunds", { id: refundId, order_id: order.id, payment_id: payment.id, issue_id: issueId,
      amount_halalas: part, created_at: now() });
    enqueue(c, "refund_requested", `refund:${refundId}`, { refund_id: refundId });
    notify(c, order.id, "refund_started", "customer", "managers");
    // A refund on an invoiced order needs a credit note.
    if (c.db.one("select 1 from invoices where order_id = ? and kind = 'invoice'", order.id)) {
      createInvoice(c, order.id, "credit_note", part, refundId);
    }
    excess -= part;
  }
}

export function createInvoice(c: Ctx, orderId: string, kind: string, amount: number, refundId: string | null) {
  const invoiceId = uuid();
  c.db.insert("invoices", { id: invoiceId, order_id: orderId, kind, refund_id: refundId, amount_halalas: amount,
    vat_halalas: Math.round((amount * 15) / 115), created_at: now() });
  enqueue(c, "invoice_requested", `invoice:${invoiceId}`, { invoice_id: invoiceId });
  return invoiceId;
}

export function decide_issue(c: Ctx, args: Row) {
  const me = user(c);
  if (!c.db.one("select 1 from item_issues i join orders o on o.id = i.order_id where i.id = ? and o.customer_id = ?",
    parse(id, args.p_issue_id), me.id)) deny();
  if (args.p_decision !== "proceed" && args.p_decision !== "return") fail("invalid_decision");
  applyDecision(c, args.p_issue_id, args.p_decision);
  return null;
}

const hashCode = (code: string, salt: string) => scryptSync(code, salt, 32);

export function issue_delivery_code(c: Ctx, args: Row) {
  const me = user(c);
  const order = getOrder(c, args.p_order_id);
  if (order.customer_id !== me.id) deny();
  if (order.status !== "ready" && order.status !== "out_for_delivery") fail("invalid_status");
  const code = String(randomInt(1_000_000)).padStart(6, "0");
  const salt = randomBytes(16).toString("hex");
  c.db.insert("delivery_codes", { order_id: order.id, code_hash: `${salt}:${hashCode(code, salt).toString("hex")}`, created_at: now() },
    "on conflict (order_id) do update set code_hash = excluded.code_hash, attempts = 0, created_at = excluded.created_at");
  return code;
}

export function file_complaint(c: Ctx, args: Row) {
  const me = user(c);
  if (!c.db.one("select 1 from orders where id = ? and customer_id = ?", parse(id, args.p_order_id), me.id)) deny();
  const added = c.db.run("insert into complaints (id, order_id, customer_id, message, created_at) values (?, ?, ?, ?, ?) on conflict (id) do nothing",
    parse(id, args.p_id), args.p_order_id, me.id, parse(text(2000).min(1), args.p_message), now());
  if (added) notify(c, args.p_order_id, "complaint_filed", "managers");
  return null;
}

export function close_complaint(c: Ctx, args: Row) {
  user(c);
  const found = c.db.one("select o.branch_id, x.order_id from complaints x join orders o on o.id = x.order_id where x.id = ?", parse(id, args.p_id)) ?? deny();
  requireBranch(c, found.branch_id, "branch_manager");
  const closed = c.db.run("update complaints set response = ?, closed_at = ? where id = ? and closed_at is null",
    parse(text(2000), args.p_response), now(), args.p_id);
  if (closed) notify(c, found.order_id, "complaint_answered", "customer");
  return null;
}

export function assign_rider(c: Ctx, args: Row) {
  user(c);
  const order = getOrder(c, args.p_order_id);
  requireBranch(c, order.branch_id, "branch_manager", "dispatcher");
  const rider = parse(id, args.p_rider_id);
  const kind = parse(z.enum(["pickup", "delivery"]), args.p_kind);
  if (!c.db.one("select 1 from staff_members where user_id = ? and role = 'rider' and active = 1 and branch_id = ?", rider, order.branch_id)) {
    fail("invalid_rider");
  }
  const allowed = kind === "pickup" ? ["booked", "rider_assigned"] : ["processing", "ready", "out_for_delivery"];
  if (!allowed.includes(order.status)) fail("invalid_status");
  if (c.db.one("select 1 from rider_jobs where order_id = ? and kind = ? and status = 'active' and rider_id = ?", order.id, kind, rider)) return null;
  notify(c, order.id, "job_removed", `${kind}_rider`);
  endJobs(c, order.id, kind, "cancelled");
  c.db.insert("rider_jobs", { id: uuid(), order_id: order.id, rider_id: rider, kind, created_at: now() });
  enqueue(c, "job_assigned", `job:${order.id}:${kind}:${uuid()}`, { order_id: order.id, rider_id: rider });
  notify(c, order.id, `${kind}_assigned`, { user: rider });
  if (order.status === "booked") {
    setStatus(c, order.id, "rider_assigned");
    notify(c, order.id, "rider_assigned", "customer");
  }
  return null;
}

export function start_itemizing(c: Ctx, args: Row) {
  user(c);
  const order = getOrder(c, args.p_order_id);
  if (order.capture_route === "laundry") requireBranch(c, order.branch_id, "branch_manager", "laundry_staff");
  else if (!activeJob(c, order.id, "pickup")) deny();
  if (order.status === "itemizing") return null;
  if (order.capture_route === null) {
    if (order.status !== "rider_assigned") fail("invalid_status");
    c.db.run("update orders set capture_route = 'door' where id = ?", order.id);
  }
  setStatus(c, order.id, "itemizing");
  return null;
}

export function receive_bags(c: Ctx, args: Row) {
  user(c);
  const order = getOrder(c, args.p_order_id);
  if (!activeJob(c, order.id, "pickup")) deny();
  if (order.status !== "rider_assigned" || order.capture_route === "door") fail("invalid_status");
  const bags = parse(z.array(z.object({ id, seal_code: text(40).min(1) })).min(1).max(100), args.p_bags, "invalid_items");
  c.db.run("update orders set capture_route = 'laundry', updated_at = ? where id = ?", now(), order.id);
  notify(c, order.id, "bags_collected", "floor");
  for (const bag of bags) {
    c.db.insert("bags", { id: bag.id, order_id: order.id, seal_code: digits(bag.seal_code), created_at: now() }, "on conflict (id) do nothing");
  }
  return null;
}

export function send_out_for_delivery(c: Ctx, args: Row) {
  user(c);
  const order = getOrder(c, args.p_order_id);
  if (!activeJob(c, order.id, "delivery")) requireBranch(c, order.branch_id, "branch_manager", "dispatcher");
  if (order.status === "out_for_delivery") return null;
  if (!c.db.one("select 1 from rider_jobs where order_id = ? and kind = 'delivery' and status = 'active'", order.id)) fail("rider_required");
  // Paid online before it leaves: the rider takes no money.
  if (netPaid(c, order.id) < order.total_halalas) fail("payment_required");
  setStatus(c, order.id, "out_for_delivery");
  return null;
}

/** Returns {ok, code} instead of failing, so wrong attempts are still counted. */
export function complete_delivery(c: Ctx, args: Row) {
  const me = user(c);
  const order = getOrder(c, args.p_order_id);
  if (order.status === "delivered" && c.db.one(
    "select 1 from rider_jobs where order_id = ? and kind = 'delivery' and status = 'completed' and rider_id = ?", order.id, me.id)) return { ok: true };
  if (!activeJob(c, order.id, "delivery")) deny();
  if (order.status !== "out_for_delivery") fail("invalid_status");
  if (netPaid(c, order.id) < order.total_halalas) return { ok: false, code: "payment_required" };
  const stored = c.db.one("select * from delivery_codes where order_id = ?", order.id);
  if (!stored) return { ok: false, code: "code_not_issued" };
  if (stored.attempts >= 5) return { ok: false, code: "too_many_attempts" };
  const [salt, hash] = stored.code_hash.split(":");
  if (!timingSafeEqual(hashCode(digits(String(args.p_code ?? "")), salt), Buffer.from(hash, "hex"))) {
    c.db.run("update delivery_codes set attempts = attempts + 1 where order_id = ?", order.id);
    return { ok: false, code: "wrong_code" };
  }
  setStatus(c, order.id, "delivered");
  endJobs(c, order.id, "delivery", "completed");
  return { ok: true };
}

export function upsert_item(c: Ctx, args: Row) {
  const me = user(c);
  const order = getOrder(c, args.p_order_id);
  requireItemWorker(c, order);
  const a = parse(z.object({
    p_item_id: id, p_item_type_id: id, p_bag_id: id.nullish(), p_count_only: z.boolean().nullish(),
    p_conditions: z.array(z.string().max(30)).max(10).nullish(), p_condition_note: optional(500),
  }), args);
  const price = c.db.one("select price_halalas as p from price_list_entries where price_list_id = ? and service_id = ? and item_type_id = ?",
    order.price_list_id, order.service_id, a.p_item_type_id) ?? fail("item_not_offered");
  if (a.p_bag_id && !c.db.one("select 1 from bags where id = ? and order_id = ?", a.p_bag_id, order.id)) fail("not_found");
  const values = { item_type_id: a.p_item_type_id, bag_id: a.p_bag_id ?? null, conditions: JSON.stringify(a.p_conditions ?? []),
    condition_note: a.p_condition_note, count_only: Number(a.p_count_only ?? false) };
  const item = c.db.one("select * from order_items where id = ?", a.p_item_id);
  if (!item) {
    c.db.insert("order_items", { id: a.p_item_id, order_id: order.id, ...values, unit_price_halalas: price.p, created_by: me.id, created_at: now() });
  } else if (item.order_id !== order.id) {
    deny();
  } else if (!item.removed_at && Object.entries(values).every(([k, v]) => item[k] === v)) {
    return null;
  } else {
    c.db.run(`update order_items set item_type_id = ?, bag_id = ?, conditions = ?, condition_note = ?, count_only = ?,
      unit_price_halalas = ?, removed_at = null where id = ?`, ...Object.values(values), price.p, a.p_item_id);
  }
  bumpRevision(c, order.id);
  return null;
}

/** The row and its photos are kept. */
export function remove_item(c: Ctx, args: Row) {
  user(c);
  const item = c.db.one("select order_id from order_items where id = ?", parse(id, args.p_item_id)) ?? deny();
  const order = getOrder(c, item.order_id);
  requireItemWorker(c, order);
  if (c.db.run("update order_items set removed_at = ? where id = ? and removed_at is null", now(), args.p_item_id)) bumpRevision(c, order.id);
  return null;
}

/** Whoever may add pickup photos to this item: the assigned rider, or that branch's laundry staff. */
export function photoWorker(c: Ctx, itemId: string): { item: Row; order: Row } {
  user(c);
  const item = c.db.one("select * from order_items where id = ?", parse(id, itemId)) ?? deny();
  const order = getOrder(c, item.order_id);
  if (!((order.capture_route === "door" && activeJob(c, order.id, "pickup"))
    || (order.capture_route === "laundry" && hasRole(c, "laundry_staff") && staffBranch(c) === order.branch_id))) deny();
  return { item, order };
}

/** `uploaded` says whether the file is in storage; the Worker checks before calling. */
export function register_item_photo(c: Ctx, args: Row) {
  const { item, order } = photoWorker(c, args.p_item_id);
  const photoId = parse(id, args.p_photo_id);
  const view = parse(z.int().min(1).max(10), args.p_view_no ?? 1);
  const existing = c.db.one("select * from item_photos where id = ?", photoId);
  if (existing) return existing.item_id === item.id ? existing.version : deny();
  if (order.status !== "itemizing") fail("invalid_status");
  if (!args.uploaded) fail("photo_missing");
  const version = c.db.one("select coalesce(max(version), 0) + 1 as v from item_photos where item_id = ? and view_no = ?", item.id, view)!.v;
  c.db.insert("item_photos", { id: photoId, order_id: order.id, item_id: item.id, view_no: view, version,
    storage_path: `${order.id}/${item.id}/${photoId}.jpg`, uploaded_by: c.me!.id, created_at: now() });
  bumpRevision(c, order.id);
  return version;
}

export function submit_items(c: Ctx, args: Row) {
  user(c);
  const order = getOrder(c, args.p_order_id);
  if (order.status === "awaiting_confirmation") {
    // Repeat of a successful call: check the caller, change nothing.
    requireItemWorker(c, order, "itemizing");
    return order.items_revision;
  }
  requireItemWorker(c, order);
  if (!c.db.one("select 1 from order_items where order_id = ? and removed_at is null", order.id)) fail("no_items");
  if (c.db.one(`select 1 from order_items i where i.order_id = ? and i.removed_at is null and i.count_only = 0
    and not exists (select 1 from item_photos p where p.item_id = i.id)`, order.id)) fail("photo_missing");
  setStatus(c, order.id, "awaiting_confirmation");
  return order.items_revision;
}

/** Holds one item. The rest of the order carries on. */
export function report_issue(c: Ctx, args: Row) {
  const me = user(c);
  const item = c.db.one("select * from order_items where id = ? and removed_at is null and returned_at is null", parse(id, args.p_item_id)) ?? deny();
  const order = getOrder(c, item.order_id);
  if (!activeJob(c, order.id, "pickup")) requireBranch(c, order.branch_id, "branch_manager", "laundry_staff");
  const issueId = parse(id, args.p_issue_id);
  if (c.db.one("select 1 from item_issues where id = ? and item_id = ?", issueId, item.id)) return null;
  if (!["confirmed", "received", "processing", "ready"].includes(order.status)) fail("invalid_status");
  if (c.db.one("select 1 from item_issues where item_id = ? and decision is null", item.id)) fail("item_on_hold");
  c.db.insert("item_issues", { id: issueId, order_id: order.id, item_id: item.id,
    kind: parse(z.enum(["stain", "tear", "damage", "missing", "other"]), args.p_kind), note: parse(optional(500), args.p_note),
    reported_by: me.id, created_at: now() });
  touch(c, order.id);
  if (order.status === "ready") setStatus(c, order.id, "processing", "item on hold");
  enqueue(c, "issue_reported", `issue:${issueId}`, { order_id: order.id, issue_id: issueId });
  notify(c, order.id, "issue_found", "customer");
  notify(c, order.id, "issue_reported", "managers");
  return null;
}

export function issueWorker(c: Ctx, issueId: string): { issue: Row; order: Row } {
  user(c);
  const issue = c.db.one("select * from item_issues where id = ?", parse(id, issueId)) ?? deny();
  const order = getOrder(c, issue.order_id);
  if (!activeJob(c, order.id, "pickup")) requireBranch(c, order.branch_id, "branch_manager", "laundry_staff");
  return { issue, order };
}

export function register_issue_photo(c: Ctx, args: Row) {
  const { issue, order } = issueWorker(c, args.p_issue_id);
  const path = `${order.id}/${issue.id}/${parse(id, args.p_photo_id)}.jpg`;
  const paths: string[] = parseJson(issue.photo_paths);
  if (paths.includes(path)) return null;
  if (issue.decision) fail("already_decided");
  if (!args.uploaded) fail("photo_missing");
  c.db.run("update item_issues set photo_paths = ? where id = ?", JSON.stringify([...paths, path]), issue.id);
  touch(c, order.id);
  return null;
}

/** A missing item turned up. */
export function resolve_issue(c: Ctx, args: Row) {
  user(c);
  const found = c.db.one("select o.branch_id, i.kind from item_issues i join orders o on o.id = i.order_id where i.id = ?",
    parse(id, args.p_issue_id)) ?? deny();
  requireBranch(c, found.branch_id, "branch_manager", "laundry_staff");
  if (found.kind !== "missing") fail("invalid_decision");
  applyDecision(c, args.p_issue_id, "found");
  return null;
}

function floorStep(c: Ctx, orderId: string, to: string) {
  user(c);
  const order = getOrder(c, orderId);
  requireBranch(c, order.branch_id, "branch_manager", "laundry_staff");
  if (order.status === to) return null;
  // A ready order goes back to processing only through a reported issue.
  if (to === "processing" && order.status === "ready") fail("invalid_status");
  setStatus(c, order.id, to);
  if (to === "received") endJobs(c, order.id, "pickup", "completed");
  return null;
}
export const mark_received = (c: Ctx, a: Row) => floorStep(c, a.p_order_id, "received");
export const start_processing = (c: Ctx, a: Row) => floorStep(c, a.p_order_id, "processing");
export const mark_ready = (c: Ctx, a: Row) => floorStep(c, a.p_order_id, "ready");

export function amount_due(c: Ctx, args: Row) {
  const order = c.db.one("select * from orders where id = ?", parse(id, args.p_order_id));
  if (!order || !(activeJob(c, order.id, "delivery") || (!!c.me && (order.customer_id === c.me.id || worksIn(c, order.branch_id, "branch_manager"))))) deny();
  return order!.status === "cancelled" ? 0 : Math.max(order!.total_halalas - netPaid(c, order!.id), 0);
}

/** When invoices are issued is still undecided, so this is an explicit staff action. */
export function request_invoice(c: Ctx, args: Row) {
  user(c);
  const order = getOrder(c, args.p_order_id);
  requireBranch(c, order.branch_id, "branch_manager");
  const found = c.db.one("select id from invoices where order_id = ? and kind = 'invoice'", order.id);
  if (found) return found.id;
  if (order.confirmed_revision !== order.items_revision || ["cancelled", "itemizing", "awaiting_confirmation"].includes(order.status)
    || order.total_halalas === 0) fail("invalid_status");
  return createInvoice(c, order.id, "invoice", order.total_halalas, null);
}

