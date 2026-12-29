import { handle } from "../_shared/errors.ts";
import { smsProvider } from "../_shared/providers/messaging.ts";
import { requireEnv } from "../_shared/secrets.ts";
import { sendSms } from "./handler.ts";
import { serverClient } from "./server_client.ts";

// Auth calls this hook. The signature check inside is the only guard.
//
// No Supabase SDK here on purpose: Auth allows a hook 5 seconds, including the
// cold start, and the SDK made the start noticeably slower.
export default {
  fetch: handle((req) =>
    sendSms(req, {
      secret: requireEnv("SEND_SMS_HOOK_SECRET"),
      admin: serverClient(),
      sms: smsProvider(),
    })
  ),
};
