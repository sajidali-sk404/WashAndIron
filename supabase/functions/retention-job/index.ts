import { withSupabase } from "npm:@supabase/server@1";
import { handle } from "../_shared/errors.ts";
import { purgeExpiredPhotos } from "./handler.ts";

export default {
  fetch: withSupabase(
    { auth: "secret" },
    (req, ctx) => handle(() => purgeExpiredPhotos(ctx.supabaseAdmin))(req),
  ),
};
