import { withSupabase } from "npm:@supabase/server@1";
import { handle } from "../_shared/errors.ts";
import { placesProvider } from "../_shared/providers/places.ts";
import { places } from "./handler.ts";

// Signed-in users only, because the search service is shared. The customer's own
// address and account never reach it.
export default {
  fetch: withSupabase(
    { auth: "user" },
    (req) => handle((r) => places(r, placesProvider()))(req),
  ),
};
