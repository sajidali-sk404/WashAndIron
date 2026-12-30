// In-app notifications. They are written in the same transaction as the change they
// report, and hold only a kind and an order: the app words them in the reader's language.
import { type Ctx, later, now, type Row, user, uuid } from "./core.ts";
import { id, parse } from "./valid.ts";

export type Audience =
  | "customer"
  | "desk" // owner, and the branch's manager and dispatcher
  | "managers" // owner and the branch's manager
  | "floor" // the branch's laundry staff
  | "pickup_rider"
  | "delivery_rider"
  | { user: string };

const BRANCH_ROLES = { desk: ["branch_manager", "dispatcher"], managers: ["branch_manager"], floor: ["laundry_staff"] };

/** Tells each person once, and never the one who made the change. */
export function notify(c: Ctx, orderId: string, kind: string, ...audiences: Audience[]) {
  const order = c.db.one("select customer_id, branch_id from orders where id = ?", orderId);
  if (!order) return;
  const people = new Set<string>();
  const add = (rows: Row[]) => rows.forEach((r) => people.add(r.user_id));
  for (const to of audiences) {
    if (typeof to === "object") people.add(to.user);
    else if (to === "customer") people.add(order.customer_id);
    else if (to === "pickup_rider" || to === "delivery_rider") {
      add(c.db.all("select rider_id as user_id from rider_jobs where order_id = ? and kind = ? and status = 'active'",
        orderId, to === "pickup_rider" ? "pickup" : "delivery"));
    } else {
      const roles = BRANCH_ROLES[to].map((r) => `'${r}'`).join(",");
      add(c.db.all(`select user_id from staff_members where active = 1
        and ((role in (${roles}) and branch_id = ?) ${to === "floor" ? "" : "or role = 'owner'"})`, order.branch_id));
    }
  }
  if (c.me) people.delete(c.me.id);
  for (const person of people) {
    c.db.insert("notifications", { id: uuid(), user_id: person, order_id: orderId, kind, created_at: now() });
  }
}

/** Only about orders the caller may still see, so a removed role loses these too. */
const VISIBLE = `from notifications n join orders o on o.id = n.order_id
  where n.user_id = ?1 and (o.customer_id = ?1 or ?2 = 'owner'
    or (?2 in ('branch_manager','dispatcher','laundry_staff') and o.branch_id = ?3)
    or (?2 = 'rider' and exists (select 1 from rider_jobs j where j.order_id = o.id and j.rider_id = ?1)))`;

/** The newest notifications, and how many of all of them are unread. */
export function my_notifications(c: Ctx) {
  const me = user(c);
  const who = [me.id, me.role, me.branchId];
  return {
    items: c.db.all(`select n.id, n.kind, n.order_id, o.order_number, n.created_at, n.read_at ${VISIBLE}
      order by n.created_at desc, n.rowid desc limit 50`, ...who),
    unread: c.db.one(`select count(*) as n ${VISIBLE} and n.read_at is null`, ...who)!.n,
  };
}

/** One of the caller's notifications, or all of them when none is named. */
export function mark_notifications_read(c: Ctx, args: Row) {
  const me = user(c);
  const one = args.p_id == null ? null : parse(id, args.p_id);
  c.db.run("update notifications set read_at = ?1 where user_id = ?2 and read_at is null and (?3 is null or id = ?3)",
    now(), me.id, one);
  return null;
}

/** Old ones are of no use to anyone. */
export function purgeNotifications(c: Ctx) {
  c.db.run("delete from notifications where created_at < ?", later(-90 * 86_400_000));
}
