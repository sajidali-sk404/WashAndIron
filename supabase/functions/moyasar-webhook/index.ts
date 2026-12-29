import { withSupabase } from "npm:@supabase/server@1";
import { handle } from "../_shared/errors.ts";
import { paymentProvider } from "../_shared/providers/payment.ts";
import { requireEnv } from "../_shared/secrets.ts";
import { moyasarWebhook } from "./handler.ts";

// Open to the internet. The shared secret in the body is the only guard.
export default {
  fetch: withSupabase(
    { auth: "none" },
    (req, ctx) =>
      handle((r) =>
        moyasarWebhook(r, {
          secret: requireEnv("MOYASAR_WEBHOOK_SECRET"),
          admin: ctx.supabaseAdmin,
          provider: paymentProvider(),
        })
      )(req),
  ),
};
