// Prices, items, services and places. Only the owner changes them.
import { audit, type Ctx, fail, hasRole, now, requireOwner, type Row, uuid } from "../core.ts";
import { id, parse, text, z } from "../valid.ts";
import { currentPriceList } from "./orders.ts";

const flags = (row: Row) => ("active" in row ? { ...row, active: !!row.active } : row);

/** What guests may read: active services, items and areas, and the prices in force. */
export function catalogue(c: Ctx) {
  const list = currentPriceList(c);
  return {
    price_list: list && { id: list.id, delivery_fee_halalas: list.delivery_fee_halalas },
    services: c.db.all("select * from services where active = 1 order by sort_order").map(flags),
    // Signed-in people also need the name of a retired item on an old order.
    item_types: c.db.all(`select * from item_types ${c.me ? "" : "where active = 1"} order by sort_order, created_at`).map(flags),
    zones: c.db.all("select * from zones where active = 1 order by name_en").map(flags),
    entries: list ? c.db.all("select service_id, item_type_id, price_halalas from price_list_entries where price_list_id = ?", list.id) : [],
  };
}

/** Staff screens: everything, including hidden rows and recent published lists. */
export function price_settings(c: Ctx) {
  if (!c.me?.role) fail("not_allowed");
  const lists = c.db.all("select id, delivery_fee_halalas, effective_from, published_at, published_by from price_lists where published_at is not null order by effective_from desc, published_at desc limit 20")
    .filter((l) => hasRole(c, "owner") || l.effective_from <= now())
    .map((l) => ({ ...l, price_list_entries: c.db.all("select service_id, item_type_id, price_halalas from price_list_entries where price_list_id = ?", l.id) }));
  return {
    services: c.db.all("select * from services order by sort_order").map(flags),
    items: c.db.all("select * from item_types order by sort_order, created_at").map(flags),
    lists,
    names: c.db.all("select id, full_name from profiles where id in (select published_by from price_lists)"),
  };
}

export function places(c: Ctx) {
  requireOwner(c);
  return {
    branches: c.db.all("select * from branches order by created_at").map(flags),
    zones: c.db.all("select * from zones order by created_at").map(flags),
    slots: c.db.all("select * from time_slots order by weekday, starts_at").map(flags),
  };
}

export function save_price_list(c: Ctx, args: Row) {
  requireOwner(c);
  const a = parse(z.object({
    p_id: id, p_name: text(100).min(1), p_delivery_fee_halalas: z.int().min(0).max(100_000), p_effective_from: z.iso.datetime({ offset: true }).nullish(),
    p_entries: z.array(z.object({ service_id: id, item_type_id: id, price_halalas: z.int().min(1).max(10_000_000) })).max(2000),
  }), args, "bad_price");
  if (c.db.one("select 1 from price_lists where id = ? and published_at is not null", a.p_id)) fail("price_list_published");
  const start = new Date(a.p_effective_from ?? now()).toISOString();
  c.db.insert("price_lists", { id: a.p_id, name: a.p_name, delivery_fee_halalas: a.p_delivery_fee_halalas, effective_from: start, created_at: now() },
    "on conflict (id) do update set name = excluded.name, delivery_fee_halalas = excluded.delivery_fee_halalas, effective_from = excluded.effective_from");
  c.db.run("delete from price_list_entries where price_list_id = ?", a.p_id);
  for (const e of a.p_entries) c.db.insert("price_list_entries", { price_list_id: a.p_id, ...e });
  return a.p_id;
}

export function publish_price_list(c: Ctx, args: Row) {
  requireOwner(c);
  const list = c.db.one("select * from price_lists where id = ?", parse(id, args.p_id)) ?? fail("not_found");
  if (list.published_at) return null;
  if (c.db.one(`select 1 from services s where s.active = 1 and not exists
    (select 1 from price_list_entries e where e.price_list_id = ? and e.service_id = s.id)`, list.id)) fail("service_without_price");
  // A list can start now or later, never in the past.
  const published = now();
  c.db.run("update price_lists set published_at = ?, published_by = ?, effective_from = ? where id = ?",
    published, c.me!.id, list.effective_from > published ? list.effective_from : published, list.id);
  audit(c, "PUBLISH", "price_lists", list.id);
  return null;
}

const name = text(80).min(1);
const names = { name_ar: name, name_en: name };
const tables = {
  item_types: z.object({ id, ...names, sort_order: z.int().min(0).max(9999), active: z.boolean(),
    image_path: z.string().regex(/^[0-9a-f-]{36}\/[0-9a-f-]{36}\.webp$/).nullable() }).partial().required({ id: true }),
  services: z.object({ id, ...names, turnaround_hours: z.int().min(1).max(720), active: z.boolean() }).partial().required({ id: true }),
  branches: z.object({ id, ...names, active: z.boolean() }).partial().required({ id: true }),
  zones: z.object({ id, ...names, branch_id: id, active: z.boolean(), latitude: z.number().min(-90).max(90),
    longitude: z.number().min(-180).max(180), radius_m: z.int().min(100).max(100_000) }).partial().required({ id: true }),
  time_slots: z.object({ id, branch_id: id, weekday: z.int().min(0).max(6), starts_at: z.iso.time(), ends_at: z.iso.time(),
    capacity: z.int().min(1).max(1000), active: z.boolean() }).partial().required({ id: true }),
};

/** Adds or changes one row the owner manages. Rows are switched off, never deleted. */
export function save_setting(c: Ctx, args: Row) {
  requireOwner(c);
  const table = parse(z.enum(Object.keys(tables) as [keyof typeof tables, ...(keyof typeof tables)[]]), args.table);
  const row: Row = parse(tables[table] as z.ZodType<Row>, args.values);
  // "17:00" and "17:00:00" must compare the same way.
  for (const k of ["starts_at", "ends_at"]) if (row[k]?.length === 5) row[k] = `${row[k]}:00`;
  const { id: rowId, ...values } = row;
  const before = c.db.one(`select * from ${table} where id = ?`, rowId);
  try {
    if (args.mode === "add") c.db.insert(table, { ...(table === "services" ? { code: uuid() } : {}), ...row, created_at: now() });
    else if (before && Object.keys(values).length) {
      // The column names come from the schema above, never from the caller.
      c.db.run(`update ${table} set ${Object.keys(values).map((k) => `${k} = ?`).join(", ")} where id = ?`, ...Object.values(values), rowId);
    }
  } catch {
    fail("invalid_input");
  }
  audit(c, args.mode === "add" ? "INSERT" : "UPDATE", table, rowId as string, before, row);
  return null;
}
