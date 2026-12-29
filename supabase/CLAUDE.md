# Backend: Supabase

Postgres, Auth, Storage, Realtime and Edge Functions. This folder is the source of truth for data and rules. Read the root `CLAUDE.md` first.

## Commands

Run from the repository root. Docker must be running. These work without the Supabase CLI; see `README.md`.

```bash
npm start                      # add `-- --studio` for the dashboard
npm run db:reset               # local only: wipes, runs migrations, then seed.sql
npm run db:test                # pgTAP
npm run db:lint
npm run db:types               # writes web/lib/supabase/database.types.ts
npm run functions:reload       # after changing an Edge Function
npm run functions:test
npm run e2e                    # after db:reset
```

New migration: add `migrations/<UTC timestamp>_<name>.sql` with a later timestamp than the last one.

Before finishing: `db reset`, `test db` and `db lint` pass, types are regenerated, and clients still compile. Never run `db reset` or `db push` against a remote project without being asked.

## Structure

```
config.toml
local/                       Docker setup for development (based on Supabase self-hosting)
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
| Call another company (Moyasar, SMS, ZATCA, push, place search) | An Edge Function |
| Work that must happen after a change | An outbox row written in the same transaction, then sent by a scheduled function |

Never call an outside service from a trigger.

## Tables

`branches`, `zones`, `time_slots`, `profiles`, `organizations`, `staff_members`, `addresses`, `services`, `item_types`, `price_lists`, `price_list_entries`, `orders`, `bags`, `order_items`, `item_photos`, `item_issues`, `confirmations`, `order_events`, `rider_jobs`, `payments`, `refunds`, `invoices`, `complaints`, `audit_log`, `outbox`, `device_tokens`.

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
- `anon` may read only the active catalogue, current prices, services and zones. The one function it may call is `track_order`.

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
- **Photos:** every item needs a pickup photo before it goes to the customer, except one marked `count_only` for private clothing.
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

- A guest can read the catalogue and prices, and cannot book or read any order. `track_order` returns progress only, and stops guessing.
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
