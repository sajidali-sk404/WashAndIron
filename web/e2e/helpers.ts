/* eslint-disable @typescript-eslint/no-explicit-any -- test replies are whatever the backend returns */
import { type Browser, type Page, expect, test as base } from "@playwright/test";
import { readFileSync } from "node:fs";

const env = Object.fromEntries(readFileSync(".env.local", "utf8").split(/\r?\n/).filter((l) => l.includes("=")).map((l) => [l.slice(0, l.indexOf("=")), l.slice(l.indexOf("=") + 1)]));
export const apiUrl = process.env.NEXT_PUBLIC_API_URL ?? env.NEXT_PUBLIC_API_URL;
if (!/^http:\/\/(127\.0\.0\.1|localhost):/.test(apiUrl)) throw new Error("e2e runs against a local backend only");

/** Seeded test people. They sign in with 123456. */
export const people = {
  owner: "0500000001", manager: "0500000002", dispatcher: "0500000003", laundry: "0500000004", rider: "0500000005", customer: "0500000101",
};
/** Map pictures and place names never come from the internet in tests. */
export async function offlineMap(page: Page) {
  await page.route("https://tile.openstreetmap.org/**", (route) => route.fulfill({ contentType: "image/svg+xml", body: '<svg xmlns="http://www.w3.org/2000/svg" width="256" height="256"><rect width="256" height="256" fill="#e8eefc" stroke="#c5d2f2"/></svg>' }));
}

export type Person = keyof typeof people;
export const state = (person: Person) => `.auth/${person}.json`;
export const ref = (code: string) => `00000000-0000-4000-8000-0000000000${code}`;
export const id = (n: number) => `00000000-0000-4000-8000-${String(n).padStart(12, "0")}`;

/** A real small JPEG, made once in the browser. */
export async function photo(page: Page): Promise<{ name: string; mimeType: string; buffer: Buffer }> {
  const data = await page.evaluate(() => {
    const canvas = document.createElement("canvas");
    canvas.width = 900; canvas.height = 1200;
    const c = canvas.getContext("2d")!;
    c.fillStyle = "#dfe7ff"; c.fillRect(0, 0, 900, 1200);
    c.fillStyle = "#ffffff"; c.fillRect(200, 200, 500, 800);
    return canvas.toDataURL("image/jpeg", 0.8).split(",")[1];
  });
  return { name: "item.jpg", mimeType: "image/jpeg", buffer: Buffer.from(data, "base64") };
}

/** Waits for the page's code after every load. A click before that is lost, and a test clicks faster than people do. */
export function patient(page: Page): Page {
  // Every part, because the menu and the content become ready separately.
  const ready = () => page.waitForFunction(() => {
    const all = [...document.querySelectorAll("a, button, input, select, textarea")];
    return all.length > 0 && all.every((e) => Object.keys(e).some((k) => k.startsWith("__react")));
  });
  const { goto, reload } = page;
  page.goto = async (...args) => { const response = await goto.apply(page, args); await ready(); return response; };
  page.reload = async (...args) => { const response = await reload.apply(page, args); await ready(); return response; };
  return page;
}

export const test = base.extend({ page: async ({ page }, provide) => { await provide(patient(page)); } });

export async function as(browser: Browser, person: Person): Promise<Page> {
  const context = await browser.newContext({ storageState: state(person) });
  return patient(await context.newPage());
}

type Reply<T = any> = { data: T; error: { message: string } | null };

export async function post(path: string, body: unknown, token?: string): Promise<Reply> {
  const response = await fetch(`${apiUrl}${path}`, {
    method: "POST", body: JSON.stringify(body), headers: { "Content-Type": "application/json", ...(token ? { Authorization: `Bearer ${token}` } : {}) },
  });
  const reply = (await response.json()) as { data?: any; error?: { code: string } };
  return { data: reply.data, error: reply.error ? { message: reply.error.code } : null };
}

/** The rider works in the phone app, so tests act as the rider through the API. */
export const riderApi = () => api("+966500000005");

async function api(phone: string) {
  await rpc(post("/auth/code", { phone }));
  const { token } = await rpc(post("/auth/verify", { phone, code: "123456" }));
  return {
    rpc: (name: string, args: object = {}) => post(`/rpc/${name}`, args, token),
    upload: async (path: string, jpeg: Buffer) => (await fetch(`${apiUrl}/files/${path}`, {
      method: "PUT", body: new Uint8Array(jpeg), headers: { "Content-Type": "image/jpeg", Authorization: `Bearer ${token}` },
    })).status,
  };
}

/** One booked thobe for the test customer, so a test does not depend on the ones before it. */
export async function bookOne() {
  const customer = await api("+966500000101");
  const slots = await rpc(customer.rpc("available_slots", { p_zone_id: ref("c1") }));
  const menu = await rpc(customer.rpc("catalogue"));
  const slot = slots.at(-1);
  await rpc(customer.rpc("book_order", {
    p_order_id: crypto.randomUUID(), p_service_id: ref("d1"), p_items: [{ item_type_id: ref("e1"), quantity: 1 }], p_address_id: ref("a1"),
    p_slot_id: slot.slot_id, p_pickup_date: slot.pickup_date, p_pickup_time: slot.starts_at.slice(0, 5), p_price_list_id: menu.price_list.id,
  }));
}

export async function rpc<T = any>(call: PromiseLike<Reply<T>>): Promise<T> {
  const { data, error } = await call;
  if (error) throw new Error(error.message);
  return data;
}

export async function listAtDoor(rider: Awaited<ReturnType<typeof riderApi>>, order: string, jpeg: Buffer, types = ["e1", "e2"]) {
  await rpc(rider.rpc("start_itemizing", { p_order_id: order }));
  for (const type of types) {
    const item = crypto.randomUUID();
    const picture = crypto.randomUUID();
    await rpc(rider.rpc("upsert_item", { p_item_id: item, p_order_id: order, p_item_type_id: ref(type), p_conditions: type === "e2" ? ["stain"] : [] }));
    expect(await rider.upload(`item-photos/${order}/${item}/${picture}.jpg`, jpeg)).toBe(200);
    await rpc(rider.rpc("register_item_photo", { p_photo_id: picture, p_item_id: item }));
  }
  await rpc(rider.rpc("submit_items", { p_order_id: order }));
}

export async function noSidewaysScroll(page: Page, name: string) {
  const extra = await page.evaluate(() => document.documentElement.scrollWidth - document.documentElement.clientWidth);
  expect(extra, `${name} is wider than the screen`).toBeLessThanOrEqual(0);
}

/** Types the pickup day and time, inside the seeded pickup hours. */
export async function pickTime(page: Page, texts: { order: { date: string; time: string } }) {
  const day = new Date(Date.now() + 2 * 86_400_000).toISOString().slice(0, 10);
  await page.getByLabel(texts.order.date).fill(day);
  await page.getByLabel(texts.order.time).fill("18:30");
}
