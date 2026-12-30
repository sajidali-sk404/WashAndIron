// The database: one SQLite Durable Object. It runs one change at a time, and every
// change is a transaction, which replaces the row locks Postgres used.
import { DurableObject } from "cloudflare:workers";
import { activeJob, canViewItems, type Ctx, deny, Fail, fail, hasRole, now, type Row, Sql, worksIn } from "./core.ts";
import { checkCode, createCode, exchange, googleSignIn, limitSearch, signOut, whoIs } from "./auth.ts";
import type { Env } from "./env.ts";
import * as notifications from "./notifications.ts";
import { type PaymentProvider, paymentProvider } from "./providers/payment.ts";
import * as queries from "./queries.ts";
import * as accounts from "./rules/accounts.ts";
import * as catalogue from "./rules/catalogue.ts";
import * as orders from "./rules/orders.ts";
import { schema } from "./schema.ts";
import { databaseFiles } from "./files.ts";
import { seed } from "./seed.ts";
import * as server from "./server.ts";

type Handler = (c: Ctx, args: Row) => unknown;
const pick = (module: object, names: string): [string, Handler][] =>
  names.split(" ").map((n) => [n, (module as Record<string, Handler>)[n]]);

/** Everything a client may call by name. Nothing else is reachable. */
const reads = new Map<string, Handler>([
  ...pick(queries, "order_detail my_orders list_orders dispatch_board customers names_of staff_list staff_order_queue staff_order_detail report_summary rider_jobs"),
  ...pick(accounts, "my_profile my_addresses my_business zone_at available_slots"),
  ...pick(catalogue, "catalogue price_settings places"),
  ...pick(orders, "amount_due"),
  ...pick(notifications, "my_notifications"),
]);
const writes = new Map<string, Handler>([
  ...pick(orders, "book_order cancel_order confirm_order request_correction decide_issue issue_delivery_code file_complaint close_complaint assign_rider start_itemizing receive_bags send_out_for_delivery complete_delivery upsert_item remove_item register_item_photo submit_items report_issue register_issue_photo resolve_issue mark_received start_processing mark_ready request_invoice"),
  ...pick(accounts, "update_profile add_address remove_address save_business delete_account track_order create_staff update_staff"),
  ...pick(catalogue, "save_price_list publish_price_list save_setting"),
  ...pick(notifications, "mark_notifications_read"),
]);
const forGuests = new Set(["catalogue", "track_order"]);

export type Reply = { data: any } | { error: { code: string; detail: string } };

export class Laundry extends DurableObject<Env> {
  private db: Sql;

  constructor(state: DurableObjectState, env: Env) {
    super(state, env);
    state.storage.sql.exec(schema);
    this.db = new Sql(state.storage.sql);
    // On a developer computer or an online demo, an empty database gets the invented sample data by itself.
    if (env.SMS_PROVIDER === "fake" || env.SMS_PROVIDER === "demo") this.seed();
    const owner = env.OWNER_PHONE;
    if (owner) this.tx(() => server.ensureOwner(this.context(null), owner));
  }

  private tx<T>(run: () => T): T {
    return this.ctx.storage.transactionSync(run);
  }
  private context(token: string | null): Ctx {
    return { db: this.db, me: whoIs(this.db, token) };
  }
  private async answer(run: () => unknown): Promise<Reply> {
    try {
      return { data: (await run()) ?? null };
    } catch (error) {
      if (error instanceof Fail) return { error: { code: error.code, detail: error.detail } };
      // Triggers raise the same stable codes. Anything else stays private.
      const code = /(immutable_record|price_list_published|confirmation_required|item_on_hold)/.exec(String(error))?.[1];
      if (!code) console.error("internal_error", (error as Error)?.name);
      return { error: { code: code ?? "internal_error", detail: "" } };
    }
  }

  rpc(token: string | null, name: string, args: Row): Promise<Reply> {
    return this.answer(async () => {
      const handler = reads.get(name) ?? writes.get(name) ?? fail("not_found");
      const c = this.context(token);
      if (!c.me && !forGuests.has(name)) fail(token ? "signed_out" : "not_allowed");
      args = { ...args };
      // Whether the photo really is in storage is checked here, never taken from the client.
      if (name === "register_item_photo" || name === "register_issue_photo") args.uploaded = await this.uploaded(c, name, args);
      const since = now();
      const result = this.tx(() => handler(c, args));
      if (writes.has(name)) this.broadcast(since, args.p_order_id);
      return result;
    });
  }

  private async uploaded(c: Ctx, name: string, args: Row): Promise<boolean> {
    const issue = name === "register_issue_photo";
    const parent = this.db.one(`select order_id from ${issue ? "item_issues" : "order_items"} where id = ?`, issue ? args.p_issue_id : args.p_item_id);
    if (!parent) return false;
    const key = `${issue ? "issue" : "item"}-photos/${parent.order_id}/${issue ? args.p_issue_id : args.p_item_id}/${args.p_photo_id}.jpg`;
    return this.env.FILES ? !!(await this.env.FILES.head(key)) : databaseFiles.has(this.db, key);
  }

  // Sign-in --------------------------------------------------------------
  sendCode(token: string | null, phone: string, ip: string) {
    return this.answer(() => { this.tx(() => createCode(this.context(token), this.env, phone, ip)); });
  }
  async verifyCode(token: string | null, phone: string, code: string): Promise<Reply> {
    const reply = await this.answer(() => this.tx(() => checkCode(this.context(token), phone, code)));
    return "data" in reply && !(reply.data as Row).ok ? { error: { code: "bad_code", detail: "" } } : reply;
  }
  signOut(token: string) {
    return this.answer(() => this.tx(() => signOut(this.db, token)));
  }
  googleSignIn(sub: string, email: string, name: string | null, challenge: string) {
    return this.answer(() => this.tx(() => googleSignIn(this.db, sub, email, name, challenge)));
  }
  exchange(code: string, verifier: string) {
    return this.answer(() => this.tx(() => exchange(this.db, code, verifier)));
  }
  /** Signed-in people only, and not without end. */
  allowSearch(token: string | null) {
    return this.answer(() => this.tx(() => {
      const me = whoIs(this.db, token) ?? deny();
      limitSearch(this.db, me.id);
    }));
  }

  // Files ----------------------------------------------------------------

  /** May this person add this file? Mirrors the storage policies. */
  canUpload(token: string | null, bucket: string, path: string) {
    return this.answer(() => {
      const c = this.context(token);
      if (!c.me) deny();
      const [first, second] = path.split("/");
      if (bucket === "catalogue") {
        if (!hasRole(c, "owner")) deny();
        return true;
      }
      const order = this.db.one("select * from orders where id = ?", first) ?? deny();
      if (bucket === "item-photos") {
        const item = this.db.one("select 1 from order_items where id = ? and order_id = ?", second, first);
        const may = order.status === "itemizing" && ((order.capture_route === "door" && activeJob(c, first, "pickup"))
          || (order.capture_route === "laundry" && hasRole(c, "laundry_staff") && c.me!.branchId === order.branch_id));
        if (!item || !may) deny();
      } else {
        const issue = this.db.one("select 1 from item_issues where id = ? and order_id = ? and decision is null", second, first);
        if (!issue || !(activeJob(c, first, "pickup") || worksIn(c, order.branch_id, "branch_manager", "laundry_staff"))) deny();
      }
      return true;
    });
  }
  canRead(token: string | null, bucket: string, paths: string[]) {
    return this.answer(() => {
      const c = this.context(token);
      if (!c.me) deny();
      if (bucket !== "item-photos" && bucket !== "issue-photos") deny();
      return paths.filter((p) => canViewItems(c, p.split("/")[0]));
    });
  }

  // Payments -------------------------------------------------------------
  /** A hosted payment page for what is still owed on the caller's order. */
  startPayment(token: string | null, orderId: string, returnUrl: string) {
    return this.answer(async () => {
      const provider = paymentProvider(this.env) ?? fail("payment_failed");
      server.ownsOrder(this.context(token), orderId);
      // A page for an older amount may already be paid: record that first, otherwise close it.
      for (const old of server.outdatedInvoices(this.context(null), orderId)) {
        if (!(await this.collect(provider, old))) await provider.cancelInvoice(old.invoice_id).catch(() => {});
      }
      const payment = this.tx(() => server.startPayment(this.context(token), orderId));
      if (payment.url) return { url: payment.url };
      const invoice = await provider.createInvoice(payment.amount, payment.number, returnUrl, payment.paymentId);
      this.tx(() => this.db.run("insert into payment_invoices (payment_id, invoice_id, url) values (?, ?, ?) on conflict (payment_id) do nothing",
        payment.paymentId, invoice.id, invoice.url));
      // Two presses at once make two pages. Only the recorded one may take money.
      const kept = this.db.one("select invoice_id, url from payment_invoices where payment_id = ?", payment.paymentId)!;
      if (kept.invoice_id !== invoice.id) await provider.cancelInvoice(invoice.id).catch(() => {});
      return { url: kept.url as string };
    });
  }

  /** Asks the provider what was paid. A redirect back from the payment page is not proof. */
  checkPayment(token: string | null, orderId: string, asOwner: boolean) {
    return this.answer(async () => {
      if (asOwner) server.ownsOrder(this.context(token), orderId);
      const provider = paymentProvider(this.env) ?? fail("payment_failed");
      for (const open of server.openInvoices(this.context(null), orderId)) await this.collect(provider, open);
      return { paid: server.orderDue(this.context(null), orderId) === 0 };
    });
  }

  /** Records the money taken by one payment page. False while nobody has paid it. */
  private async collect(provider: PaymentProvider, open: { payment_id: string; invoice_id: string }) {
    const found = await provider.invoicePayment(open.invoice_id);
    if (!found) return false;
    this.tx(() => server.recordPayment(this.context(null), { ...found, paymentId: open.payment_id }, null));
    this.broadcast(new Date(Date.now() - 1000).toISOString());
    return true;
  }

  /** For the provider's webhook. */
  settle(providerPaymentId: string, eventId: string) {
    return this.answer(async () => {
      const provider = paymentProvider(this.env) ?? fail("payment_failed");
      const found = await provider.fetchPayment(providerPaymentId);
      const mapped = found.invoiceId
        ? this.db.one("select payment_id from payment_invoices where invoice_id = ?", found.invoiceId)?.payment_id : null;
      const paymentId = mapped ?? found.paymentId ?? fail("payment_mismatch");
      const status = this.tx(() => server.recordPayment(this.context(null), { ...found, paymentId }, eventId));
      this.broadcast(new Date(Date.now() - 1000).toISOString());
      return { status };
    });
  }

  // Scheduled work -------------------------------------------------------
  async processOutbox() {
    const c = this.context(null);
    const rows = this.tx(() => server.claimOutbox(c));
    let failed = 0;
    for (const row of rows) {
      let error: string | null = null;
      try {
        await server.dispatch(c, row, paymentProvider(this.env), (f) => this.tx(f));
      } catch (e) {
        error = e instanceof Fail ? e.code : "send_failed";
        failed++;
      }
      this.tx(() => server.completeOutbox(c, row, error));
    }
    return { processed: rows.length - failed, failed };
  }
  async retention() {
    const c = this.context(null);
    this.tx(() => notifications.purgeNotifications(c));
    const photos = server.expiredPhotos(c);
    // The file goes first; the row only after that.
    for (const photo of photos) {
      const key = `item-photos/${photo.storage_path}`;
      if (this.env.FILES) await this.env.FILES.delete(key);
      else databaseFiles.delete(this.db, key);
      this.tx(() => server.purgePhoto(c, photo.id));
    }
    return { deleted: photos.length };
  }

  /** Development only: the Worker refuses to call this unless SMS is fake. */
  seed() {
    return this.tx(() => seed(this.context(null)));
  }

  // Files, when there is no R2. The Worker checks who may before calling these.
  readFile(key: string) {
    return databaseFiles.get(this.db, key);
  }
  writeFile(key: string, body: Uint8Array) {
    return databaseFiles.put(this.db, key, body);
  }
  deleteFile(key: string) {
    databaseFiles.delete(this.db, key);
  }

  // Live updates ---------------------------------------------------------
  async fetch(request: Request): Promise<Response> {
    // Browsers cannot set headers on a WebSocket, so the token travels as a subprotocol, not in the address.
    const token = request.headers.get("Sec-WebSocket-Protocol")?.split(",")[1]?.trim() ?? null;
    const me = whoIs(this.db, token);
    if (!me || request.headers.get("Upgrade") !== "websocket") return new Response(null, { status: 401 });
    const { 0: client, 1: socket } = new WebSocketPair();
    this.ctx.acceptWebSocket(socket, [me.id]);
    socket.serializeAttachment({ token });
    return new Response(null, { status: 101, webSocket: client, headers: { "Sec-WebSocket-Protocol": "bearer" } });
  }

  /** Tells each open screen which order changed, only if that person may see it, or that they\n   * have a new notification. No details are sent. */
  private broadcast(since: string, orderId?: string) {
    const sockets = this.ctx.getWebSockets();
    if (!sockets.length) return;
    const changed = this.db.all("select * from orders where updated_at >= ? or id = ?", since, orderId ?? "");
    for (const socket of sockets) {
      const c = this.context((socket.deserializeAttachment() as { token: string }).token);
      if (!c.me) {
        socket.close(4001, "signed_out");
        continue;
      }
      let told = false;
      for (const o of changed) {
        const sees = o.customer_id === c.me.id || worksIn(c, o.branch_id, "branch_manager", "dispatcher", "laundry_staff")
          || !!this.db.one("select 1 from rider_jobs where order_id = ? and rider_id = ?", o.id, c.me.id);
        if (!sees) continue;
        told = true;
        socket.send(JSON.stringify({ type: "changed", order_id: o.id }));
      }
      if (!told && this.db.one("select 1 from notifications where user_id = ? and created_at >= ?", c.me.id, since)) {
        socket.send(JSON.stringify({ type: "notification" }));
      }
    }
  }
  webSocketMessage() {}
}
