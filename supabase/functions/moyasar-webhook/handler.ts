import type { Db } from "../_shared/db.ts";
import { AppError } from "../_shared/errors.ts";
import { settlePayment } from "../_shared/payments.ts";
import type { PaymentProvider } from "../_shared/providers/payment.ts";
import { safeEqual } from "../_shared/secrets.ts";
import { parseBody, z } from "../_shared/validate.ts";

const Event = z.object({
  id: z.string().min(1).max(100),
  type: z.string(),
  secret_token: z.string(),
  data: z.object({ id: z.string().max(100).optional() }),
});

export async function moyasarWebhook(
  req: Request,
  deps: { secret: string; admin: Db; provider: PaymentProvider },
): Promise<Response> {
  const event = await parseBody(req, Event);
  if (!await safeEqual(event.secret_token, deps.secret)) {
    throw new AppError("not_allowed", 401);
  }
  // Refunds are recorded by process-outbox; other events change nothing.
  if (
    !["payment_paid", "payment_failed"].includes(event.type) || !event.data.id
  ) {
    return Response.json({ ignored: true });
  }
  try {
    return Response.json(
      await settlePayment(
        deps.admin,
        deps.provider,
        event.data.id,
        null,
        event.id,
      ),
    );
  } catch (error) {
    // A payment that is not ours must not be retried forever.
    if (
      error instanceof AppError &&
      ["not_found", "payment_mismatch"].includes(error.code)
    ) {
      console.warn("webhook_ignored", error.code);
      return Response.json({ ignored: true });
    }
    throw error;
  }
}
