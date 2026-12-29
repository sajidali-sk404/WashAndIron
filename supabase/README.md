# Wash and Iron backend

Rules are in the root `CLAUDE.md`. **Status:** complete and tested on this computer. Not applied to the hosted project.

**Known issue:** `send-sms-hook` can exceed Auth's 5-second limit on a cold start (2.5 to 5.3 s measured on a Windows development machine, self-hosted runtime). The first sign-in code after an idle period may fail. Check this on the production server before launch.

## Local setup

Runs with Docker, without the Supabase CLI (the CLI program is blocked on the current development computer, probably by its antivirus).

1. Start Docker Desktop, then `npm install` once.
2. Git-ignored local files, needed only on a new computer: `supabase/local/.env` (copy `.env.example`, run `sh utils/generate-keys.sh --update-env` and `sh utils/add-new-auth-keys.sh --update-env` inside `supabase/local`, set `SUPABASE_PUBLIC_URL=http://localhost:54321` and `API_EXTERNAL_URL=http://localhost:54321/auth/v1`, and add `TEST_HOOK_SECRET=v1,whsec_<base64 of 32 random bytes>`).
3. `npm start`. The first start creates the tables and sample data. Data is kept between starts.

| Command | Does |
|---|---|
| `npm start`, `npm stop`, `npm run status` | Start, stop, show addresses |
| `npm start -- --studio` | Also starts the Studio dashboard at `http://localhost:54321` |
| `npm run db:reset` | Erases the local database and loads it again |
| `npm run db:test`, `npm run db:lint`, `npm run db:types` | Database tests, lint, TypeScript types |
| `npm run functions:reload`, `npm run functions:test` | Load changed Edge Functions, test them |
| `npm run e2e` | End-to-end test. Run it on a freshly reset database |

`supabase/config.toml` keeps the project ready for the CLI on computers where it runs.

Seeded users sign in with their phone and code `123456` (local only): owner `+966500000001`, manager `…02`, dispatcher `…03`, laundry `…04`, rider `…05`, customer `+966500000101`.

## Calls by role

| Who | RPCs |
|---|---|
| Customer | `book_order`, `cancel_order`, `confirm_order`, `request_correction`, `decide_issue`, `issue_delivery_code`, `file_complaint`, `available_slots`, `delete_account` |
| Dispatcher | `assign_rider`, `cancel_order`, `send_out_for_delivery` |
| Rider | `start_itemizing`, `receive_bags`, `upsert_item`, `remove_item`, `register_item_photo`, `submit_items`, `report_issue`, `send_out_for_delivery`, `record_cash_payment`, `complete_delivery`, `amount_due` |
| Laundry staff | `staff_order_queue`, `staff_order_detail`, `mark_received`, `start_itemizing`, item calls, `start_processing`, `report_issue`, `resolve_issue`, `mark_ready` |
| Manager | staff calls in own branch, `request_invoice`, `record_cash_refund`, `close_complaint`, `report_summary` |
| Owner | everything above, `save_price_list`, `publish_price_list` |

Photos: upload to `item-photos/{order_id}/{item_id}/{photo_id}.jpg`, then call `register_item_photo`. Issue photos: `issue-photos/{order_id}/{issue_id}/{photo_id}.jpg`, then `register_issue_photo`.

`complete_delivery` returns `{ ok, code }` and does not raise, so wrong attempts are counted (5 allowed).

## Edge Functions

| Function | Body |
|---|---|
| `create-payment` | `{ payment_id, order_id }`. Send `payment_id` in the Moyasar payment metadata. |
| `verify-payment` | `{ payment_id, provider_payment_id }` |
| `staff-admin` | `{ action: "create", phone, full_name, role, branch_id }` or `{ action: "update", user_id, role?, branch_id?, active? }` |
| `moyasar-webhook`, `send-sms-hook` | called by the providers |
| `process-outbox`, `retention-job` | called by the scheduler with the secret key |

## Error codes

`not_allowed`, `not_found`, `invalid_status`, `invalid_input`, `invalid_items`, `price_changed`, `item_not_offered`, `service_unavailable`, `zone_unavailable`, `address_not_found`, `slot_unavailable`, `slot_full`, `profile_incomplete`, `stale_revision`, `confirmation_required`, `item_on_hold`, `no_items`, `photo_missing`, `already_decided`, `invalid_decision`, `invalid_rider`, `rider_required`, `nothing_due`, `payment_mismatch`, `price_list_published`, `service_without_price`, `last_owner`, `open_orders`, `immutable_record`, `already_staff`.

From `complete_delivery`: `payment_required`, `code_not_issued`, `too_many_attempts`, `wrong_code`.

## Choices to check

- An item can be counted without a photo (`count_only`) for private clothing. The customer sees and approves that.
- Deleting an account removes the name, phone number and addresses, and keeps orders, invoices and photos without them.
- Seed prices are the ones on the client's demo site.
- Cancelling is allowed while the items are still with the customer: before pickup, and at the door until the customer confirms.
- A problem reported on a `ready` order moves it back to `processing`.
- Payment does not gate cleaning. An order cannot be delivered unpaid.
- Invoices are issued only when a manager calls `request_invoice`, until the ZATCA timing is decided.
- Photos are never deleted until `private.app_settings` has `photo_retention_days`.
- SMS limit per number: 1 a minute, 5 an hour, 10 a day. Limits per network address come from Auth, because the SMS hook receives no IP.
- SMS, push and ZATCA have fake providers only. The Moyasar webhook format follows its docs but has not been tried against Moyasar.

## Hosted setup

Set function secrets (`SEND_SMS_HOOK_SECRET`, `SMS_PROVIDER`, `PUSH_PROVIDER`, `INVOICE_PROVIDER`, `PAYMENT_PROVIDER`, `MOYASAR_SECRET_KEY`, `MOYASAR_WEBHOOK_SECRET`, `PLACES_PROVIDER`, `PHOTON_URL`), enable phone sign-in and the Send SMS hook, use asymmetric signing keys, and add Vault secrets `project_url` and `secret_key` so the scheduled jobs run.

## Google sign-in

1. In Google Cloud, create an OAuth client of type **Web application**. Add this redirect address: `http://localhost:54321/auth/v1/callback`. For the hosted project use `https://<project>.supabase.co/auth/v1/callback`.
2. In `supabase/local/.env` set `GOOGLE_CLIENT_ID`. Then copy the client secret in Google Cloud and run `npm run google:secret`: it saves the secret from the clipboard in the right file and sets `GOOGLE_ENABLED=true`. Never commit it.
3. In `web/.env.local` set `GOOGLE_SIGN_IN=true`. For the customer app set `"GOOGLE_SIGN_IN": "true"` in `env/dev.json`.
4. Run `npm start` again, and restart the website.

## Updating an existing local database

`npm run db:reset` erases the local data. To keep it, run only the new migration:

```
docker exec -i supabase-db psql -U postgres -d postgres -1 -v ON_ERROR_STOP=1 < supabase/migrations/<new file>.sql
```

## Map search

The `places` function asks Photon, which searches OpenStreetMap. The public server allows only occasional use, so launch needs our own server (`PHOTON_URL`) or a paid provider. If search is down, customers can still move the map and type the address. `PLACES_PROVIDER=fake` is for tests.
