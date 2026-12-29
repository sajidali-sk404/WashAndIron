import { withSupabase } from "npm:@supabase/server@1";
import { AppError, fromDb, handle } from "../_shared/errors.ts";
import { parseBody, z } from "../_shared/validate.ts";

// The client chooses the ids; the server decides the amount.
const Body = z.strictObject({ payment_id: z.uuid(), order_id: z.uuid() });

export default {
  fetch: withSupabase({ auth: "user" }, (req, ctx) =>
    handle(async (r) => {
      const body = await parseBody(r, Body);
      const customerId = ctx.userClaims?.id;
      if (!customerId) throw new AppError("not_allowed", 403);

      const { data, error } = await ctx.supabaseAdmin.rpc("create_payment", {
        p_payment_id: body.payment_id,
        p_order_id: body.order_id,
        p_customer_id: customerId,
      });
      if (error) throw fromDb(error);
      // The app must send `payment_id` in the provider's payment metadata.
      return Response.json(data);
    })(req)),
};
