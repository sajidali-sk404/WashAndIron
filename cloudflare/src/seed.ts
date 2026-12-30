// Invented data for development. Never load into production. Same people, ids and
// prices as supabase/seed.sql.
import { type Ctx, now, sha256, uuid } from "./core.ts";

const ref = (code: string) => `00000000-0000-4000-8000-0000000000${code}`;
const person = (n: number) => `00000000-0000-4000-8000-${String(n).padStart(12, "0")}`;

export function seed(c: Ctx) {
  if (c.db.one("select 1 from branches")) return false;
  const at = { created_at: now() };
  const add = (table: string, row: object) => c.db.insert(table, { ...row, ...at });
  add("branches", { id: ref("b1"), name_ar: "فرع العليا", name_en: "Olaya Branch" });
  add("branches", { id: ref("b2"), name_ar: "فرع النرجس", name_en: "Narjis Branch" });
  add("zones", { id: ref("c1"), branch_id: ref("b1"), name_ar: "العليا", name_en: "Olaya", latitude: 24.69, longitude: 46.685, radius_m: 6000 });
  add("zones", { id: ref("c2"), branch_id: ref("b2"), name_ar: "النرجس", name_en: "An Narjis", latitude: 24.835, longitude: 46.68, radius_m: 6000 });
  for (const branch of [ref("b1"), ref("b2")]) {
    for (let weekday = 0; weekday < 7; weekday++) {
      for (const [starts_at, ends_at] of [["10:00:00", "13:00:00"], ["17:00:00", "21:00:00"]]) {
        const h = sha256(`${branch}${weekday}${starts_at}`);
        add("time_slots", { id: `${h.slice(0, 8)}-${h.slice(8, 12)}-4${h.slice(13, 16)}-8${h.slice(17, 20)}-${h.slice(20, 32)}`,
          branch_id: branch, weekday, starts_at, ends_at, capacity: 20 });
      }
    }
  }
  const people: [number, string, string | null, string | null][] = [
    [1, "Test Owner", "owner", null], [2, "Test Manager One", "branch_manager", ref("b1")],
    [3, "Test Dispatcher One", "dispatcher", ref("b1")], [4, "Test Laundry One", "laundry_staff", ref("b1")],
    [5, "Test Rider One", "rider", ref("b1")], [12, "Test Manager Two", "branch_manager", ref("b2")],
    [14, "Test Laundry Two", "laundry_staff", ref("b2")], [15, "Test Rider Two", "rider", ref("b2")],
    [101, "Test Customer One", null, null], [102, "Test Customer Two", null, null],
  ];
  for (const [n, full_name, role, branch_id] of people) {
    add("profiles", { id: person(n), full_name, phone: `+966500000${String(n).padStart(3, "0")}` });
    if (role) add("staff_members", { id: uuid(), user_id: person(n), role, branch_id });
  }
  add("addresses", { id: ref("a1"), customer_id: person(101), zone_id: ref("c1"), label: "Home", district: "Olaya", street: "Invented Street 1", building: "10", latitude: 24.691, longitude: 46.686 });
  add("addresses", { id: ref("a2"), customer_id: person(102), zone_id: ref("c2"), label: "Home", district: "An Narjis", street: "Invented Street 2", building: "20", latitude: 24.836, longitude: 46.681 });
  [["d1", "wash_iron", "غسيل وكوي عادي", "Wash and iron", 24], ["d2", "express", "غسيل وكوي مستعجل", "Express wash and iron", 12], ["d3", "iron_only", "كوي فقط", "Iron only", 24]]
    .forEach(([k, code, name_ar, name_en, turnaround_hours], i) => add("services", { id: ref(k as string), code, name_ar, name_en, sort_order: i + 1, turnaround_hours }));
  const items = [["ثوب", "Thobe", 900, 1300, 300], ["قميص", "Shirt", 800, 1200, 300], ["شماغ", "Shemagh", 800, 1200, 300], ["غترة", "Ghutra", 800, 1200, 300],
    ["بشت", "Bisht", 3900, 5900, 1500], ["بدلة", "Suit", 3900, 5200, 1500], ["عباية", "Abaya", 2300, 3000, 900], ["بطانية", "Blanket", 2600, 3900, null]] as const;
  items.forEach(([name_ar, name_en], i) => add("item_types", { id: ref(`e${i + 1}`), name_ar, name_en, sort_order: i + 1 }));
  const list = ref("f1"), yesterday = new Date(Date.now() - 86_400_000).toISOString();
  add("price_lists", { id: list, name: "Starting prices", delivery_fee_halalas: 1200, effective_from: yesterday });
  items.forEach(([, , ...prices], i) => prices.forEach((price, s) => {
    if (price !== null) c.db.insert("price_list_entries", { price_list_id: list, service_id: ref(`d${s + 1}`), item_type_id: ref(`e${i + 1}`), price_halalas: price });
  }));
  c.db.run("update price_lists set published_at = ? where id = ?", now(), list);
  return true;
}
