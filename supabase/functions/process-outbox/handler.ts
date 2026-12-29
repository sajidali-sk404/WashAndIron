import type { Db } from "../_shared/db.ts";
import { AppError, fromDb } from "../_shared/errors.ts";
import type {
  InvoiceProvider,
  PushProvider,
} from "../_shared/providers/messaging.ts";
import type { PaymentProvider } from "../_shared/providers/payment.ts";

export interface OutboxDeps {
  admin: Db;
  push: PushProvider;
  invoices: InvoiceProvider;
  payments: PaymentProvider;
}

interface OutboxRow {
  id: string;
  topic: string;
  payload: Record<string, string>;
}

const STATUS_TITLES: Record<string, [string, string]> = {
  rider_assigned: ["تم تعيين مندوب", "A rider is assigned"],
  awaiting_confirmation: [
    "راجع قطعك ووافق عليها",
    "Review and approve your items",
  ],
  received: ["وصلت ملابسك إلى المغسلة", "Your items reached the laundry"],
  processing: ["بدأنا التنظيف", "Cleaning has started"],
  ready: ["طلبك جاهز", "Your order is ready"],
  out_for_delivery: ["طلبك في الطريق", "Your order is on the way"],
  delivered: ["تم التسليم", "Delivered"],
  cancelled: ["تم إلغاء الطلب", "Order cancelled"],
};

// deno-lint-ignore no-explicit-any
async function one(query: PromiseLike<{ data: any; error: any }>) {
  const { data, error } = await query;
  if (error) throw fromDb(error);
  return data;
}

async function notify(
  deps: OutboxDeps,
  userId: string,
  title: [string, string],
  orderId: string,
) {
  const rows = await one(
    deps.admin.from("device_tokens").select("token").eq("user_id", userId),
  );
  if (!rows?.length) return;
  await deps.push.send(rows.map((r: { token: string }) => r.token), {
    title_ar: title[0],
    title_en: title[1],
    data: { order_id: orderId },
  });
}

async function notifyCustomer(
  deps: OutboxDeps,
  orderId: string,
  title: [string, string],
) {
  const order = await one(
    deps.admin.from("orders").select("customer_id").eq("id", orderId).single(),
  );
  await notify(deps, order.customer_id, title, orderId);
}

async function refund(deps: OutboxDeps, refundId: string) {
  const row = await one(
    deps.admin.from("refunds")
      .select(
        "status, amount_halalas, payment_id, payments(method, provider_payment_id)",
      )
      .eq("id", refundId).single(),
  );
  // Cash is returned in person and recorded by a manager.
  if (row.status !== "pending" || row.payments.method !== "online") return;

  const done = await one(
    deps.admin.from("refunds").select("amount_halalas")
      .eq("payment_id", row.payment_id).eq("status", "succeeded"),
  );
  const alreadyRecorded = done.reduce(
    (sum: number, r: { amount_halalas: number }) => sum + r.amount_halalas,
    0,
  );

  // If an earlier attempt refunded but failed to record it, do not refund twice.
  const providerId = row.payments.provider_payment_id;
  const current = await deps.payments.fetchPayment(providerId);
  const result = current.refundedHalalas >= alreadyRecorded + row.amount_halalas
    ? { refundId: `reconciled:${refundId}` }
    : await deps.payments.refund(providerId, row.amount_halalas);

  await one(deps.admin.rpc("set_refund_result", {
    p_refund_id: refundId,
    p_succeeded: true,
    p_provider_refund_id: result.refundId,
  }));
}

async function dispatch(deps: OutboxDeps, row: OutboxRow) {
  const { payload } = row;
  switch (row.topic) {
    case "order_status_changed": {
      const title = STATUS_TITLES[payload.status];
      if (title) await notifyCustomer(deps, payload.order_id, title);
      return;
    }
    case "job_assigned":
      return await notify(
        deps,
        payload.rider_id,
        ["مهمة جديدة", "New job"],
        payload.order_id,
      );
    case "issue_reported":
      return await notifyCustomer(deps, payload.order_id, [
        "قطعة تحتاج قرارك",
        "An item needs your decision",
      ]);
    case "payment_received":
      return await notifyCustomer(deps, payload.order_id, [
        "تم استلام الدفعة",
        "Payment received",
      ]);
    case "refund_requested":
      return await refund(deps, payload.refund_id);
    case "invoice_requested": {
      const invoice = await one(
        deps.admin.from("invoices").select(
          "id, kind, status, amount_halalas, vat_halalas",
        )
          .eq("id", payload.invoice_id).single(),
      );
      if (invoice.status === "issued") return;
      const { reference } = await deps.invoices.issue({
        invoiceId: invoice.id,
        kind: invoice.kind,
        amountHalalas: invoice.amount_halalas,
        vatHalalas: invoice.vat_halalas,
      });
      await one(deps.admin.rpc("set_invoice_result", {
        p_invoice_id: invoice.id,
        p_succeeded: true,
        p_provider_ref: reference,
      }));
      return;
    }
    default:
      throw new AppError("unknown_topic");
  }
}

export async function processOutbox(deps: OutboxDeps): Promise<Response> {
  const rows: OutboxRow[] = await one(
    deps.admin.rpc("claim_outbox", { p_limit: 50 }),
  );
  let failed = 0;
  for (const row of rows) {
    let failure: string | null = null;
    try {
      await dispatch(deps, row);
    } catch (error) {
      failure = error instanceof AppError ? error.code : "send_failed";
      failed++;
    }
    await one(
      deps.admin.rpc("complete_outbox", { p_id: row.id, p_error: failure }),
    );
  }
  return Response.json({ processed: rows.length - failed, failed });
}
