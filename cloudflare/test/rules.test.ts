// The rules that must never break, run against the real Worker and database locally.
import { env, runInDurableObject, SELF } from "cloudflare:test";
import { beforeAll, describe, expect, it } from "vitest";

const ref = (code: string) => `00000000-0000-4000-8000-0000000000${code}`;
const person = (n: number) => `00000000-0000-4000-8000-${String(n).padStart(12, "0")}`;
const phone = (n: number) => `+966500000${String(n).padStart(3, "0")}`;
const uuid = () => crypto.randomUUID();
const bindings = env as any;
const db = () => bindings.DB.get(bindings.DB.idFromName("main"));

async function call(path: string, body: unknown, token?: string, init: RequestInit = {}) {
  const response = await SELF.fetch(`http://api.test${path}`, {
    method: "POST", body: JSON.stringify(body), ...init,
    headers: { "Content-Type": "application/json", ...(token ? { Authorization: `Bearer ${token}` } : {}), ...init.headers },
  });
  return { status: response.status, ...(await response.json<any>()) };
}
const rpc = (token: string | undefined, name: string, args: object = {}) => call(`/rpc/${name}`, args, token);
async function ok(token: string | undefined, name: string, args: object = {}) {
  const reply = await rpc(token, name, args);
  expect(reply.error, `${name}: ${reply.error?.code}`).toBeUndefined();
  return reply.data;
}
const refused = async (token: string | undefined, name: string, args: object, code: string) =>
  expect((await rpc(token, name, args)).error?.code, name).toBe(code);

async function signIn(n: number): Promise<string> {
  expect((await call("/auth/code", { phone: phone(n) })).error).toBeUndefined();
  return (await call("/auth/verify", { phone: phone(n), code: "123456" })).data.token;
}
const put = (path: string, token: string, bytes: number[], type = "image/jpeg") => SELF.fetch(`http://api.test/files/${path}`, {
  method: "PUT", body: new Uint8Array(bytes), headers: { Authorization: `Bearer ${token}`, "Content-Type": type },
});
const jpeg = [0xff, 0xd8, 0xff, 0xe0, 1, 2, 3];

let owner: string, manager: string, dispatcher: string, laundry: string, rider: string, customer: string, other: string, laundry2: string;
beforeAll(async () => {
  await call("/dev/seed", {});
  [owner, manager, dispatcher, laundry, rider, customer, other, laundry2] = await Promise.all([1, 2, 3, 4, 5, 101, 102, 14].map(signIn));
});

async function book(token = customer, extra: object = {}, quantities: [string, number][] = [["e1", 1], ["e2", 1]]) {
  const [menu, slots] = [await ok(token, "catalogue"), await ok(token, "available_slots", { p_zone_id: ref("c1") })];
  const slot = slots.at(-1);
  const id = uuid();
  const args = {
    p_order_id: id, p_service_id: ref("d1"), p_items: quantities.map(([t, quantity]) => ({ item_type_id: ref(t), quantity })),
    p_address_id: ref("a1"), p_slot_id: slot.slot_id, p_pickup_date: slot.pickup_date, p_pickup_time: slot.starts_at.slice(0, 5), p_price_list_id: menu.price_list.id,
    ...extra,
  };
  return { id, args, reply: await rpc(token, "book_order", args) };
}
async function upload(orderId: string, itemId: string, token = rider) {
  const photo = uuid();
  expect((await put(`item-photos/${orderId}/${itemId}/${photo}.jpg`, token, jpeg)).status).toBe(200);
  await ok(token, "register_item_photo", { p_photo_id: photo, p_item_id: itemId });
  return photo;
}
async function toApproval(extra: object = {}) {
  const { id } = await book(customer, extra);
  await ok(dispatcher, "assign_rider", { p_order_id: id, p_rider_id: person(5), p_kind: "pickup" });
  await ok(rider, "start_itemizing", { p_order_id: id });
  const items = [uuid(), uuid()];
  for (const [i, type] of ["e1", "e2"].entries()) {
    await ok(rider, "upsert_item", { p_item_id: items[i], p_order_id: id, p_item_type_id: ref(type) });
    await upload(id, items[i]);
  }
  const revision = await ok(rider, "submit_items", { p_order_id: id });
  return { id, items, revision };
}

describe("guests and sign-in", () => {
  it("lets a guest read the catalogue and nothing else", async () => {
    const menu = await ok(undefined, "catalogue");
    expect(menu.services).toHaveLength(3);
    expect(menu.price_list.delivery_fee_halalas).toBe(1200);
    for (const name of ["my_orders", "my_profile", "list_orders", "book_order", "zone_at"]) await refused(undefined, name, {}, "not_allowed");
    expect((await rpc("not-a-token", "my_orders")).status).toBe(401);
    expect((await rpc(customer, "constructor")).error.code).toBe("not_found");
  });
  it("counts wrong codes and ends a session at sign-out", async () => {
    await call("/auth/code", { phone: phone(103) });
    for (let i = 0; i < 5; i++) expect((await call("/auth/verify", { phone: phone(103), code: "000000" })).error.code).toBe("bad_code");
    expect((await call("/auth/verify", { phone: phone(103), code: "123456" })).error.code).toBe("bad_code");
    const token = await signIn(104);
    expect((await ok(token, "my_profile")).staff).toBeNull();
    await call("/auth/signout", {}, token);
    expect((await rpc(token, "my_profile")).error.code).toBe("signed_out");
  });
  it("gives an online demo one secret code, and refuses a guessable one", async () => {
    await (runInDurableObject as any)(db(), async (instance: any) => {
      const { SMS_PROVIDER, TEST_OTP } = instance.env;
      instance.env.SMS_PROVIDER = "demo";
      try {
        instance.env.TEST_OTP = "123456";
        expect((await instance.sendCode(null, "+966555000002", "9.9.9.9")).error.code).toBe("sms_failed");
        instance.env.TEST_OTP = "804271";
        expect(await instance.sendCode(null, "+966555000003", "9.9.9.9")).toEqual({ data: null });
        expect((await instance.verifyCode(null, "+966555000003", "123456")).error.code).toBe("bad_code");
        expect((await instance.verifyCode(null, "+966555000003", "804271")).data.token).toBeTruthy();
      } finally {
        Object.assign(instance.env, { SMS_PROVIDER, TEST_OTP });
      }
    });
  });
  it("limits real text messages for each number", async () => {
    await (runInDurableObject as any)(db(), async (instance: any) => {
      const before = instance.env.SMS_PROVIDER;
      instance.env.SMS_PROVIDER = "test-real";
      try {
        expect(await instance.sendCode(null, "+966555000001", "1.2.3.4")).toEqual({ data: null });
        expect((await instance.sendCode(null, "+966555000001", "1.2.3.4")).error.code).toBe("too_many_codes");
      } finally {
        instance.env.SMS_PROVIDER = before;
      }
    });
  });
});

describe("prices", () => {
  it("is changed only by the owner, and booked orders keep theirs", async () => {
    const before = await book();
    expect(before.reply.data.total_halalas).toBe(2900);
    const list = uuid();
    const entries = ["d1", "d2", "d3"].map((s) => ({ service_id: ref(s), item_type_id: ref("e1"), price_halalas: 2000 }))
      .concat({ service_id: ref("d1"), item_type_id: ref("e2"), price_halalas: 800 });
    const args = { p_id: list, p_name: "new", p_delivery_fee_halalas: 1200, p_entries: entries };
    for (const token of [manager, dispatcher, laundry, rider, customer]) await refused(token, "save_price_list", args, "not_allowed");
    await ok(owner, "save_price_list", args);
    await ok(owner, "publish_price_list", { p_id: list });
    await refused(owner, "save_price_list", args, "price_list_published");
    expect((await ok(customer, "order_detail", { p_order_id: before.id })).total_halalas).toBe(2900);
    await refused(customer, "book_order", { ...before.args, p_order_id: uuid() }, "price_changed");
    // Back to the starting prices for the other tests.
    const again = uuid();
    await runInDurableObject(db(), async (_, state) => {
      const rows = state.storage.sql.exec("select * from price_list_entries where price_list_id = ?", ref("f1")).toArray();
      expect(() => state.storage.sql.exec("update price_list_entries set price_halalas = 1 where price_list_id = ?", ref("f1"))).toThrow();
      return rows;
    }).then((rows) => ok(owner, "save_price_list", { p_id: again, p_name: "start", p_delivery_fee_halalas: 1200, p_entries: rows.map((r: any) => ({ service_id: r.service_id, item_type_id: r.item_type_id, price_halalas: r.price_halalas })) }));
    await ok(owner, "publish_price_list", { p_id: again });
  });
  it("ignores repeated bookings and prices on the server", async () => {
    const first = await book();
    expect((await rpc(customer, "book_order", first.args)).data.order_number).toBe(first.reply.data.order_number);
    await refused(other, "book_order", first.args, "not_allowed");
    expect((await book(customer, {}, [["e1", 201]])).reply.error.code).toBe("invalid_items");
  });
});

describe("approval, photos and privacy", () => {
  it("cannot be cleaned without the customer's approval of the current list", async () => {
    const { id, items, revision } = await toApproval();
    await refused(laundry, "start_processing", { p_order_id: id }, "invalid_status");
    await refused(other, "confirm_order", { p_order_id: id, p_revision: revision }, "not_allowed");
    await refused(customer, "confirm_order", { p_order_id: id, p_revision: revision - 1 }, "stale_revision");
    await ok(customer, "request_correction", { p_order_id: id, p_note: "one more" });
    await upload(id, items[0]);
    const next = await ok(rider, "submit_items", { p_order_id: id });
    await refused(customer, "confirm_order", { p_order_id: id, p_revision: revision }, "stale_revision");
    await ok(customer, "confirm_order", { p_order_id: id, p_revision: next });
    await ok(customer, "confirm_order", { p_order_id: id, p_revision: next });
    await ok(laundry, "mark_received", { p_order_id: id });
    // The database itself refuses, even if a function tried.
    await runInDurableObject(db(), async (_, state) => {
      state.storage.sql.exec("update orders set items_revision = items_revision + 1 where id = ?", id);
      expect(() => state.storage.sql.exec("update orders set status = 'processing' where id = ?", id)).toThrow(/confirmation_required/);
      state.storage.sql.exec("update orders set items_revision = items_revision - 1 where id = ?", id);
      expect(() => state.storage.sql.exec("delete from item_photos where order_id = ?", id)).toThrow(/immutable_record/);
      expect(() => state.storage.sql.exec("update confirmations set total_halalas = 0 where order_id = ?", id)).toThrow(/immutable_record/);
    });
  });

  it("keeps photos private and never overwrites one", async () => {
    const { id, items } = await toApproval();
    const path = (await ok(customer, "order_detail", { p_order_id: id })).order_items[0].item_photos[0].storage_path;
    const links = await call("/sign", { bucket: "item-photos", paths: [path] }, customer);
    expect((await SELF.fetch(links.data[0].url)).status).toBe(200);
    expect((await SELF.fetch(links.data[0].url.replace(/signature=.*/, "signature=x"))).status).toBe(403);
    expect((await SELF.fetch(`http://api.test/files/item-photos/${path}`)).status).toBe(403);
    expect((await call("/sign", { bucket: "item-photos", paths: [path] }, other)).data).toHaveLength(0);
    // Only while listing items, only the assigned people, never twice.
    expect((await put(`item-photos/${id}/${items[0]}/${uuid()}.jpg`, rider, jpeg)).status).toBe(403);
    expect((await SELF.fetch(`http://api.test/files/item-photos/${path}`, { method: "DELETE", headers: { Authorization: `Bearer ${owner}` } })).status).toBe(403);
    await ok(customer, "request_correction", { p_order_id: id });
    const [, item, photo] = path.split(/[/.]/);
    expect((await put(`item-photos/${id}/${item}/${photo}.jpg`, rider, jpeg)).status).toBe(409);
    expect((await put(`item-photos/${id}/${item}/${uuid()}.jpg`, customer, jpeg)).status).toBe(403);
    expect((await put(`item-photos/${id}/${item}/${uuid()}.jpg`, rider, [1, 2, 3])).status).toBe(400);
  });

  it("hides customer details from laundry staff, strangers and finished riders", async () => {
    const { id, revision } = await toApproval();
    const floor = JSON.stringify([await ok(laundry, "staff_order_queue"), await ok(laundry, "staff_order_detail", { p_order_id: id })]);
    expect(floor).not.toMatch(/966500000101|Invented Street|halalas/);
    expect(await ok(laundry, "names_of", { ids: [person(101)] })).toHaveLength(0);
    expect(await ok(laundry2, "staff_order_queue")).toHaveLength(0);
    await refused(laundry2, "staff_order_detail", { p_order_id: id }, "not_allowed");
    await refused(other, "order_detail", { p_order_id: id }, "not_found");
    // This one has the address, so laundry staff may not use it.
    await refused(laundry, "order_detail", { p_order_id: id }, "not_found");
    await refused(laundry, "list_orders", {}, "not_allowed");
    expect(await ok(rider, "names_of", { ids: [person(101)] })).toHaveLength(0);
    expect((await ok(rider, "rider_jobs")).some((j: any) => j.orders.id === id && j.orders.profiles.phone === phone(101))).toBe(true);
    await ok(customer, "confirm_order", { p_order_id: id, p_revision: revision });
    await ok(laundry, "mark_received", { p_order_id: id });
    expect((await ok(rider, "rider_jobs")).some((j: any) => j.orders.id === id)).toBe(false);
  });

  it("stops only the problem item, is paid before it leaves and needs the delivery code", async () => {
    const { id, items, revision } = await toApproval();
    await ok(customer, "confirm_order", { p_order_id: id, p_revision: revision });
    await ok(laundry, "mark_received", { p_order_id: id });
    await ok(laundry, "start_processing", { p_order_id: id });
    const issue = uuid();
    await ok(laundry, "report_issue", { p_issue_id: issue, p_item_id: items[1], p_kind: "tear" });
    await refused(laundry, "mark_ready", { p_order_id: id }, "item_on_hold");
    await ok(customer, "decide_issue", { p_issue_id: issue, p_decision: "return" });
    await ok(laundry, "mark_ready", { p_order_id: id });
    await ok(dispatcher, "assign_rider", { p_order_id: id, p_rider_id: person(5), p_kind: "delivery" });
    await refused(dispatcher, "send_out_for_delivery", { p_order_id: id }, "payment_required");
    expect((await call("/payments/start", { order_id: id }, other)).error.code).toBe("not_allowed");
    const { url } = (await call("/payments/start", { order_id: id }, customer)).data;
    // Pressing Pay again gives the same page.
    expect((await call("/payments/start", { order_id: id }, customer)).data.url).toBe(url);
    expect((await call("/payments/check", { order_id: id }, customer)).data).toEqual({ paid: true });
    await ok(dispatcher, "send_out_for_delivery", { p_order_id: id });
    const code = await ok(customer, "issue_delivery_code", { p_order_id: id });
    expect(await ok(rider, "complete_delivery", { p_order_id: id, p_code: code === "000000" ? "000001" : "000000" })).toEqual({ ok: false, code: "wrong_code" });
    expect(await ok(rider, "complete_delivery", { p_order_id: id, p_code: code })).toEqual({ ok: true });
    await refused(rider, "record_cash_payment", { p_order_id: id }, "not_found");
  });

  it("takes online payment only, after approval, and only the server's amount", async () => {
    expect((await book(customer, { p_payment_method: "cash" })).reply.error).toBeTruthy();
    expect((await book(customer, { p_pickup_time: "03:00" })).reply.error.code).toBe("slot_unavailable");
    const { id, revision } = await toApproval();
    expect((await call("/payments/start", { order_id: id }, customer)).error.code).toBe("invalid_status");
    await ok(customer, "confirm_order", { p_order_id: id, p_revision: revision });
    expect((await call("/payments/check", { order_id: id }, customer)).data).toEqual({ paid: false });
    await call("/payments/start", { order_id: id }, customer);
    expect((await call("/payments/check", { order_id: id }, other)).error.code).toBe("not_allowed");
    expect((await call("/payments/check", { order_id: id }, customer)).data).toEqual({ paid: true });
    expect((await call("/payments/start", { order_id: id }, customer)).error.code).toBe("nothing_due");
  });
});

describe("live updates", () => {
  it("tells only the people who may see the order", async () => {
    const { id, items, revision } = await toApproval();
    await ok(customer, "confirm_order", { p_order_id: id, p_revision: revision });
    const listen = async (token: string) => {
      const response = await SELF.fetch("http://api.test/live", { headers: { Upgrade: "websocket", "Sec-WebSocket-Protocol": `bearer, ${token}` } });
      expect(response.status).toBe(101);
      const seen: string[] = [];
      response.webSocket!.accept();
      response.webSocket!.addEventListener("message", (e) => seen.push(String(e.data)));
      return seen;
    };
    const [mine, theirs] = [await listen(customer), await listen(laundry2)];
    await ok(laundry, "report_issue", { p_issue_id: uuid(), p_item_id: items[0], p_kind: "stain" });
    await expect.poll(() => mine.join()).toContain(id);
    expect(theirs.join()).not.toContain(id);
  });
});

describe("places, business, staff and account", () => {
  it("lets the pin decide the area", async () => {
    expect(await ok(customer, "zone_at", { p_latitude: 24.84, p_longitude: 46.68 })).toBe(ref("c2"));
    await refused(customer, "add_address", { id: uuid(), zone_id: ref("c1"), district: "x", street: "y", latitude: 21.54, longitude: 39.17 }, "outside_area");
  });
  it("allows a business 2000 of an item, only for its owner, and tracks by number and phone", async () => {
    await refused(customer, "save_business", { name: "Test Hotel", cr_number: "123" }, "bad_cr");
    const company = (await ok(customer, "save_business", { name: "Test Hotel", cr_number: "١٠١٠٠٠٠٠٠١" })).id;
    const big = await book(customer, { p_organization_id: company }, [["e2", 750]]);
    expect(big.reply.data.total_halalas).toBe(750 * 800 + 1200);
    await refused(other, "book_order", { ...big.args, p_order_id: uuid(), p_address_id: ref("a2") }, "business_not_found");
    const number = big.reply.data.order_number;
    const tracked = await ok(undefined, "track_order", { p_order_number: number, p_phone: phone(101) });
    expect(Object.keys(tracked).sort()).toEqual(["capture_route", "order_number", "pickup_date", "result", "service", "status", "updated_at"]);
    for (let i = 0; i < 10; i++) expect((await ok(undefined, "track_order", { p_order_number: number, p_phone: phone(102) })).result).toBe("not_found");
    expect((await ok(undefined, "track_order", { p_order_number: number, p_phone: phone(101) })).result).toBe("too_many_tries");
  });
  it("lets only the owner manage staff, and removal works at once", async () => {
    const args = { phone: "+966500000106", full_name: "New Rider", role: "rider", branch_id: ref("b1") };
    await refused(manager, "create_staff", args, "not_allowed");
    const { user_id } = await ok(owner, "create_staff", args);
    await refused(owner, "create_staff", args, "already_staff");
    await refused(owner, "update_staff", { user_id: person(1), active: false }, "last_owner");
    await ok(owner, "update_staff", { user_id: person(4), active: false });
    expect(await ok(laundry, "staff_order_queue")).toHaveLength(0);
    await ok(owner, "update_staff", { user_id: person(4), active: true });
    expect(user_id).toBeTruthy();
  });
  it("deletes a customer account only when nothing is open", async () => {
    await refused(rider, "delete_account", {}, "not_allowed");
    await refused(customer, "delete_account", {}, "open_orders");
    await ok(other, "delete_account");
    expect((await rpc(other, "my_profile")).error.code).toBe("signed_out");
    expect(await signIn(102)).toBeTruthy();
  });
});

describe("notifications", () => {
  const feed = async (token: string) => ok(token, "my_notifications");
  const kinds = async (token: string, order: string) =>
    (await feed(token)).items.filter((n: any) => n.order_id === order).map((n: any) => n.kind);

  it("tells the desk about a booking, and nobody about their own action", async () => {
    const { id } = await book();
    for (const token of [owner, manager, dispatcher]) expect(await kinds(token, id)).toEqual(["new_order"]);
    for (const token of [customer, laundry, rider]) expect(await kinds(token, id)).toEqual([]);
    await ok(dispatcher, "assign_rider", { p_order_id: id, p_rider_id: person(5), p_kind: "pickup" });
    await ok(dispatcher, "assign_rider", { p_order_id: id, p_rider_id: person(5), p_kind: "pickup" });
    expect(await kinds(rider, id)).toEqual(["pickup_assigned"]);
    expect(await kinds(customer, id)).toEqual(["rider_assigned"]);
    expect(await kinds(dispatcher, id)).toEqual(["new_order"]);
  });

  it("follows approval and payment, and counts what is unread", async () => {
    const { id, revision } = await toApproval();
    expect(await kinds(customer, id)).toContain("approval_needed");
    await ok(customer, "confirm_order", { p_order_id: id, p_revision: revision });
    expect(await kinds(owner, id)).toContain("order_approved");
    expect(await kinds(rider, id)).toContain("order_approved");

    const before = await feed(customer);
    expect(before.unread).toBeGreaterThan(0);
    // Another person cannot mark it read.
    await ok(dispatcher, "mark_notifications_read", { p_id: before.items[0].id });
    expect((await feed(customer)).unread).toBe(before.unread);
    await ok(customer, "mark_notifications_read", { p_id: before.items[0].id });
    expect((await feed(customer)).unread).toBe(before.unread - 1);
    await ok(customer, "mark_notifications_read");
    expect((await feed(customer)).unread).toBe(0);
    await refused(undefined, "my_notifications", {}, "not_allowed");
  });
});

describe("security", () => {
  it("limits unfinished orders for one account", async () => {
    await runInDurableObject(db(), (_: unknown, state: DurableObjectState) => {
      state.storage.sql.exec("update time_slots set capacity = 1000");
    });
    let code: string | undefined;
    for (let i = 0; i < 21 && !code; i++) code = (await book()).reply.error?.code;
    expect(code).toBe("too_many_orders");
  });

  it("refuses test mode from a public address", async () => {
    const reply = await SELF.fetch("https://laundry.example.com/dev/seed", { method: "POST" });
    expect(reply.status).toBe(403);
  });

  it("does not say whether a number is registered before its code is proved", async () => {
    expect((await call("/auth/code", { phone: phone(102) }, customer)).error).toBeUndefined();
    expect((await call("/auth/verify", { phone: phone(102), code: "123456" }, customer)).error?.code).toBe("phone_taken");
  });

  it("sends safety headers", async () => {
    const reply = await SELF.fetch("http://api.test/rpc/catalogue", { method: "POST" });
    expect(reply.headers.get("X-Content-Type-Options")).toBe("nosniff");
  });
});
