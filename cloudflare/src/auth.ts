// Sign-in without passwords: a one-time code by SMS, or Google. Sessions are random
// tokens stored only as hashes, so signing out or removing a person works at once.
import { randomInt, timingSafeEqual } from "node:crypto";
import { type Ctx, fail, later, type Me, now, type Row, secretToken, sha256, Sql, uuid } from "./core.ts";
import type { Env } from "./env.ts";

const SESSION_MS = 30 * 86_400_000;
const fake = (env: Env) => env.SMS_PROVIDER === "fake";
/** An online demo with invented data: no SMS, one secret code set by the owner. */
const demo = (env: Env) => env.SMS_PROVIDER === "demo";
const hashOf = (phone: string, code: string) => sha256(`${phone}:${code}`);

export function whoIs(db: Sql, token: string | null): Me | null {
  if (!token) return null;
  const row = db.one(`select p.id, m.role, m.branch_id from sessions s join profiles p on p.id = s.user_id and p.banned = 0
    left join staff_members m on m.user_id = p.id and m.active = 1 where s.token_hash = ? and s.expires_at > ?`, sha256(token), now());
  return row && { id: row.id, role: row.role, branchId: row.branch_id };
}

function newSession(db: Sql, userId: string) {
  const token = secretToken();
  db.run("delete from sessions where expires_at <= ?", now());
  db.insert("sessions", { token_hash: sha256(token), user_id: userId, expires_at: later(SESSION_MS), created_at: now() });
  const p = db.one("select id, full_name, phone, email from profiles where id = ?", userId)!;
  return { token, user: p };
}

/** Every SMS costs money: at most 1 a minute, 5 an hour and 10 a day per number, 30 an hour per network address. */
function limit(db: Sql, key: string, rules: [number, number][], code = "too_many_codes") {
  db.run("delete from otp_sends where created_at < ?", later(-86_400_000));
  for (const [ms, most] of rules) {
    if (db.one("select count(*) as n from otp_sends where key = ? and created_at > ?", key, later(-ms))!.n >= most) fail(code);
  }
  db.insert("otp_sends", { key, created_at: now() });
}

/** The map search is a shared, outside service. */
export function limitSearch(db: Sql, userId: string) {
  limit(db, `places:${userId}`, [[60_000, 30], [3_600_000, 300]], "places_unavailable");
}

/** `me` is set when a signed-in Google account adds its phone number. */
export function createCode(c: Ctx, env: Env, phone: string, ip: string): string {
  if (!/^\+9665\d{8}$/.test(phone)) fail("bad_phone");
  // Whether the number belongs to someone else is only told to whoever receives its code.
  if (!fake(env)) {
    if (env.SMS_PROVIDER === "none") fail("sms_failed");
    // A guessable demo code would open every account, so it is refused.
    if (demo(env) && !/^(?!123456)\d{6}$/.test(env.TEST_OTP ?? "")) fail("sms_failed");
    limit(c.db, sha256(`phone:${phone}`), [[60_000, 1], [3_600_000, 5], [86_400_000, 10]]);
    limit(c.db, sha256(`ip:${ip}`), [[3_600_000, 30]]);
    // The demo code is the same for everyone, so guessing is also limited across all numbers.
    if (demo(env)) limit(c.db, "demo", [[3_600_000, 60], [86_400_000, 200]]);
  }
  const code = (fake(env) || demo(env)) && env.TEST_OTP ? env.TEST_OTP : String(randomInt(1_000_000)).padStart(6, "0");
  c.db.insert("otp_codes", { phone, code_hash: hashOf(phone, code), user_id: c.me?.id ?? null, expires_at: later(300_000) },
    "on conflict (phone) do update set code_hash = excluded.code_hash, user_id = excluded.user_id, attempts = 0, expires_at = excluded.expires_at");
  return code;
}

/** Returns {ok:false} for a wrong code, so the attempt is still counted. */
export function checkCode(c: Ctx, phone: string, code: string): Row {
  const stored = c.db.one("select * from otp_codes where phone = ?", phone);
  if (!stored || stored.expires_at <= now() || stored.attempts >= 5 || stored.user_id !== (c.me?.id ?? null)) return { ok: false };
  if (!timingSafeEqual(Buffer.from(hashOf(phone, code)), Buffer.from(stored.code_hash))) {
    c.db.run("update otp_codes set attempts = attempts + 1 where phone = ?", phone);
    return { ok: false };
  }
  c.db.run("delete from otp_codes where phone = ?", phone);
  if (c.me) {
    if (c.db.one("select 1 from profiles where phone = ? and id <> ?", phone, c.me.id)) fail("phone_taken");
    c.db.run("update profiles set phone = ? where id = ?", phone, c.me.id);
    return { ok: true };
  }
  let userId = c.db.one("select id from profiles where phone = ?", phone)?.id;
  if (!userId) {
    userId = uuid();
    c.db.insert("profiles", { id: userId, phone, created_at: now() });
  }
  return { ok: true, ...newSession(c.db, userId) };
}

export function signOut(db: Sql, token: string) {
  db.run("delete from sessions where token_hash = ?", sha256(token));
}

/** A Google account without a phone adds one before it can book. Returns a one-time code. */
export function googleSignIn(db: Sql, sub: string, email: string, name: string | null, challenge: string): string {
  let userId = db.one("select id from profiles where google_sub = ? and banned = 0", sub)?.id;
  if (!userId) {
    userId = uuid();
    db.insert("profiles", { id: userId, google_sub: sub, email, created_at: now() });
  } else {
    db.run("update profiles set email = ? where id = ?", email, userId);
  }
  const code = secretToken();
  // Only the app or page that started the sign-in knows the matching verifier.
  db.insert("auth_codes", { code_hash: sha256(`${code}:${challenge}`), user_id: userId, expires_at: later(60_000) });
  return `${code}.${Buffer.from(name ?? "").toString("base64url")}`;
}

export function exchange(db: Sql, code: string, verifier: string) {
  const [secret, name = ""] = String(code).split(".");
  const hash = sha256(`${secret}:${sha256(String(verifier))}`);
  const row = db.one("select user_id from auth_codes where code_hash = ? and expires_at > ?", hash, now()) ?? fail("google_failed");
  db.run("delete from auth_codes where code_hash = ?", hash);
  return { ...newSession(db, row.user_id), suggested_name: Buffer.from(name, "base64url").toString() || null };
}
