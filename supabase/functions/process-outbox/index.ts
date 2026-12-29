import { withSupabase } from "npm:@supabase/server@1";
import { handle } from "../_shared/errors.ts";
import {
  invoiceProvider,
  pushProvider,
} from "../_shared/providers/messaging.ts";
import { paymentProvider } from "../_shared/providers/payment.ts";
import { processOutbox } from "./handler.ts";

export default {
  fetch: withSupabase(
    { auth: "secret" },
    (req, ctx) =>
      handle(() =>
        processOutbox({
          admin: ctx.supabaseAdmin,
          push: pushProvider(),
          invoices: invoiceProvider(),
          payments: paymentProvider(),
        })
      )(req),
  ),
};
