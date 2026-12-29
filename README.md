# Wash and Iron (غسيل وكوي)

Laundry pickup and delivery: backend, website with staff dashboard, and two phone apps.

## Start it on this computer

1. Open Docker Desktop.
2. In this folder: `npm start`. This starts the backend.
3. In `web`: `pnpm install` once, then `pnpm dev`. Open http://localhost:3000.
4. Phone apps: see `mobile/README.md`.

`npm stop` stops the backend and keeps the data.

`web/.env.local` is needed once per computer: copy `web/.env.example` and fill it with the two values from `npm run status`.

## Test accounts (local only, code 123456)

| Role | Mobile | Opens |
|---|---|---|
| Owner | 0500000001 | Dashboard, prices, staff |
| Branch manager | 0500000002 | Dashboard of the Olaya branch |
| Dispatcher | 0500000003 | Orders and rider assignment |
| Laundry staff | 0500000004 | Laundry floor |
| Rider | 0500000005 | Rider app |
| Customer | 0500000101 | Website and customer app |

## More

- Rules for the project: `CLAUDE.md`, and one in each folder.
- Backend commands and functions: `supabase/README.md`.
- Product plan: `laundry-app-plan.md`.
