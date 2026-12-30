// Work that only the server may do: payments, the outbox, retention and first-time setup.
import { canViewMoney, type Ctx, deny, enqueue, fail, later, now, type Row, user, uuid } from "./core.ts";
import { notify } from "./notifications.ts";
import type { PaymentProvider, ProviderPayment } from "./providers/payment.ts";
import { getOrder, netPaid } from "./rules/orders.ts";
import { id, parse } from "./valid.ts";

/**
 * The payment for what is still owed. Charged only after confirmation. The open one is
 * used again, so pressing Pay twice cannot make two pages that both take money.
 */
export function startPayment(c: Ctx, orderId: string) {
  const me = user(c);
  const order = getOrder(c, orderId);
  if (order.customer_id !== me.id) deny();
  if (order.confirmed_revision !== order.items_revision
    || ["booked", "rider_assigned", "itemizing", "awaiting_confirmation", "cancelled"].includes(order.status)) fail("invalid_status");
  const due = order.total_halalas - netPaid(c, order.id);
  if (due <= 0) fail("nothing_due");
  const open = c.db.all(`select p.id, p.amount_halalas, i.invoice_id, i.url from payments p
    left join payment_invoices i on i.payment_id = p.id where p.order_id = ? and p.status in ('initiated','failed')`, order.id);
  const same = open.find((p) => p.amount_halalas === due);
  const id = same?.id ?? uuid();
  if (!same) c.db.insert("payments", { id, order_id: order.id, method: "online", amount_halalas: due, provider: "moyasar", created_at: now() });
  return { paymentId: id as string, amount: due, url: (same?.url ?? null) as string | null, number: order.order_number as string };
}

/** Pages made for an amount that is no longer owed. */
export function outdatedInvoices(c: Ctx, orderId: string) {
  const due = orderDue(c, orderId);
  return openInvoices(c, orderId).filter((i) =>
    c.db.one("select amount_halalas from payments where id = ?", i.payment_id)!.amount_halalas !== due);
}

/**
 * Payment pages of this order that may still take money. A declined card leaves the page
 * open for another try, so a failed payment is still watched.
 */
export function openInvoices(c: Ctx, orderId: string) {
  return c.db.all(`select p.id as payment_id, i.invoice_id from payments p join payment_invoices i on i.payment_id = p.id
    where p.order_id = ? and p.status in ('initiated','failed')`, parse(id, orderId)) as { payment_id: string; invoice_id: string }[];
}
export function orderDue(c: Ctx, orderId: string): number {
  const order = getOrder(c, orderId);
  return Math.max(order.total_halalas - netPaid(c, order.id), 0);
}
export function ownsOrder(c: Ctx, orderId: string) {
  const me = user(c);
  if (getOrder(c, orderId).customer_id !== me.id) deny();
}

export function visiblePayment(c: Ctx, paymentId: string) {
  user(c);
  const payment = c.db.one("select order_id from payments where id = ?", parse(id, paymentId));
  if (!payment || !canViewMoney(c, payment.order_id)) fail("not_found");
}

/** `found` comes from fetching the payment at the provider, never from a redirect or a webhook body. */
export function recordPayment(c: Ctx, found: ProviderPayment, eventId: string | null): string {
  const payment = c.db.one("select * from payments where id = ?", found.paymentId) ?? fail("not_found");
  if (eventId && !c.db.run("insert into webhook_events (provider, event_id) values ('moyasar', ?) on conflict do nothing", eventId)) {
    return payment.status;
  }
  if (found.status === "pending") return "initiated";
  if (found.status === "paid" && (found.amountHalalas !== payment.amount_halalas || found.currency !== "SAR")) fail("payment_mismatch");
  // A second attempt for the same record is only accepted after a failure.
  if (payment.provider_payment_id && payment.provider_payment_id !== found.id && payment.status !== "failed") fail("payment_mismatch");
  if (payment.status === "paid") return "paid";
  c.db.run("update payments set status = ?, provider_payment_id = ?, paid_at = ? where id = ?",
    found.status, found.id, found.status === "paid" ? now() : null, payment.id);
  if (found.status === "paid") {
    enqueue(c, "payment_received", `paid:${payment.id}`, { order_id: payment.order_id, payment_id: payment.id });
    notify(c, payment.order_id, "payment_received", "managers");
  }
  return found.status;
}

// Outbox -------------------------------------------------------------------

/** Hands out due rows once; they come back later if never completed. */
export function claimOutbox(c: Ctx): Row[] {
  const rows = c.db.all("select * from outbox where processed_at is null and next_attempt_at <= ? and attempts < 10 order by next_attempt_at limit 50", now());
  for (const row of rows) {
    row.attempts++;
    c.db.run("update outbox set attempts = ?, next_attempt_at = ? where id = ?", row.attempts, later(300_000), row.id);
  }
  return rows;
}
export function completeOutbox(c: Ctx, row: Row, error: string | null) {
  c.db.run("update outbox set processed_at = ?, last_error = ?, next_attempt_at = ? where id = ?",
    error ? null : now(), error, later(row.attempts * row.attempts * 60_000), row.id);
}

/** Push has no provider yet. Invoices and refunds use the fake provider until real ones exist. */
export async function dispatch(c: Ctx, row: Row, payments: PaymentProvider | null, tx: <T>(f: () => T) => T) {
  const payload = JSON.parse(row.payload);
  if (row.topic === "refund_requested") {
    const refund = c.db.one(`select r.status, r.amount_halalas, r.payment_id, p.method, p.provider_payment_id
      from refunds r join payments p on p.id = r.payment_id where r.id = ?`, payload.refund_id);
    // Cash is returned in person and recorded by a manager.
    if (!refund || refund.status !== "pending" || refund.method !== "online") return;
    if (!payments) fail("no_payment_provider");
    const done = c.db.one("select coalesce(sum(amount_halalas), 0) as n from refunds where payment_id = ? and status = 'succeeded'", refund.payment_id)!.n;
    // If an earlier attempt refunded but failed to record it, do not refund twice.
    const current = await payments!.fetchPayment(refund.provider_payment_id);
    const result = current.refundedHalalas >= done + refund.amount_halalas ? { refundId: `reconciled:${payload.refund_id}` }
      : await payments!.refund(refund.provider_payment_id, refund.amount_halalas);
    tx(() => c.db.run("update refunds set status = 'succeeded', provider_refund_id = ? where id = ? and status = 'pending'", result.refundId, payload.refund_id));
  } else if (row.topic === "invoice_requested") {
    if (!payments || payments.constructor.name !== "FakePaymentProvider") fail("no_invoice_provider");
    tx(() => c.db.run("update invoices set status = 'issued', provider_ref = ?, issued_at = ? where id = ? and status <> 'issued'",
      `fake_${payload.invoice_id}`, now(), payload.invoice_id));
  }
}

// Retention ----------------------------------------------------------------

/** Photos of finished orders older than the retention period. None until the period is set. */
export function expiredPhotos(c: Ctx): { id: string; storage_path: string }[] {
  const days = Number(c.db.one("select value from app_settings where key = 'photo_retention_days'")?.value ?? 0);
  if (!(days > 0)) return [];
  const before = later(-days * 86_400_000);
  return c.db.all(`select p.id, p.storage_path from item_photos p join orders o on o.id = p.order_id
    where p.created_at < ?1 and o.status in ('delivered','cancelled') and o.updated_at < ?1
    and not exists (select 1 from complaints x where x.order_id = o.id and x.closed_at is null) limit 100`, before);
}
export function purgePhoto(c: Ctx, photoId: string) {
  if (!expiredPhotos(c).some((p) => p.id === photoId)) return;
  c.db.run("insert or replace into app_settings (key, value) values ('purging', '1')");
  c.db.run("delete from item_photos where id = ?", photoId);
  c.db.run("delete from app_settings where key = 'purging'");
  c.db.insert("audit_log", { actor_id: null, action: "RETENTION_DELETE", table_name: "item_photos", row_id: photoId, created_at: now() });
}

/** The first owner of a new installation. Does nothing once an owner exists. */
export function ensureOwner(c: Ctx, phone: string) {
  if (c.db.one("select 1 from staff_members where role = 'owner' and active = 1")) return;
  let userId = c.db.one("select id from profiles where phone = ?", phone)?.id;
  if (!userId) {
    userId = uuid();
    c.db.insert("profiles", { id: userId, phone, full_name: "Owner", created_at: now() });
  }
  c.db.insert("staff_members", { id: uuid(), user_id: userId, role: "owner", created_at: now() }, "on conflict (user_id) do nothing");
}
