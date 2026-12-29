import { withSupabase } from "npm:@supabase/server@1";
import { AppError, fromDb, handle } from "../_shared/errors.ts";
import { settlePayment } from "../_shared/payments.ts";
import { paymentProvider } from "../_shared/providers/payment.ts";
import { parseBody, z } from "../_shared/validate.ts";

const Body = z.strictObject({
  payment_id: z.uuid(),
  provider_payment_id: z.string().min(1).max(100),
});

// Called after the redirect. The callback is not proof: the payment is fetched.
export default {
  fetch: withSupabase({ auth: "user" }, (req, ctx) =>
    handle(async (r) => {
      const body = await parseBody(r, Body);
      // Row Level Security: only a payment the caller may see.
      const { data, error } = await ctx.supabase
        .from("payments").select("id").eq("id", body.payment_id).maybeSingle();
      if (error) throw fromDb(error);
      if (!data) throw new AppError("not_found", 404);

      return Response.json(
        await settlePayment(
          ctx.supabaseAdmin,
          paymentProvider(),
          body.provider_payment_id,
          body.payment_id,
          null,
        ),
      );
    })(req)),
};
