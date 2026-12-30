import type { Laundry } from "./db.ts";

export interface Env {
  DB: DurableObjectNamespace<Laundry>;
  /** Left out on an account without R2: files are then kept in the database. */
  FILES?: R2Bucket;
  SMS_PROVIDER: string;
  PAYMENT_PROVIDER: string;
  PLACES_PROVIDER: string;
  PHOTON_URL?: string;
  WEB_ORIGINS: string;
  APP_REDIRECTS: string;
  TOKEN_SECRET: string;
  TEST_OTP?: string;
  OWNER_PHONE?: string;
  GOOGLE_CLIENT_ID?: string;
  GOOGLE_SECRET?: string;
  MOYASAR_SECRET_KEY?: string;
  MOYASAR_WEBHOOK_SECRET?: string;
}
