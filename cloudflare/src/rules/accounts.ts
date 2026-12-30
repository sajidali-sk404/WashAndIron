// Profiles, addresses, served areas, businesses, staff, account deletion and tracking.
import { audit, type Ctx, deny, digits, fail, later, now, requireOwner, riyadhDate, riyadh, type Row, sha256, user, uuid } from "../core.ts";
import { id, optional, parse, phone, text, z } from "../valid.ts";

export function my_profile(c: Ctx) {
  const me = user(c);
  const p = c.db.one("select id, full_name, phone, email, locale from profiles where id = ?", me.id)!;
  return { ...p, staff: me.role ? { role: me.role, branch_id: me.branchId } : null };
}

export function update_profile(c: Ctx, args: Row) {
  const me = user(c);
  if (args.full_name !== undefined) {
    c.db.run("update profiles set full_name = ? where id = ?", parse(text(120).min(1), args.full_name, "bad_name"), me.id);
  }
  if (args.locale !== undefined) c.db.run("update profiles set locale = ? where id = ?", parse(z.enum(["ar", "en"]), args.locale), me.id);
  return null;
}

/** The nearest active area whose circle holds the point. */
export function zoneAt(c: Ctx, latitude: number, longitude: number): string | null {
  const rad = Math.PI / 180;
  let best: { id: string; metres: number } | null = null;
  for (const z of c.db.all(`select z.id, z.latitude, z.longitude, z.radius_m from zones z join branches b on b.id = z.branch_id and b.active = 1
    where z.active = 1 and z.radius_m is not null`)) {
    const a = Math.sin((z.latitude - latitude) * rad / 2) ** 2
      + Math.cos(latitude * rad) * Math.cos(z.latitude * rad) * Math.sin((z.longitude - longitude) * rad / 2) ** 2;
    const metres = 2 * 6_371_000 * Math.asin(Math.min(1, Math.sqrt(a)));
    if (metres <= z.radius_m && (!best || metres < best.metres)) best = { id: z.id, metres };
  }
  return best?.id ?? null;
}
export function zone_at(c: Ctx, args: Row) {
  user(c);
  return zoneAt(c, parse(z.number(), args.p_latitude), parse(z.number(), args.p_longitude));
}

export function my_addresses(c: Ctx) {
  return c.db.all(`select a.*, z.name_ar, z.name_en from addresses a join zones z on z.id = a.zone_id
    where a.customer_id = ? and a.deleted_at is null order by a.created_at`, user(c).id)
    .map(({ name_ar, name_en, ...a }) => ({ ...a, zones: { name_ar, name_en } }));
}

/** The pin decides the area, so a customer cannot pin one place and pick another. */
export function add_address(c: Ctx, args: Row) {
  const me = user(c);
  const a = parse(z.object({
    id, zone_id: id.nullish(), label: optional(60), district: text(120).min(1), street: text(200).min(1),
    building: optional(60), notes: optional(500),
    latitude: z.number().min(-90).max(90).nullish(), longitude: z.number().min(-180).max(180).nullish(),
  }), args);
  if ((a.latitude == null) !== (a.longitude == null)) fail("invalid_input");
  let zoneId = a.zone_id ?? null;
  if (a.latitude != null) {
    const found = zoneAt(c, a.latitude, a.longitude!);
    if (found) zoneId = found;
    else if (!zoneId || c.db.one("select 1 from zones where id = ? and radius_m is not null", zoneId)) fail("outside_area");
  }
  if (!zoneId || !c.db.one("select 1 from zones where id = ?", zoneId)) fail("invalid_input");
  const existing = c.db.one("select customer_id from addresses where id = ?", a.id);
  if (existing) return existing.customer_id === me.id ? { id: a.id } : deny();
  c.db.insert("addresses", { ...a, zone_id: zoneId, customer_id: me.id, created_at: now() });
  return { id: a.id };
}

export function remove_address(c: Ctx, args: Row) {
  c.db.run("update addresses set deleted_at = ? where id = ? and customer_id = ?", now(), parse(id, args.p_id), user(c).id);
  return null;
}

export function my_business(c: Ctx) {
  return c.db.one("select id, name, cr_number, vat_number from organizations where owner_id = ?", user(c).id);
}
export function save_business(c: Ctx, args: Row) {
  const me = user(c);
  const clean = (v: unknown) => digits(String(v ?? "")).replace(/\s/g, "");
  const name = parse(text(160).min(2), args.name, "bad_business_name");
  const cr = parse(z.string().regex(/^\d{10}$/), clean(args.cr_number), "bad_cr");
  const vat = parse(z.string().regex(/^(3\d{13}3)?$/), clean(args.vat_number), "bad_vat") || null;
  c.db.insert("organizations", { id: uuid(), owner_id: me.id, name, cr_number: cr, vat_number: vat, created_at: now() },
    "on conflict (owner_id) do update set name = excluded.name, cr_number = excluded.cr_number, vat_number = excluded.vat_number");
  return c.db.one("select id from organizations where owner_id = ?", me.id);
}

export function available_slots(c: Ctx, args: Row) {
  user(c);
  const zone = c.db.one("select branch_id from zones where id = ? and active = 1", parse(id, args.p_zone_id));
  if (!zone) return [];
  const days = Math.min(Math.max(Number(args.p_days ?? 7) || 7, 1), 30);
  const nowRiyadh = riyadh().slice(0, 19);
  const slots = c.db.all("select * from time_slots where branch_id = ? and active = 1 order by starts_at", zone.branch_id);
  const free: Row[] = [];
  for (let n = 0; n < days; n++) {
    const date = riyadhDate(n);
    const weekday = new Date(`${date}T00:00:00Z`).getUTCDay();
    for (const s of slots) {
      // Still open: today's period stays until it ends.
      const ends = s.ends_at <= s.starts_at ? "23:59:59" : s.ends_at;
      if (s.weekday !== weekday || `${date}T${ends}` <= nowRiyadh) continue;
      const booked = c.db.one("select count(*) as n from orders where pickup_slot_id = ? and pickup_date = ? and status <> 'cancelled'", s.id, date)!.n;
      if (booked < s.capacity) free.push({ pickup_date: date, slot_id: s.id, starts_at: s.starts_at, ends_at: s.ends_at, remaining: s.capacity - booked });
    }
  }
  return free;
}

/** Removes the person, keeps the business record: orders, invoices and photos stay without a name, number or address. */
export function delete_account(c: Ctx) {
  const me = user(c);
  if (me.role) deny(); // Staff accounts are closed by the owner.
  if (c.db.one("select 1 from orders where customer_id = ? and status not in ('delivered','cancelled')", me.id)
    || c.db.one("select 1 from refunds r join orders o on o.id = r.order_id where o.customer_id = ? and r.status = 'pending'", me.id)) {
    fail("open_orders");
  }
  c.db.run("delete from organizations where owner_id = ?", me.id);
  c.db.run("delete from addresses where customer_id = ?", me.id);
  c.db.run("delete from notifications where user_id = ?", me.id);
  c.db.run("update orders set address = '{}', notes = null where customer_id = ?", me.id);
  // The number can register again as a new customer.
  c.db.run("update profiles set full_name = null, phone = null, email = null, google_sub = null, banned = 1 where id = ?", me.id);
  c.db.run("delete from sessions where user_id = ?", me.id);
  audit(c, "ACCOUNT_DELETED", "profiles", me.id);
  return null;
}

/** Open to guests. Needs the order number and its phone, returns progress only, and limits wrong guesses. */
export function track_order(c: Ctx, args: Row) {
  const number = `WI-${digits(String(args.p_order_number ?? "")).replace(/\D/g, "")}`;
  const mobile = digits(String(args.p_phone ?? ""));
  if (!/^WI-\d{1,12}$/.test(number) || !/^\+9665\d{8}$/.test(mobile)) return { result: "not_found" };
  const keys = [sha256(`phone:${mobile}`), sha256(`order:${number}`)];
  c.db.run("delete from track_misses where created_at < ?", later(-3_600_000));
  if (keys.some((k) => c.db.one("select count(*) as n from track_misses where key_hash = ?", k)!.n >= 10)) return { result: "too_many_tries" };
  const order = c.db.one("select o.* from orders o join profiles p on p.id = o.customer_id where o.order_number = ? and p.phone = ?", number, mobile);
  if (!order) {
    for (const key_hash of keys) c.db.insert("track_misses", { key_hash, created_at: now() });
    return { result: "not_found" };
  }
  return {
    result: "found", order_number: order.order_number, status: order.status, capture_route: order.capture_route,
    pickup_date: order.pickup_date,
    service: c.db.one("select name_ar, name_en from services where id = ?", order.service_id),
    updated_at: c.db.one("select max(created_at) as t from order_events where order_id = ?", order.id)!.t,
  };
}

// Staff -------------------------------------------------------------------

const StaffRole = z.enum(["rider", "laundry_staff", "dispatcher", "branch_manager", "owner"]);

export function create_staff(c: Ctx, args: Row) {
  requireOwner(c);
  const a = parse(z.object({ phone, full_name: text(120).min(1), role: StaffRole, branch_id: id.nullable() }), args);
  const branch = a.role === "owner" ? null : a.branch_id;
  if ((a.role === "owner") !== (branch === null) || (branch && !c.db.one("select 1 from branches where id = ?", branch))) fail("invalid_input");
  let userId = c.db.one("select id from profiles where phone = ?", a.phone)?.id;
  if (!userId) {
    userId = uuid();
    c.db.insert("profiles", { id: userId, phone: a.phone, created_at: now() });
  }
  if (c.db.one("select 1 from staff_members where user_id = ?", userId)) fail("already_staff");
  const staff = { id: uuid(), user_id: userId, role: a.role, branch_id: branch, active: 1, created_at: now() };
  c.db.insert("staff_members", staff);
  audit(c, "INSERT", "staff_members", staff.id, null, staff);
  c.db.run("update profiles set full_name = ? where id = ?", a.full_name, userId);
  return { user_id: userId };
}

export function update_staff(c: Ctx, args: Row) {
  requireOwner(c);
  const a = parse(z.object({ user_id: id, role: StaffRole.optional(), branch_id: id.nullable().optional(), active: z.boolean().optional() }), args);
  const before = c.db.one("select * from staff_members where user_id = ?", a.user_id) ?? fail("not_found");
  const after = { ...before, role: a.role ?? before.role, branch_id: a.branch_id !== undefined ? a.branch_id : before.branch_id,
    active: a.active === undefined ? before.active : Number(a.active) };
  if ((after.role === "owner") !== (after.branch_id === null)) fail("invalid_input");
  if (before.role === "owner" && before.active && (after.role !== "owner" || !after.active)
    && !c.db.one("select 1 from staff_members where role = 'owner' and active = 1 and id <> ?", before.id)) fail("last_owner");
  c.db.run("update staff_members set role = ?, branch_id = ?, active = ? where id = ?", after.role, after.branch_id, after.active, before.id);
  audit(c, "UPDATE", "staff_members", before.id, before, after);
  return { user_id: a.user_id };
}

