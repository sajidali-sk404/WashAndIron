import { withSupabase } from "npm:@supabase/server@1";
import { AppError, handle } from "../_shared/errors.ts";
import { staffAdmin } from "./handler.ts";

export default {
  fetch: withSupabase({ auth: "user" }, (req, ctx) =>
    handle((r) => {
      const callerId = ctx.userClaims?.id;
      if (!callerId) throw new AppError("not_allowed", 403);
      return staffAdmin(r, {
        callerId,
        user: ctx.supabase,
        admin: ctx.supabaseAdmin,
      });
    })(req)),
};
