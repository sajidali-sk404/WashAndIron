import { Webhook } from "npm:standardwebhooks@1.0.0";
import type { Db } from "../_shared/db.ts";
import type { SmsProvider } from "../_shared/providers/messaging.ts";

interface Payload {
  user: { phone: string; new_phone?: string };
  sms: { otp: string };
}

const refuse = (status: number, message: string) =>
  Response.json({ error: { http_code: status, message } }, { status });

export async function sendSms(
  req: Request,
  deps: { secret: string; admin: Db; sms: SmsProvider },
): Promise<Response> {
  const raw = await req.text();
  let payload: Payload;
  try {
    const webhook = new Webhook(deps.secret.replace("v1,whsec_", ""));
    payload = webhook.verify(raw, Object.fromEntries(req.headers)) as Payload;
  } catch {
    return refuse(401, "invalid_signature");
  }

  const digits = (payload.user.new_phone || payload.user.phone).replace(
    /^\+/,
    "",
  );
  if (!/^9665\d{8}$/.test(digits)) return refuse(400, "unsupported_phone");
  const phone = `+${digits}`;

  const { data: allowed, error } = await deps.admin.rpc("register_sms_send", {
    p_phone: phone,
  });
  if (error) return refuse(500, "internal_error");
  if (!allowed) return refuse(429, "sms_rate_limited");

  try {
    const otp = payload.sms.otp;
    await deps.sms.send(
      phone,
      `رمز غسيل وكوي: ${otp}\nWash and Iron code: ${otp}`,
    );
  } catch {
    return refuse(500, "sms_failed");
  }
  return Response.json({});
}
