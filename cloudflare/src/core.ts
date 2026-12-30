// Shared pieces: stable error codes, the database handle, time, and who is asking.
import { createHash, randomBytes } from "node:crypto";

export class Fail extends Error {
  constructor(public readonly code: string, public readonly detail = "") {
    super(code);
  }
}
export function fail(code: string, detail = ""): never {
  throw new Fail(code, detail);
}
export const deny = (): never => fail("not_allowed");

export type Row = Record<string, any>;
export type Role = "rider" | "laundry_staff" | "dispatcher" | "branch_manager" | "owner";

export class Sql {
  constructor(private readonly sql: SqlStorage) {}
  all<T = Row>(query: string, ...args: unknown[]): T[] {
    return this.sql.exec(query, ...(args.map(bind) as SqlStorageValue[])).toArray() as T[];
  }
  one<T = Row>(query: string, ...args: unknown[]): T | null {
    return this.all<T>(query, ...args)[0] ?? null;
  }
  /** Returns how many rows were written. */
  run(query: string, ...args: unknown[]): number {
    this.sql.exec(query, ...(args.map(bind) as SqlStorageValue[])).toArray();
    return this.one<{ n: number }>("select changes() as n")!.n;
  }
  insert(table: string, row: Row, onConflict = ""): number {
    const keys = Object.keys(row);
    return this.run(`insert into ${table} (${keys.join(",")}) values (${keys.map(() => "?").join(",")}) ${onConflict}`,
      ...keys.map((k) => row[k]));
  }
}
const bind = (v: unknown) => v === undefined ? null : typeof v === "boolean" ? Number(v) : v;

export const uuid = () => crypto.randomUUID();
export const sha256 = (text: string) => createHash("sha256").update(text).digest("hex");
export const secretToken = () => randomBytes(32).toString("base64url");

export const now = () => new Date().toISOString();
export const later = (ms: number) => new Date(Date.now() + ms).toISOString();
/** Riyadh is UTC+3 all year. */
export const riyadh = (offsetDays = 0) => new Date(Date.now() + 3 * 3_600_000 + offsetDays * 86_400_000).toISOString();
export const riyadhDate = (offsetDays = 0) => riyadh(offsetDays).slice(0, 10);

export const digits = (text: string) =>
  text.replace(/[\u0660-\u0669\u06F0-\u06F9]/g, (d) => String(d.charCodeAt(0) & 0xf));

export interface Me {
  id: string;
  role: Role | null;
  branchId: string | null;
}
/** Everything a rule needs: the database and the caller (null for a guest). */
export interface Ctx {
  db: Sql;
  me: Me | null;
}

export const user = (c: Ctx): Me => c.me ?? deny();
export const hasRole = (c: Ctx, ...roles: Role[]) => !!c.me?.role && roles.includes(c.me.role);
export const staffBranch = (c: Ctx) => c.me?.branchId ?? null;
/** True for the owner, or for one of the given roles working in that branch. */
export const worksIn = (c: Ctx, branch: string, ...roles: Role[]) =>
  c.me?.role === "owner" || (hasRole(c, ...roles) && c.me!.branchId === branch);
export function requireBranch(c: Ctx, branch: string, ...roles: Role[]) {
  if (!worksIn(c, branch, ...roles)) deny();
}
export function requireOwner(c: Ctx) {
  if (!hasRole(c, "owner")) deny();
}

export function activeJob(c: Ctx, orderId: string, kind?: "pickup" | "delivery"): boolean {
  if (!hasRole(c, "rider")) return false;
  return !!c.db.one(
    "select 1 from rider_jobs where order_id = ? and rider_id = ? and status = 'active' and (? is null or kind = ?)",
    orderId, c.me!.id, kind ?? null, kind ?? null);
}
const ownOrBranch = (c: Ctx, orderId: string, ...roles: Role[]) => {
  const o = c.db.one("select customer_id, branch_id from orders where id = ?", orderId);
  return !!o && !!c.me && (o.customer_id === c.me.id || worksIn(c, o.branch_id, ...roles));
};
/** Items, photos, issues: customer, owner, branch manager and laundry staff, assigned rider. */
export const canViewItems = (c: Ctx, orderId: string) =>
  ownOrBranch(c, orderId, "branch_manager", "laundry_staff") || activeJob(c, orderId);
/** Money and complaints: customer, owner, branch manager. */
export const canViewMoney = (c: Ctx, orderId: string) => ownOrBranch(c, orderId, "branch_manager");

export function audit(c: Ctx, action: string, table: string, id: string, before: unknown = null, after: unknown = null) {
  c.db.insert("audit_log", { actor_id: c.me?.id ?? null, action, table_name: table, row_id: id,
    old_data: before && JSON.stringify(before), new_data: after && JSON.stringify(after), created_at: now() });
}
export function enqueue(c: Ctx, topic: string, dedupe: string, payload: Row) {
  c.db.insert("outbox", { id: uuid(), topic, payload: JSON.stringify(payload), dedupe_key: dedupe,
    next_attempt_at: now(), created_at: now() }, "on conflict (dedupe_key) do nothing");
}
