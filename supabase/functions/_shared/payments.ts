import { AppError, fromDb } from "./errors.ts";
import type { PaymentProvider } from "./providers/payment.ts";
import type { Db } from "./db.ts";

// The provider is the only source of truth for what was paid.
export async function settlePayment(
  admin: Db,
  provider: PaymentProvider,
  providerPaymentId: string,
  expectedPaymentId: string | null,
  eventId: string | null,
): Promise<{ status: string }> {
  const payment = await provider.fetchPayment(providerPaymentId);
  if (
    !payment.paymentId ||
    (expectedPaymentId && payment.paymentId !== expectedPaymentId)
  ) {
    throw new AppError("payment_mismatch", 409);
  }
  if (payment.status === "pending") return { status: "initiated" };

  const { data, error } = await admin.rpc("record_payment_result", {
    p_payment_id: payment.paymentId,
    p_provider_payment_id: payment.id,
    p_status: payment.status,
    p_amount_halalas: payment.amountHalalas,
    p_currency: payment.currency,
    p_event_id: eventId,
  });
  if (error) throw fromDb(error);
  return { status: String(data) };
}
