// What each role may read. These replace the Row Level Security policies.
import { activeJob, canViewItems, canViewMoney, type Ctx, deny, digits, fail, hasRole, type Row, staffBranch, user, worksIn } from "./core.ts";
import { id, parse } from "./valid.ts";

const json = (value: string | null) => (value == null ? null : JSON.parse(value));
const names = (c: Ctx, table: string, rowId: string) => c.db.one(`select name_ar, name_en from ${table} where id = ?`, rowId);

const orderRow = (c: Ctx, o: Row) => ({
  ...o, address: json(o.address), estimate: json(o.estimate), business: json(o.business),
  // The customer's chosen time, as a period of no length. Older orders have the whole slot.
  time_slots: c.db.one("select time as starts_at, time as ends_at from order_pickup_times where order_id = ?", o.id)
    ?? c.db.one("select starts_at, ends_at from time_slots where id = ?", o.pickup_slot_id),
  services: names(c, "services", o.service_id),
  branches: names(c, "branches", o.branch_id),
});

/** One order with everything this caller may see. */
export function order_detail(c: Ctx, args: Row) {
  const me = user(c);
  const o = c.db.one("select * from orders where id = ?", parse(id, args.p_order_id)) ?? fail("not_found");
  const visible = o.customer_id === me.id || hasRole(c, "owner") || activeJob(c, o.id)
    || (hasRole(c, "branch_manager", "dispatcher") && o.branch_id === staffBranch(c));
  // Laundry staff are left out on purpose: this has the address. They use staff_order_detail.
  if (!visible) fail("not_found");
  const items = canViewItems(c, o.id), money = canViewMoney(c, o.id);
  const all = (table: string, order = "created_at") => c.db.all(`select * from ${table} where order_id = ? order by ${order}`, o.id);
  const issues: Row[] = items ? all("item_issues").map((s): Row => ({ ...s, photo_paths: json(s.photo_paths) })) : [];
  return {
    ...orderRow(c, o),
    order_items: items ? all("order_items", "created_at, id").map((i) => ({
      ...i, conditions: json(i.conditions), count_only: !!i.count_only,
      item_types: c.db.one("select name_ar, name_en, image_path from item_types where id = ?", i.item_type_id),
      item_photos: c.db.all("select id, view_no, version, storage_path from item_photos where item_id = ?", i.id),
      item_issues: issues.filter((s) => s.item_id === i.id),
    })) : [],
    bags: items ? all("bags") : [],
    item_issues: issues,
    confirmations: items ? c.db.all("select revision, created_at from confirmations where order_id = ?", o.id) : [],
    order_events: c.db.all("select seq, to_status, note, created_at, actor_id from order_events where order_id = ? order by seq", o.id),
    payments: money ? c.db.all("select id, method, status, amount_halalas, paid_at from payments where order_id = ?", o.id) : [],
    refunds: money ? all("refunds").map((r) => ({ ...r, payments: c.db.one("select method from payments where id = ?", r.payment_id) })) : [],
    complaints: money ? all("complaints") : [],
    invoices: money ? c.db.all("select id, kind, status, amount_halalas from invoices where order_id = ?", o.id) : [],
    rider_jobs: c.db.all("select kind, status, rider_id from rider_jobs where order_id = ?", o.id)
      .filter((j) => j.rider_id === me.id || hasRole(c, "owner") || (hasRole(c, "branch_manager", "dispatcher") && o.branch_id === staffBranch(c))),
  };
}

export function my_orders(c: Ctx) {
  return c.db.all("select * from orders where customer_id = ? order by created_at desc limit 100", user(c).id)
    .map((o) => ({ ...orderRow(c, o), item_issues: c.db.all("select decision from item_issues where order_id = ?", o.id) }));
}

/** Orders the dispatch side works with: the owner everywhere, managers and dispatchers in their branch. */
function deskScope(c: Ctx): string | null {
  if (hasRole(c, "owner")) return null;
  if (!hasRole(c, "branch_manager", "dispatcher")) deny();
  return staffBranch(c);
}
const listed = (c: Ctx, o: Row) => ({
  ...orderRow(c, o),
  profiles: c.db.one("select full_name, phone from profiles where id = ?", o.customer_id),
  rider_jobs: c.db.all("select kind, status, rider_id from rider_jobs where order_id = ?", o.id),
  item_issues: c.db.all("select decision from item_issues where order_id = ?", o.id),
});

export function list_orders(c: Ctx, args: Row) {
  const branch = deskScope(c);
  const page = Math.max(0, Number(args.page) || 0), size = 25;
  const where = ["(?1 is null or branch_id = ?1)"], values: unknown[] = [branch];
  if (args.status) { values.push(String(args.status)); where.push(`status = ?${values.length}`); }
  else if (args.open) where.push("status not in ('delivered','cancelled')");
  const number = digits(String(args.search ?? "")).replace(/[^\w-]/g, "");
  if (number) { values.push(`%${number}%`); where.push(`order_number like ?${values.length}`); }
  const rows = c.db.all(`select * from orders where ${where.join(" and ")} order by created_at desc limit ${size + 1} offset ${page * size}`, ...values);
  return { orders: rows.slice(0, size).map((o) => listed(c, o)), more: rows.length > size };
}

export function dispatch_board(c: Ctx) {
  const branch = deskScope(c);
  return {
    orders: c.db.all("select * from orders where (?1 is null or branch_id = ?1) and status not in ('delivered','cancelled') order by pickup_date, created_at limit 300", branch)
      .map((o) => listed(c, o)),
    riders: c.db.all(`select s.user_id, s.branch_id, p.full_name, (select count(*) from rider_jobs j where j.rider_id = s.user_id and j.status = 'active') as jobs
      from staff_members s join profiles p on p.id = s.user_id where s.role = 'rider' and s.active = 1 and (?1 is null or s.branch_id = ?1)`, branch),
  };
}

export function customers(c: Ctx, args: Row) {
  const branch = deskScope(c);
  const search = digits(String(args.search ?? "")).replace(/[^\p{L}\p{N} ]/gu, "").trim();
  const num = search.replace(/\D/g, "").replace(/^0/, "");
  const byPhone = num.length >= 3;
  return c.db.all(`select p.id, p.full_name, p.phone, p.created_at, count(o.id) as orders from profiles p
    join orders o on o.customer_id = p.id and (?1 is null or o.branch_id = ?1)
    where ?2 = '' or ${byPhone ? "p.phone like ?3" : "p.full_name like ?3"}
    group by p.id order by p.created_at desc limit 50`, branch, search, `%${byPhone ? num : search}%`);
}

/** Names for ids the caller may see. */
export function names_of(c: Ctx, args: Row) {
  const me = user(c);
  const ids: string[] = Array.isArray(args.ids) ? args.ids.slice(0, 100).map(String) : [];
  return ids.flatMap((i) => {
    const allowed = i === me.id || hasRole(c, "owner")
      || (hasRole(c, "branch_manager", "dispatcher") && !!(c.db.one("select 1 from orders where customer_id = ? and branch_id = ?", i, staffBranch(c))
        || c.db.one("select 1 from staff_members where user_id = ? and branch_id = ?", i, staffBranch(c))));
    const p = allowed && c.db.one("select id, full_name, phone from profiles where id = ?", i);
    return p ? [p] : [];
  });
}

export function staff_list(c: Ctx) {
  if (!hasRole(c, "owner")) deny();
  return {
    staff: c.db.all("select user_id, role, active, branch_id from staff_members order by created_at").map((s) => ({
      ...s, active: !!s.active, profiles: c.db.one("select full_name, phone from profiles where id = ?", s.user_id),
      branches: s.branch_id && names(c, "branches", s.branch_id),
    })),
    branches: c.db.all("select id, name_ar, name_en from branches where active = 1"),
  };
}

// Laundry staff read orders only through these two: no name, phone or address.
export function staff_order_queue(c: Ctx) {
  const me = user(c);
  if (!me.role) return [];
  return c.db.all("select * from orders where status not in ('delivered','cancelled') order by pickup_date, created_at")
    .filter((o) => worksIn(c, o.branch_id, "branch_manager", "laundry_staff"))
    .map((o) => ({
      order_id: o.id, order_number: o.order_number, status: o.status, capture_route: o.capture_route, service_id: o.service_id,
      pickup_date: o.pickup_date,
      items_count: c.db.one("select count(*) as n from order_items where order_id = ? and removed_at is null and returned_at is null", o.id)!.n,
      open_issues: c.db.one("select count(*) as n from item_issues where order_id = ? and decision is null", o.id)!.n,
      items_revision: o.items_revision, updated_at: o.updated_at,
    }));
}

export function staff_order_detail(c: Ctx, args: Row) {
  user(c);
  const o = c.db.one("select * from orders where id = ?", parse(id, args.p_order_id));
  if (!o || !worksIn(c, o.branch_id, "branch_manager", "laundry_staff")) deny();
  const rows = (q: string) => c.db.all(q, o!.id);
  return {
    order_id: o!.id, order_number: o!.order_number, status: o!.status, capture_route: o!.capture_route, service_id: o!.service_id,
    items_revision: o!.items_revision,
    // Why the customer sent the list back, while it is being corrected.
    correction: o!.status === "itemizing"
      ? c.db.one("select note from order_events where order_id = ? order by seq desc limit 1", o!.id)?.note ?? null : null,
    bags: rows("select * from bags where order_id = ? order by seal_code"),
    items: rows("select id, order_id, item_type_id, bag_id, conditions, condition_note, count_only, removed_at, returned_at, created_at from order_items where order_id = ? and removed_at is null order by created_at, id")
      .map((i) => ({ ...i, conditions: json(i.conditions), count_only: !!i.count_only })),
    photos: rows("select id, order_id, item_id, view_no, version, storage_path, created_at from item_photos where order_id = ? order by item_id, view_no, version"),
    issues: rows("select id, order_id, item_id, kind, note, photo_paths, decision, decided_at, created_at from item_issues where order_id = ? order by created_at")
      .map((s) => ({ ...s, photo_paths: json(s.photo_paths) })),
  };
}

export function report_summary(c: Ctx, args: Row) {
  if (!hasRole(c, "owner", "branch_manager")) deny();
  return c.db.all(`select branch_id, count(*) as orders_booked,
      sum(status = 'delivered') as orders_delivered, sum(status = 'cancelled') as orders_cancelled,
      coalesce(sum(case when status = 'delivered' then total_halalas end), 0) as delivered_total_halalas
    from orders where date(created_at, '+3 hours') between ? and ? and (? is null or branch_id = ?) group by branch_id`,
    String(args.p_from), String(args.p_to), hasRole(c, "owner") ? null : staffBranch(c), hasRole(c, "owner") ? null : staffBranch(c))
    .map((row) => ({ ...row, branch: names(c, "branches", row.branch_id) }));
}

export function rider_jobs(c: Ctx) {
  const me = user(c);
  if (me.role !== "rider") return [];
  return c.db.all("select j.id, j.kind, j.order_id from rider_jobs j where j.rider_id = ? and j.status = 'active' order by j.created_at", me.id)
    .map((j) => {
      const o = c.db.one("select * from orders where id = ?", j.order_id)!;
      return { id: j.id, kind: j.kind, orders: { ...orderRow(c, o), profiles: c.db.one("select full_name, phone from profiles where id = ?", o.customer_id) } };
    });
}
