# Backend on Cloudflare

One Worker (API, sign-in, files), one SQLite Durable Object (all data), R2 (photos and catalogue images). It replaces `supabase/`.

## On this computer

No Docker needed.

```
npm install
copy .dev.vars.example .dev.vars
npm run dev
```

It listens on http://localhost:8787. While `SMS_PROVIDER=fake`, an empty database gets the invented sample data by itself. Test accounts and code `123456` are the same as before.

`npm test` runs the rule tests, `npm run typecheck` the types.

## Payments

Customers pay online only, after approving the items; an order cannot go out for delivery unpaid. The rider takes no money.

## Notifications

`src/notifications.ts` writes a row for each person to tell, in the same transaction as the change. A row holds a kind and an order, never names or addresses; the app words it. `my_notifications` returns the newest 50 and the unread count, `mark_notifications_read` marks one or all. Rows are deleted after 90 days. There is no push provider yet, so a closed app hears nothing. The website does not show them yet.

The app and website ask `POST /payments/start`, which returns Moyasar's hosted payment page. Card numbers never reach our code, so the publishable key is not used. The backend then asks Moyasar what was paid (`/payments/check`, or the return from the payment page) before marking anything paid.

To try it with Moyasar test keys, set `PAYMENT_PROVIDER=moyasar` and `MOYASAR_SECRET_KEY` in `.dev.vars`, and pay with a test card from Moyasar's documentation. Moyasar's webhook cannot reach this computer.

## Abuse limits

- While `SMS_PROVIDER=fake` the API answers only to this computer, a local network address or a `.test` name.
- SMS codes, order tracking, delivery codes and map search are rate limited. One account can have 20 unfinished orders.

## Code

| File | What |
|---|---|
| `src/schema.ts` | Tables, and triggers that hold the rules whatever the code does |
| `src/rules/` | Orders, prices, accounts (the former Postgres functions) |
| `src/queries.ts` | What each role may read (the former Row Level Security) |
| `src/db.ts` | The Durable Object: every change is one transaction |
| `src/index.ts` | Routes, CORS, files, Google, outside services |

## Online demo

`SMS_PROVIDER=demo` lets people sign in online with no SMS service. The sample accounts exist, no message is sent, and the code is the secret `TEST_OTP` (6 digits, not `123456`). Anyone who learns it can sign in as any account, the owner included: invented data only, and switch to a real SMS provider before real customers. Guessing is limited to 200 code requests a day.

## Files without R2

With no `r2_buckets`, as in `wrangler.demo.jsonc` (`npm run deploy:demo`), photos and catalogue images are rows in the database: at most 1.9 MB each, and they share the database's space. Good for a demo; enable R2 before real customers. Files already stored do not move by themselves.

## Before going live

1. Enable R2 in the Cloudflare account and create the bucket `washandiron-files`.
2. Set secrets with `npx wrangler secret put`: `TOKEN_SECRET` (long random text), and for Google `GOOGLE_CLIENT_ID`, `GOOGLE_SECRET`.
3. Set `OWNER_PHONE` once, to create the first owner account.
4. For payments, set the secrets `MOYASAR_SECRET_KEY` and `MOYASAR_WEBHOOK_SECRET` (live key only here), set `PAYMENT_PROVIDER` to `moyasar`, and add `https://<api address>/webhooks/moyasar` as a webhook in Moyasar.
5. Add an SMS provider in `src/auth.ts`. With `SMS_PROVIDER=none` nobody can sign in by phone. Never deploy with `fake`; `demo` is for invented data only.
6. Set `WEB_ORIGINS` to the website's address, then `npm run deploy`.
7. For Google, add `https://<api address>/auth/google/callback` as a redirect address.
