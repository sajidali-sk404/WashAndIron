// End-to-end test against a LOCAL stack with the seed loaded. It changes data, so
// run it on a freshly reset database. It refuses to run against a remote project.
//
//   SUPABASE_URL, SUPABASE_PUBLISHABLE_KEY, SUPABASE_SECRET_KEY   required
//   DB_CONTAINER, WEBHOOK_SECRET                                  optional extras
import { createClient } from "@supabase/supabase-js";
import { execFileSync } from "node:child_process";
import { randomUUID } from "node:crypto";

const URL_ = process.env.SUPABASE_URL ?? "http://127.0.0.1:54321";
const PUBLISHABLE = process.env.SUPABASE_PUBLISHABLE_KEY;
const SECRET = process.env.SUPABASE_SECRET_KEY;
const DB = process.env.DB_CONTAINER;
const WEBHOOK_SECRET = process.env.WEBHOOK_SECRET;

if (!/^http:\/\/(127\.0\.0\.1|localhost)(:|\/|$)/.test(URL_)) {
  throw new Error("e2e runs against a local stack only");
}
if (!PUBLISHABLE || !SECRET) throw new Error("Set SUPABASE_PUBLISHABLE_KEY and SUPABASE_SECRET_KEY");

const id = (n) => `00000000-0000-4000-8000-${String(n).padStart(12, "0")}`;
const ref = (code) => `00000000-0000-4000-8000-0000000000${code}`;
const client = (key = PUBLISHABLE) =>
  createClient(URL_, key, { auth: { persistSession: false, autoRefreshToken: false } });

let passed = 0;
const failures = [];
function check(name, ok, detail) {
  if (ok) passed++;
  else failures.push(name);
  console.log(`${ok ? "ok  " : "FAIL"} ${name}${ok || detail === undefined ? "" : `  ${JSON.stringify(detail)}`}`);
}

async function ok(name, promise) {
  const { data, error } = await promise;
  check(name, !error, error && { code: error.code, message: error.message });
  return data;
}

async function refused(name, promise, expected) {
  const { data, error } = await promise;
  const matches = error && (!expected || `${error.code} ${error.message}`.includes(expected));
  check(name, Boolean(matches), error ? { message: error.message } : { data });
}

async function signIn(phone) {
  const supabase = client();
  const sent = await supabase.auth.signInWithOtp({ phone });
  if (sent.error) throw new Error(`sign-in failed: ${sent.error.message}`);
  const verified = await supabase.auth.verifyOtp({ phone, token: "123456", type: "sms" });
  if (verified.error) throw new Error(`code refused: ${verified.error.message}`);
  return supabase;
}

async function call(name, { token, key, body, raw } = {}) {
  const headers = { "Content-Type": "application/json" };
  if (key) headers.apikey = key;
  if (token) headers.Authorization = `Bearer ${token}`;
  const response = await fetch(`${URL_}/functions/v1/${name}`, {
    method: "POST",
    headers,
    body: raw ?? JSON.stringify(body ?? {}),
  });
  const text = await response.text();
  let json = null;
  try {
    json = JSON.parse(text);
  } catch { /* not JSON */ }
  return { status: response.status, body: json ?? text };
}

const token = async (supabase) => (await supabase.auth.getSession()).data.session.access_token;

const sql = (query) =>
  execFileSync("docker", ["exec", DB, "psql", "-U", "postgres", "-d", "postgres", "-tAc", query], {
    encoding: "utf8",
  }).trim();

const jpeg = () => new Blob([new Uint8Array([0xff, 0xd8, 0xff, 0xd9])], { type: "image/jpeg" });
const webp = () => new Blob([new TextEncoder().encode("RIFF0000WEBP")], { type: "image/webp" });

const pickupDate = new Date(Date.now() + 3 * 3600_000 + 2 * 86400_000).toISOString().slice(0, 10);

// Guest --------------------------------------------------------------------
console.log("\n# Guest");
const guest = client();
const services = await ok("guest reads services", guest.from("services").select("id"));
check("three services", services?.length === 3, services?.length);
const prices = await ok("guest reads current prices", guest.from("price_list_entries").select("id"));
check("prices are listed", prices?.length > 0);
await refused("guest cannot read orders", guest.from("orders").select("id"), "42501");
await refused("guest cannot read profiles", guest.from("profiles").select("id"), "42501");
await refused("guest cannot call book_order", guest.rpc("book_order", {
  p_order_id: randomUUID(), p_service_id: ref("d1"), p_items: [], p_address_id: ref("a1"),
  p_slot_id: randomUUID(), p_pickup_date: pickupDate, p_price_list_id: ref("f1"),
  p_payment_method: "cash",
}));

// Sign-in ------------------------------------------------------------------
console.log("\n# Sign-in");
const owner = await signIn("+966500000001");
const manager = await signIn("+966500000002");
const dispatcher = await signIn("+966500000003");
const laundry = await signIn("+966500000004");
const rider = await signIn("+966500000005");
const customer = await signIn("+966500000101");
const other = await signIn("+966500000102");
check("seven roles signed in with a code", true);

// A number without a test code goes through the Send SMS hook for real.
const fresh = `+9665${String(Date.now()).slice(-8)}`;
await ok("code for a new number goes through the SMS hook", client().auth.signInWithOtp({ phone: fresh }));
await new Promise((r) => setTimeout(r, 1500));
await refused("a second code within a minute is refused", client().auth.signInWithOtp({ phone: fresh }));
await refused("a wrong code is refused", client().auth.verifyOtp({ phone: fresh, token: "000000", type: "sms" }));

// Realtime -----------------------------------------------------------------
const seen = { customer: [], other: [] };
async function listen(supabase, bucket) {
  await supabase.realtime.setAuth(await token(supabase));
  await new Promise((resolve) => {
    const timer = setTimeout(resolve, 15000);
    supabase.channel(`orders-${bucket}`)
      .on("postgres_changes", { event: "*", schema: "public", table: "orders" },
        (event) => seen[bucket].push(event.new.id))
      .on("system", {}, (message) => {
        if (message.extension === "postgres_changes" && message.status === "ok") {
          clearTimeout(timer);
          resolve();
        }
      })
      .subscribe();
  });
}
await listen(customer, "customer");
await listen(other, "other");

// Door route ---------------------------------------------------------------
console.log("\n# Door route");
const order = randomUUID();
const slots = await ok("customer reads slots",
  customer.from("time_slots").select("id").eq("branch_id", ref("b1"))
    .eq("weekday", new Date(`${pickupDate}T00:00:00Z`).getUTCDay()).order("starts_at"));
const booking = {
  p_order_id: order, p_service_id: ref("d1"),
  p_items: [{ item_type_id: ref("e1"), quantity: 1 }, { item_type_id: ref("e2"), quantity: 1 }],
  p_address_id: ref("a1"), p_slot_id: slots[0].id, p_pickup_date: pickupDate,
  p_price_list_id: ref("f1"), p_payment_method: "cash",
};
const booked = await ok("customer books", customer.rpc("book_order", booking));
check("server total is 29.00 SAR", booked?.total_halalas === 2900, booked);
await ok("booking again is harmless", customer.rpc("book_order", booking));
await refused("client cannot set the status", customer.from("orders").update({ status: "delivered" }).eq("id", order), "42501");
await ok("dispatcher assigns the rider", dispatcher.rpc("assign_rider", { p_order_id: order, p_rider_id: id(5), p_kind: "pickup" }));
await ok("rider starts itemizing", rider.rpc("start_itemizing", { p_order_id: order }));

const items = [randomUUID(), randomUUID()];
await ok("rider lists the thobe", rider.rpc("upsert_item", { p_item_id: items[0], p_order_id: order, p_item_type_id: ref("e1") }));
await ok("rider lists the shirt", rider.rpc("upsert_item", { p_item_id: items[1], p_order_id: order, p_item_type_id: ref("e2"), p_conditions: ["stain"] }));
await refused("cannot submit without photos", rider.rpc("submit_items", { p_order_id: order }), "photo_missing");

const photos = [randomUUID(), randomUUID()];
const paths = items.map((item, i) => `${order}/${item}/${photos[i]}.jpg`);
for (let i = 0; i < 2; i++) {
  await ok(`rider uploads photo ${i + 1}`, rider.storage.from("item-photos").upload(paths[i], jpeg()));
  await ok(`rider registers photo ${i + 1}`, rider.rpc("register_item_photo", { p_photo_id: photos[i], p_item_id: items[i] }));
}
await refused("rider cannot overwrite a photo", rider.storage.from("item-photos").upload(paths[0], jpeg(), { upsert: true }));
await refused("owner cannot overwrite a photo", owner.storage.from("item-photos").update(paths[0], jpeg()));
const removedByOwner = await owner.storage.from("item-photos").remove([paths[0]]);
check("owner cannot delete a photo", (removedByOwner.data?.length ?? 0) === 0, removedByOwner.data);
await refused("only JPEG is accepted", rider.storage.from("item-photos")
  .upload(`${order}/${items[0]}/${randomUUID()}.jpg`, webp()));

await ok("rider submits", rider.rpc("submit_items", { p_order_id: order }));
const signed = await ok("customer gets a short signed link", customer.storage.from("item-photos").createSignedUrl(paths[0], 120));
const link = signed && await fetch(signed.signedUrl);
check("the link downloads the photo", link?.status === 200, link?.status);
await refused("another customer cannot sign a link", other.storage.from("item-photos").createSignedUrl(paths[0], 120));
await refused("another customer cannot download", other.storage.from("item-photos").download(paths[0]));
await refused("cleaning cannot start before approval", laundry.rpc("start_processing", { p_order_id: order }), "invalid_status");

const current = await ok("customer reads the order", customer.from("orders").select("items_revision").eq("id", order).single());
await refused("a stale revision is refused", customer.rpc("confirm_order", { p_order_id: order, p_revision: 1 }), "stale_revision");
await ok("customer confirms", customer.rpc("confirm_order", { p_order_id: order, p_revision: current.items_revision }));
await ok("confirming twice is harmless", customer.rpc("confirm_order", { p_order_id: order, p_revision: current.items_revision }));
await ok("laundry receives", laundry.rpc("mark_received", { p_order_id: order }));
await ok("cleaning starts", laundry.rpc("start_processing", { p_order_id: order }));

const issue = randomUUID();
await ok("laundry reports a tear", laundry.rpc("report_issue", { p_issue_id: issue, p_item_id: items[1], p_kind: "tear" }));
const issuePhoto = randomUUID();
await ok("laundry uploads an issue photo", laundry.storage.from("issue-photos").upload(`${order}/${issue}/${issuePhoto}.jpg`, jpeg()));
await ok("and registers it", laundry.rpc("register_issue_photo", { p_photo_id: issuePhoto, p_issue_id: issue }));
await refused("order cannot be ready while on hold", laundry.rpc("mark_ready", { p_order_id: order }), "item_on_hold");
await ok("customer returns the item", customer.rpc("decide_issue", { p_issue_id: issue, p_decision: "return" }));
await ok("laundry marks ready", laundry.rpc("mark_ready", { p_order_id: order }));

const hidden = await ok("laundry reads its queue", laundry.rpc("staff_order_queue"));
check("the queue has the order", hidden?.some((r) => r.order_id === order));
const detail = await ok("laundry reads the detail", laundry.rpc("staff_order_detail", { p_order_id: order }));
check("no phone or address in the detail", !/9665\d{8}|Invented Street/.test(JSON.stringify(detail)));
const direct = await laundry.from("orders").select("id");
check("laundry cannot read orders directly", (direct.data?.length ?? 0) === 0, direct.data);

await ok("dispatcher assigns delivery", dispatcher.rpc("assign_rider", { p_order_id: order, p_rider_id: id(5), p_kind: "delivery" }));
await ok("rider sets out", rider.rpc("send_out_for_delivery", { p_order_id: order }));
const unpaid = await ok("rider tries to deliver unpaid", rider.rpc("complete_delivery", { p_order_id: order, p_code: "000000" }));
check("unpaid delivery is refused", unpaid?.code === "payment_required", unpaid);
const cash = await ok("rider records cash", rider.rpc("record_cash_payment", { p_payment_id: randomUUID(), p_order_id: order }));
check("cash is the reduced total", cash === 2100, cash);
const code = await ok("customer gets a delivery code", customer.rpc("issue_delivery_code", { p_order_id: order }));
const wrong = await ok("rider enters a wrong code", rider.rpc("complete_delivery", { p_order_id: order, p_code: code === "000000" ? "000001" : "000000" }));
check("wrong code is refused", wrong?.code === "wrong_code", wrong);
const arabic = code.replace(/\d/g, (d) => "٠١٢٣٤٥٦٧٨٩"[d]);
const delivered = await ok("rider enters the code in Arabic digits", rider.rpc("complete_delivery", { p_order_id: order, p_code: arabic }));
check("delivered", delivered?.ok === true, delivered);
const after = await rider.from("profiles").select("id").eq("id", id(101));
check("rider loses the customer's details", (after.data?.length ?? 0) === 0, after.data);

await new Promise((r) => setTimeout(r, 3000));
check("customer received live updates", seen.customer.includes(order), seen.customer.length);
check("another customer received none", !seen.other.includes(order), seen.other.length);

// Laundry route and online payment -----------------------------------------
console.log("\n# Sealed bags and online payment");
const bagged = randomUUID();
await ok("customer books online payment", customer.rpc("book_order", { ...booking, p_order_id: bagged, p_payment_method: "online" }));
await ok("assign rider", dispatcher.rpc("assign_rider", { p_order_id: bagged, p_rider_id: id(5), p_kind: "pickup" }));
const bag = randomUUID();
await ok("rider takes sealed bags", rider.rpc("receive_bags", { p_order_id: bagged, p_bags: [{ id: bag, seal_code: "S-1" }] }));
await ok("laundry receives the bags", laundry.rpc("mark_received", { p_order_id: bagged }));
await ok("laundry starts itemizing", laundry.rpc("start_itemizing", { p_order_id: bagged }));
const bagItem = randomUUID();
const bagPhoto = randomUUID();
await ok("laundry lists an item", laundry.rpc("upsert_item", { p_item_id: bagItem, p_order_id: bagged, p_item_type_id: ref("e1"), p_bag_id: bag }));
await refused("rider cannot photograph sealed bags", rider.storage.from("item-photos").upload(`${bagged}/${bagItem}/${randomUUID()}.jpg`, jpeg()));
await ok("laundry uploads the photo", laundry.storage.from("item-photos").upload(`${bagged}/${bagItem}/${bagPhoto}.jpg`, jpeg()));
await ok("laundry registers it", laundry.rpc("register_item_photo", { p_photo_id: bagPhoto, p_item_id: bagItem }));
const revision = await ok("laundry submits", laundry.rpc("submit_items", { p_order_id: bagged }));

const paymentId = randomUUID();
const customerToken = await token(customer);
const early = await call("create-payment", { token: customerToken, key: PUBLISHABLE, body: { payment_id: paymentId, order_id: bagged } });
check("no charge before approval", early.body?.code === "invalid_status", early);
await ok("customer confirms", customer.rpc("confirm_order", { p_order_id: bagged, p_revision: revision }));
const created = await call("create-payment", { token: customerToken, key: PUBLISHABLE, body: { payment_id: paymentId, order_id: bagged } });
check("create-payment returns the server amount", created.body?.amount_halalas === 2100, created);
const noAuth = await call("create-payment", { key: PUBLISHABLE, body: { payment_id: paymentId, order_id: bagged } });
check("create-payment needs a signed-in user", noAuth.status === 401, noAuth);
const extra = await call("create-payment", { token: customerToken, key: PUBLISHABLE, body: { payment_id: paymentId, order_id: bagged, amount: 1 } });
check("a client amount is rejected", extra.body?.code === "invalid_input", extra);
const short = await call("verify-payment", { token: customerToken, key: PUBLISHABLE, body: { payment_id: paymentId, provider_payment_id: `fake_paid_100_${paymentId}` } });
check("a short payment is refused", short.body?.code === "payment_mismatch", short);
const stranger = await call("verify-payment", { token: await token(other), key: PUBLISHABLE, body: { payment_id: paymentId, provider_payment_id: `fake_paid_2100_${paymentId}` } });
check("another customer cannot verify it", stranger.status === 404, stranger);
const verified = await call("verify-payment", { token: customerToken, key: PUBLISHABLE, body: { payment_id: paymentId, provider_payment_id: `fake_paid_2100_${paymentId}` } });
check("verify-payment marks it paid", verified.body?.status === "paid", verified);

if (WEBHOOK_SECRET) {
  const event = (secret) => ({ id: randomUUID(), type: "payment_paid", secret_token: secret, data: { id: `fake_paid_2100_${paymentId}` } });
  const forged = await call("moyasar-webhook", { body: event("guess") });
  check("a webhook with a wrong secret is refused", forged.status === 401, forged);
  const hook = event(WEBHOOK_SECRET);
  const first = await call("moyasar-webhook", { body: hook });
  const again = await call("moyasar-webhook", { body: hook });
  check("the webhook can arrive twice", first.status === 200 && again.status === 200, [first, again]);
}

await ok("cleaning starts", laundry.rpc("start_processing", { p_order_id: bagged }));
const problem = randomUUID();
await ok("laundry reports an issue", laundry.rpc("report_issue", { p_issue_id: problem, p_item_id: bagItem, p_kind: "damage" }));
await ok("manager requests the invoice", manager.rpc("request_invoice", { p_order_id: bagged }));
await ok("customer returns the paid item", customer.rpc("decide_issue", { p_issue_id: problem, p_decision: "return" }));
const refunds = await ok("customer sees the refund", customer.from("refunds").select("amount_halalas").eq("order_id", bagged));
check("the item price is refunded", refunds?.[0]?.amount_halalas === 900, refunds);

// Scheduled work -------------------------------------------------------------
console.log("\n# Scheduled functions");
const anonOutbox = await call("process-outbox", { key: PUBLISHABLE });
check("process-outbox refuses the publishable key", anonOutbox.status === 401, anonOutbox);
const drained = await call("process-outbox", { key: SECRET });
check("process-outbox sends everything", drained.status === 200 && drained.body.failed === 0, drained);
for (let i = 0; i < 5; i++) await call("process-outbox", { key: SECRET });
const settled = await ok("customer reads money records", customer.from("refunds").select("status").eq("order_id", bagged));
check("the online refund succeeded", settled?.[0]?.status === "succeeded", settled);
const invoices = await ok("customer reads invoices", customer.from("invoices").select("kind,status").eq("order_id", bagged));
check("invoice and credit note are issued", invoices?.length === 2 && invoices.every((i) => i.status === "issued"), invoices);
const retention = await call("retention-job", { key: SECRET });
check("retention deletes nothing without a period", retention.body?.deleted === 0, retention);

// Owner and staff accounts ---------------------------------------------------
console.log("\n# Owner");
await refused("rider cannot publish prices", rider.rpc("publish_price_list", { p_id: ref("f1") }), "42501");
await refused("manager cannot upload catalogue images", manager.storage.from("catalogue").upload(`${ref("e1")}/${randomUUID()}.webp`, webp()));
const image = `${ref("e1")}/${randomUUID()}.webp`;
await ok("owner uploads a catalogue image", owner.storage.from("catalogue").upload(image, webp()));
const publicImage = await fetch(guest.storage.from("catalogue").getPublicUrl(image).data.publicUrl);
check("guests can view it", publicImage.status === 200, publicImage.status);

const newPhone = `+9665${String(Date.now() + 7).slice(-8)}`;
const newStaff = { action: "create", phone: newPhone, full_name: "Test New Rider", role: "rider", branch_id: ref("b1") };
const byRider = await call("staff-admin", { token: await token(rider), key: PUBLISHABLE, body: newStaff });
check("a rider cannot create staff", byRider.status === 403, byRider);
const byOwner = await call("staff-admin", { token: await token(owner), key: PUBLISHABLE, body: newStaff });
check("the owner creates a staff account", byOwner.status === 201, byOwner);
const twice = await call("staff-admin", { token: await token(owner), key: PUBLISHABLE, body: newStaff });
check("creating it twice is refused", twice.body?.code === "already_staff", twice);
const off = await call("staff-admin", { token: await token(owner), key: PUBLISHABLE, body: { action: "update", user_id: id(4), active: false } });
check("the owner deactivates staff", off.status === 200, off);
const gone = await laundry.rpc("staff_order_queue");
check("access is lost on the next request", gone.data?.length === 0, gone.data);
const on = await call("staff-admin", { token: await token(owner), key: PUBLISHABLE, body: { action: "update", user_id: id(4), active: true } });
check("the owner switches staff on again", on.status === 200, on);

// Places, business and tracking --------------------------------------------
console.log("\n# Places, business and tracking");
const pinned = await ok("a customer finds the area under a pin", customer.rpc("zone_at", { p_latitude: 24.69, p_longitude: 46.685 }));
check("it is Olaya", pinned === ref("c1"), pinned);
const nowhere = await customer.rpc("zone_at", { p_latitude: 21.54, p_longitude: 39.17 });
check("Jeddah has no area", nowhere.data === null && !nowhere.error, nowhere);
await refused("a pin outside every area is refused", customer.from("addresses").insert({ zone_id: ref("c1"), district: "x", street: "y", latitude: 21.54, longitude: 39.17 }), "outside_area");
const noLogin = await call("places", { key: PUBLISHABLE, body: { action: "reverse", lang: "en", latitude: 24.69, longitude: 46.68 } });
check("guests cannot use place search", noLogin.status === 401, noLogin.status);
const abroad = await call("places", { token: await token(customer), key: PUBLISHABLE, body: { action: "reverse", lang: "en", latitude: 48.85, longitude: 2.35 } });
check("place search refuses points abroad", abroad.body?.code === "invalid_input", abroad);

const company = randomUUID();
await ok("a customer registers a business", customer.from("organizations").insert({ id: company, name: "Test Hotel", cr_number: "1010000001" }));
await refused("one business for each account", customer.from("organizations").insert({ name: "Second", cr_number: "1010000002" }), "23505");
const unseen = await other.from("organizations").select("id");
check("other customers cannot see it", unseen.data?.length === 0, unseen);
const freeSlots = await ok("slots are free", customer.rpc("available_slots", { p_zone_id: ref("c1") }));
const [list] = await ok("current prices", customer.from("price_lists").select("id").order("effective_from", { ascending: false }).limit(1));
const large = { p_order_id: randomUUID(), p_service_id: ref("d1"), p_items: [{ item_type_id: ref("e2"), quantity: 750 }], p_address_id: ref("a1"), p_slot_id: freeSlots.at(-1).slot_id, p_pickup_date: freeSlots.at(-1).pickup_date, p_price_list_id: list.id, p_payment_method: "cash" };
await refused("750 shirts are too many for a personal order", customer.rpc("book_order", large), "invalid_items");
const bulk = await ok("but not for a business", customer.rpc("book_order", { ...large, p_organization_id: company }));
await refused("another customer cannot use the business", other.rpc("book_order", { ...large, p_order_id: randomUUID(), p_organization_id: company }), "business_not_found");

const tracked = await ok("a guest tracks with the order number and phone", guest.rpc("track_order", { p_order_number: bulk?.order_number, p_phone: "+966500000101" }));
check("and sees the progress only", tracked?.status === "booked" && !JSON.stringify(tracked).match(/hotel|street|halalas/i), tracked);
const guess = await guest.rpc("track_order", { p_order_number: bulk?.order_number, p_phone: "+966500000102" });
check("the wrong phone sees nothing", guess.data?.result === "not_found" && Object.keys(guess.data).length === 1, guess.data);
const passwords = await guest.auth.signUp({ email: "nobody@example.com", password: randomUUID() });
check("email and password sign-up stays closed", Boolean(passwords.error));

// Account deletion ------------------------------------------------------------
console.log("\n# Account deletion");
await refused("staff cannot delete their own account", rider.rpc("delete_account"), "not_allowed");
await ok("a customer deletes the account", other.rpc("delete_account"));
const erased = await owner.from("profiles").select("full_name, phone").eq("id", id(102)).single();
check("name and phone are gone", erased.data?.full_name === null && erased.data?.phone === null, erased.data);
const reborn = await signIn("+966500000102");
const newId = (await reborn.auth.getUser()).data.user?.id;
check("the number can register again as a new customer", Boolean(newId) && newId !== id(102));

if (DB) {
  console.log("\n# Retention and scheduler");
  sql(`insert into private.app_settings (key, value) values ('photo_retention_days','30') on conflict (key) do update set value = excluded.value`);
  sql(`set session_replication_role = replica; update public.item_photos set created_at = now() - interval '90 days' where order_id = '${order}'; update public.orders set updated_at = now() - interval '90 days' where id = '${order}'`);
  const purged = await call("retention-job", { key: SECRET });
  check("expired photos are deleted", purged.body?.deleted === 2, purged);
  const download = await owner.storage.from("item-photos").download(paths[0]);
  check("the file is gone", Boolean(download.error));
  check("the delivered order is kept", sql(`select status from public.orders where id = '${order}'`) === "delivered");
  sql(`delete from private.app_settings where key = 'photo_retention_days'`);
}

for (const supabase of [customer, other]) await supabase.removeAllChannels();
console.log(`\n${passed} passed, ${failures.length} failed`);
if (failures.length) {
  console.log(failures.map((f) => `  - ${f}`).join("\n"));
  process.exitCode = 1;
}
process.exit();
