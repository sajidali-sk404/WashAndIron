# Wash and Iron (غسيل وكوي)

Pickup-and-delivery laundry platform for one Saudi laundry company with several branches. Arabic and English.

Core promise: every item is photographed (private clothing may be counted without a photo), and nothing is cleaned until the customer approves the items, their condition and the price.

## Layout

| Path | What |
|---|---|
| `web/` | Next.js: public website, dashboard, laundry floor screen |
| `mobile/` | Flutter workspace: one app for customers, riders and staff |
| `cloudflare/` | The backend: Worker, database (SQLite Durable Object), files (R2). Read its `README.md` |
| `supabase/` | The former backend. Kept for reference until the owner removes it; clients no longer use it |
| `prototype/` | Clickable prototype. Reference for flow and look, not production code |
| `laundry-app-plan.md` | Product plan, Saudi requirements, decisions |

Each app folder has its own `CLAUDE.md`. Status: `supabase/`, `web/` and `mobile/` are built and tested locally. Nothing is applied to the hosted project or published. Moyasar is connected with test keys on this computer only; payment is online only, with no cash. Not connected yet: live Moyasar, SMS, push notifications, ZATCA, a Google sign-in client, and production servers for map pictures and place search. Update this line when that changes.

**Backend moved to Cloudflare on 2026-12-29, at the client's demand.** Where this file or a folder's `CLAUDE.md` names Supabase, Postgres or Row Level Security, the same rule now lives in `cloudflare/src/`. Nothing is deployed. Cloudflare cannot keep the data in Saudi Arabia, which conflicts with the plan under Privacy and security: confirm with the client before real customer data.

## Rules that must never break

1. **No cleaning without approval.** An order cannot reach `processing` without a confirmation of its current items and total. If items change before cleaning, the customer confirms again. For a problem found after approval, the customer's decision on that item is enough; the rest of the order stays approved.
2. **Pickup photos are evidence.** No role, including the owner, can edit or replace them. A retake adds a new version. Deletion happens only through the retention job.
3. **Catalogue images are not pickup photos.** Separate tables and separate storage buckets.
4. **Orders keep their prices.** An order uses the price list it was booked with. A price change affects new orders only.
5. **Only the owner** changes prices, the delivery fee and catalogue images. The database enforces it; hiding a button is not enough.
6. **Only the problem item stops.** A new stain, tear or missing item puts that item on hold, not the whole order. The order cannot be `ready` while an item is on hold.
7. **The backend decides.** Clients never set status, price, totals or payment state directly.
8. **Browse first, sign in to book.** Guests see prices and fill a basket without an account. Ask for sign-in only when they press Book order, and never lose the basket.

## Order flow

`capture_route` is chosen by the rider at the door.

- `door`: `booked > rider_assigned > itemizing > awaiting_confirmation > confirmed > received > processing > ready > out_for_delivery > delivered`
- `laundry` (large order, sealed bag): `booked > rider_assigned > received > itemizing > awaiting_confirmation > confirmed > processing > ready > out_for_delivery > delivered`

A correction request returns `awaiting_confirmation` to `itemizing`. `cancelled` is allowed only before pickup. Holds belong to items and refunds belong to payments, so neither is an order status.

Use these exact names in every codebase. The source of truth is the enum in `supabase/migrations/`.

## Roles

`customer`, `rider`, `laundry_staff`, `dispatcher`, `branch_manager`, `owner`. A visitor who is not signed in is a guest, not a role.

| Area | owner | branch_manager | dispatcher | laundry_staff | rider |
|---|---|---|---|---|---|
| Orders | change | own branch | own branch | own branch | own jobs |
| Pickup and delivery | change | own branch | own branch | none | own jobs |
| Item checks and cleaning | change | own branch | none | own branch | none |
| Customer details | change | own branch | own branch | none | own active jobs |
| Reports | view all | own branch | none | none | none |
| Prices, delivery fee, catalogue images | change | view | view | view | view |
| Staff accounts | change | none | none | none | none |

- "Change" never overrides the rules above: status, totals and photos still go through the backend.
- Riders photograph and list items for their own jobs during `itemizing`. Laundry staff do so for sealed bags.
- Laundry staff see the order number and items, not the customer's phone number or address. A rider loses access to customer details when the job ends.
- Customers see and act on their own orders only.
- Staff cannot register themselves. The owner creates the account and sets its role and branch. Removing a role takes effect on the next request.

## Guest basket and sign-in

1. The guest picks a service and items. The basket stays on the device, with no database row.
2. **Book order** asks for a mobile number and a one-time code, or Google. There is no password. New customers also give their name; known customers do not. After Google, the mobile number is still confirmed with a code, because the rider needs it.
3. The customer returns to the same basket, then chooses address and time, reviews and confirms.

A guest can track one order with its number and mobile number. That shows progress only: never a name, address, item, photo or price. Wrong guesses are limited.

The basket is an estimate. The server prices the booking from the current price list and shows any change before the customer confirms.

## Places and business customers

- **Address:** the customer sets a pin on the map (search, own location, or moving the map). The pin decides the area; the database refuses a pin outside every served area. The owner draws each area as a circle.
- **Place search** goes through the `places` Edge Function, only when the person presses Search or confirms the pin, never for each letter.
- **Business orders** have their own entry, basket and details (name, registration number, optional VAT number), up to 2,000 of each item instead of 200. One business for each account. Prices, approval and photo rules are the same as for everyone.
- The business details are copied onto the order at booking. Riders and dispatch see them; laundry staff do not.

## Shared conventions

- **Money:** whole halalas (`900` = 9.00 SAR). Never floating point. Prices include 15% VAT.
- **Time:** store UTC, show `Asia/Riyadh`.
- **Language:** Arabic is the default. Every user-facing string exists in Arabic and English in the same change. Database text shown to users has `_ar` and `_en` columns.
- **Layout:** design right-to-left first and use start/end, never left/right. Phone numbers, order numbers and codes stay left-to-right.
- **Digits:** accept both `0-9` and `٠-٩` in every input.
- **Phones:** store as `+9665XXXXXXXX`.
- **IDs:** UUIDs. The phone app creates item and photo IDs so offline uploads can be retried safely.

## Brand

Navy `#0D1B36`, blue `#2F54EB`, lime `#C8F169`, page `#F3F5FA`, error `#B92B19`. Headings Readex Pro, body IBM Plex Sans Arabic. Lime is a background for navy text, never text on white. Touch targets are at least 44 px.

## Privacy and security

- Customer data is personal data under Saudi law (PDPL). Production, including the web server, backups and logs, is planned for hosting in Saudi Arabia.
- Hosted development projects use invented data only.
- Never log names, phone numbers, addresses, photo links, tokens or delivery codes.
- Never commit secrets. Keep `.env.example` files current, with names only.

## Working here

- For a feature that crosses folders, build in this order: migration and tests, generated types, then clients.
- Add or update tests with every behaviour change. Run the checks in that folder's `CLAUDE.md` before saying work is done, and report failures plainly.
- Check the installed version's documentation before using a framework API. These frameworks changed recently.
- Ask before adding a paid service, changing a rule above, or running anything against production.

## Still open: ask, do not assume

- Riders: company staff or a licensed delivery company?
- Are large orders allowed to be photographed at the laundry? Until answered, support both routes.
- When exactly the ZATCA invoice is issued, for prepaid and pay-on-delivery orders (needs a tax adviser).
- How long pickup photos are kept.
- Business customers: special prices, monthly invoices, or several people on one business account? None of these exist yet.
- Which paid or self-hosted map and search servers to use for launch. The free ones are for development only, and send pin positions outside Saudi Arabia.
- The Google sign-in client is a demo one. Replace it with the client company's own before launch.
- The website on Cloudflare runs outside Saudi Arabia for some visitors and sees customer data. Confirm this is acceptable under PDPL before launch.
- Apple may require Sign in with Apple in the iPhone app because it offers Google. Decide before publishing.
- Digits shown in Arabic screens: `9` or `٩`. `9` is used for now, set in one place in `web/lib/format.ts` and in `mobile/packages/core`.

# Backend: Supabase

Postgres, Auth, Storage, Realtime and Edge Functions. This folder is the source of truth for data and rules. Read the root `CLAUDE.md` first.

## Commands

Run from the repository root. Docker must be running.

```bash
supabase start
supabase migration new <name>
supabase db reset              # local only: wipes, runs migrations, then seed.sql
supabase test new <name>
supabase test db               # pgTAP
supabase db lint
supabase gen types typescript --local > web/lib/supabase/database.types.ts
supabase functions serve
deno test supabase/functions
```

Before finishing: `db reset`, `test db` and `db lint` pass, types are regenerated, and clients still compile. Never run `db reset` or `db push` against a remote project without being asked.

## Structure

```
config.toml
migrations/                  never edit one that has been applied elsewhere; add a new one
seed.sql                     invented data and the starting price list
tests/                       pgTAP
functions/<name>/index.ts    Edge Functions
functions/_shared/
```

## Where code goes

| Need | Use |
|---|---|
| Read rows the user may see | The generated API with Row Level Security |
| Change order, item, price or payment state | A Postgres function (RPC), in one transaction |
| Call another company (Moyasar, SMS, ZATCA, push) | An Edge Function |
| Work that must happen after a change | An outbox row written in the same transaction, then sent by a scheduled function |

Never call an outside service from a trigger.

## Tables

`branches`, `zones`, `time_slots`, `profiles`, `staff_members`, `addresses`, `services`, `item_types`, `price_lists`, `price_list_entries`, `orders`, `bags`, `order_items`, `item_photos`, `item_issues`, `confirmations`, `order_events`, `rider_jobs`, `payments`, `refunds`, `invoices`, `complaints`, `audit_log`, `outbox`.

Names are `snake_case`, tables plural. Every table has `id uuid`, `created_at timestamptz`, and foreign keys with indexes. Money columns are integers ending in `_halalas`.

## Security

Every new table gets all of this in the same migration:

```sql
alter table public.addresses enable row level security;
revoke all on table public.addresses from anon, authenticated;
grant select, insert, update, delete on table public.addresses to authenticated;

create policy "customers read own addresses" on public.addresses
  for select to authenticated
  using (customer_id = (select auth.uid()));
create index on public.addresses (customer_id);
```

- Grant only what is needed. One policy per operation, always with `to`. No `for all`. An update policy also needs a select policy, and uses `with check`.
- Wrap calls as `(select auth.uid())` and index the columns that policies filter on.
- Read roles from `staff_members` through `private.has_role(...)`. Never use `user_metadata`, which users can edit.
- `security definer` helpers live in the `private` schema with `set search_path = ''` and full names. Revoke execute from `public`, then grant it only to the roles that need it.
- State-changing RPCs in `public` are thin `security invoker` functions that call a checked function in `private`. The private function verifies the caller's role, branch and assignment itself, because it bypasses Row Level Security.
- Views use `with (security_invoker = true)`.
- `anon` may read only the active catalogue, current prices, services and zones.

## Roles and guests

- `staff_members` holds `user_id`, `role`, `branch_id` and `active`. The owner has no branch; every other role requires one. Only the owner writes to it, every change goes to `audit_log`, and the last active owner cannot be removed.
- Signing up always creates a customer. Never accept a role from the client.
- Policies follow the access table in the root `CLAUDE.md`. Row Level Security filters rows, not columns, so laundry staff read orders through an RPC or view that leaves out name, phone and address.
- Guests use the `anon` role. Do not create anonymous users or basket rows. `book_order` is granted to `authenticated` only.
- Limit one-time codes by phone number and by network address, because every SMS costs money.

## Data rules to enforce here

- **Booking:** `book_order(...)` takes item types, quantities, service, address, slot and the `price_list_id` the customer saw. It ignores client prices. If a newer list is current, it returns a `price_changed` error so the client can show the new estimate.
- **Status:** one function changes order status. It locks the order row, checks the allowed step for its `capture_route`, and writes an `order_events` row.
- **Confirmations:** `orders.items_revision` goes up whenever items, photos, conditions or the total change during `itemizing`. `confirm_order(order_id, revision)` refuses an old revision and stores the exact items, photo versions and total.
- **Prices:** a published `price_list` cannot change. A new price means a new list with `effective_from`. An order stores its `price_list_id` at booking, and its delivery fee comes from that list. Only the owner can publish. Every service needs at least one priced item, and no entry means not offered.
- **Append-only:** `confirmations`, `order_events`, `audit_log`, and `item_photos` except by the retention job. Grant no update or delete to clients.
- **Issues:** `item_issues` holds only that item. The customer's decision is stored on the issue and does not cancel the order's confirmation. Reject `ready` while an issue is open. A returned item is removed from the total and creates a refund if it was paid.
- **Repeat safety:** requests that create something accept a client UUID. Sending the same request twice gives the same result, not a second row.
- **Delivery code:** store only a hash, limit attempts, and never return it to rider queries.

## Storage

| Bucket | Access | Path |
|---|---|---|
| `item-photos` | Private | `{order_id}/{item_id}/{photo_id}.jpg` |
| `issue-photos` | Private | `{order_id}/{issue_id}/{photo_id}.jpg` |
| `catalogue` | Public read, owner write | `{item_type_id}/{uuid}.webp` |

- Only the assigned rider, or laundry staff in that branch, can upload pickup photos, and only during `itemizing`. No overwrite and no client delete.
- Signed links last minutes, not days. Limit file type and size on the bucket.
- Delete files through the Storage API, not with SQL on `storage.objects`.

## Edge Functions

- Use `withSupabase` from `npm:@supabase/server@1` with the narrowest `auth` mode. User tokens need asymmetric signing keys.
- Exception: `send-sms-hook` does not use the SDK, because Auth allows a hook only 5 seconds including the cold start.
- Service calls and scheduled jobs: `verify_jwt = false` with `auth: 'secret'`.
- Provider webhooks: `verify_jwt = false` with `auth: 'none'`, then verify the provider's secret or signature before reading anything else. The function is then the only guard.
- The admin client bypasses Row Level Security. Check the caller and filter by ID every time.
- Validate input with Zod. Return errors as `{ code, message }` with a stable `code` that clients translate.

## Keys

Use publishable and secret keys. Legacy `anon` and `service_role` keys are being deprecated in early 2027. Send keys in the `apikey` header. Secret keys stay in server environments.

## Payments and invoices

- Charge after confirmation. The server calculates the amount. Never accept an amount from a client.
- A redirect or app callback is not proof of payment. Fetch the payment from Moyasar, then compare the amount, currency and order.
- Store each provider event ID as unique, because webhooks repeat and arrive out of order.
- ZATCA goes through a provider behind one interface. Issued invoices never change; corrections use credit notes.

## Tests

For every table and RPC, prove both the allowed and the refused case. Always cover:

- A guest can read the catalogue and prices, and cannot book or read any order.
- A new sign-up cannot give itself a staff role, and a removed staff member loses access at once.
- Laundry staff cannot read a customer's phone number or address.
- A customer cannot read another customer's order, photos or address.
- A rider cannot read an unassigned job, and laundry staff cannot read another branch.
- Every role except the owner is refused when publishing prices or changing catalogue images.
- Cleaning cannot start without a current confirmation.
- Existing orders keep their total after a price change.
- Confirming twice, or receiving the same webhook twice, changes nothing the second time.

## Hosting

Production is planned as self-hosted Supabase in Saudi Arabia. Do not depend on hosted-only features such as branching or managed backups. Backups go off the server, and a restore is tested before launch.
