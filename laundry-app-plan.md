# Laundry App for Saudi Arabia: Research and Build Plan

Prepared 29 December 2026. Stack: Supabase, Next.js, Flutter. Languages: Arabic and English.

## 1. Recommendation

**Decided:** this is for one laundry company, with multi-branch support. Build it as a pickup-and-delivery platform. Its main selling point is **photo proof**: the rider photographs every item at pickup, and the customer confirms the photos, item list and price before cleaning starts.

Copy the proven parts from the market leaders:

| Take this | From |
|---|---|
| Item tracking, barcodes, driver app, branch and plant operations | CleanCloud |
| Item inventory and asking permission before risky cleaning | Rinse |
| Simple colour-coded bags by service, fast pickup | Washmen |
| Arabic-first design, simple PIN login for workers | Naqaa |

A marketplace of many laundries is out of scope, so there is no vendor onboarding, payouts or commissions.

## 2. What exists today

This covers the leading and most relevant products, not every laundry product in the world. Features come mostly from vendors' own pages and store listings; none of the products was tested.

### Business software

| Product | Strong points | Gap for this project |
|---|---|---|
| [CleanCloud](https://cleancloudapp.com/features) | Garment photos, barcodes, driver apps, routes, subscriptions, multi-store, ZATCA sync, signed release forms | No step described where customers approve each item's photo |
| [Naqaa](https://naqaa-marketing.pages.dev/en) (Saudi) | Arabic-first, bilingual receipts, branches, worker app; 200 SAR/month | No garment photos, driver app or barcodes mentioned; only the Phase 1 QR code is mentioned for ZATCA |
| [SMRT](https://www.softwareadvice.com/dry-cleaning/) | Full order lifecycle, routes, multi-location; listed from $75/month | Saudi support not checked |
| [Geelus](https://www.capterra.com/compare/130695-133390/Geelus-vs-CleanCloud) | Low cost, highly rated | Saudi support not checked |
| [Quick Dry Cleaning](https://www.trustradius.com/compare-products/quick-dry-cleaning-software) | Tiered plans, listed from $49/month | Customer and driver apps not confirmed |

### Customer apps

| Product | What to learn |
|---|---|
| [Washmen](https://apps.apple.com/ae/app/washmen/id1037965236) (UAE) | Rated 4.6 from about 5,500 ratings. Reviews shown include complaints about lost items, mixed laundry and wrong cleaning |
| [Rinse](https://www.rinse.com/faqs/) (US) | Its FAQ describes photographing items before dry cleaning, emailing an item list, and getting permission for risky items |
| [Laundryheap](https://www.laundryheap.com/en-sa/jeddah) | Already serves Saudi cities; sells 24-hour delivery |
| [CleanLine](https://apps.apple.com/us/app/cleanline/id1095259220), [Washlee](https://apps.apple.com/us/app/id1526802483), [Soapss](https://apps.apple.com/us/app/id6738695850) | Local competitors for pickup and delivery |

**The opening:** complaints centre on loss, damage and surprise charges. I found no product that clearly describes customer confirmation of every photographed item at pickup. Treat that as a promising gap, not proof that nobody does it.

## 3. The core flow: photo and confirmation

1. **Customer books**: address on map, time slot, service type, notes.
2. **Rider arrives**: scans the bag QR code, which links the bag to the order.
3. **Rider photographs each item**: picks the type (thobe, abaya, shirt), marks stains or damage, app shows the running total.
4. **Customer confirms**: photos, count, condition and price appear live on the customer's phone. They tap **Confirm** or **Fix an item**.
5. **Bag is sealed**: the seal number is photographed and saved.
6. **Laundry checks again**: staff open the bag, compare with the photos and tag each item.
7. **If something differs**: only that item is paused. The customer gets a new photo and approves or rejects it.
8. **Clean, iron, quality check, pack**: each item is scanned at every stage.
9. **Delivery**: the customer checks the items and gives a delivery code.

Rules that make the proof trustworthy:

- Confirmed photos cannot be edited or deleted by riders or staff. Corrections create a new version.
- Each photo stores time, rider, order and location.
- Photos are taken with the in-app camera only, with no gallery upload.
- Photos save on the phone first and upload when the signal returns.
- Photos are private, opened through short-lived links, and deleted after an agreed period.

Cases to agree with the client:

- **Customer not home**: collect a sealed bag; photograph items at the laundry; the customer confirms remotely.
- **No answer**: send reminders, then hold the order. Never clean without confirmation.
- **Large orders**: photographing 40 items at the door is slow. Test this with real riders early. The sealed-bag route is the fallback.
- **Private clothing**: let customers mark items as "count only, no photo".

## 4. Applications

| App | Users | Technology |
|---|---|---|
| Customer app | Customers | Flutter, Android and iOS |
| Rider app | Riders | Flutter, Android first |
| Operations dashboard | Admin, branch, dispatcher, support | Next.js |
| Laundry floor screen | Workers | Next.js on tablet with barcode scanner |
| Website | Public | Next.js, Arabic and English |

Keep both Flutter apps in one repository with shared packages for design, translations and data models.

### First release

- **Customer:** phone OTP login, addresses, booking, item confirmation, payment, live status, reorder, invoices, complaints linked to an item.
- **Rider:** job list, navigation, bag scan, item camera, offline mode, delivery code, cash record.
- **Laundry:** receiving check, tagging, stage scanning, quality check, issue reporting.
- **Admin:** orders, dispatch, prices, zones, time slots, staff roles, refunds, reports.

### Later

Subscriptions, loyalty, wallet, route optimisation, corporate accounts, AI item recognition.

## 5. UI/UX direction

- **Design Arabic first**, then mirror to English. This exposes layout problems early.
- **Full right-to-left support**: mirror navigation, arrows and progress bars; do not mirror phone numbers or logos.
- **Local items and words**: thobe, shemagh, abaya and bisht, with clear icons and native-written Arabic.
- **Book in three steps**: address, time, service. Repeat an order in one tap.
- **Honest pricing**: show an estimate at booking and a final price at confirmation. No charge changes without approval.
- **Rider screens**: large buttons, one action per screen, usable with one hand and in sunlight. Offer Urdu and Bengali later if riders need them.
- **Status with evidence**: show each item's photo and stage, not only "in progress".
- **Accessible**: large text, strong contrast, labels as well as colours.

Build a clickable Arabic prototype of booking, rider camera and confirmation, then test it with about five customers and three riders **before coding**.

## 6. Technical design

**Supabase:** Postgres, Auth, Storage, Realtime and Edge Functions.

Main tables:

- `branches`, `zones`, `time_slots`, `profiles`, `staff_members`
- `customers`, `addresses`, `services`, `item_types`, `price_lists`, `price_list_entries`
- `orders`, `bags`, `order_items`, `item_photos`, `item_issues`, `confirmations`
- `order_events`, `rider_jobs`, `payments`, `invoices`, `refunds`, `complaints`

Order status:

The exact statuses for both photo routes are in `CLAUDE.md`. Holds belong to items and refunds belong to payments.

Key rules:

- Row Level Security on every table. Customers see only their orders; riders see only assigned jobs.
- Status, price and payment change only through server functions, never directly from an app.
- `order_events` and `confirmations` are append-only, so disputes have a full history.
- A confirmation stores the exact items, photo versions and total that the customer saw.
- Money is stored in halalas as whole numbers. Text shown to customers has Arabic and English fields.
- Payment webhooks are verified and safe to receive twice.

**Flutter:** Riverpod, go_router, a local SQLite queue for offline photos, and image compression before upload.

**Payments:** Moyasar is my first choice. Its [Flutter SDK](https://pub.dev/packages/moyasar) covers cards, Apple Pay and STC Pay, and its [card payments](https://docs.moyasar.com/guides/card-payments/basic-integration) accept mada. Charge **after the customer confirms**, when the price is known. This avoids relying on card holds, which [must be captured within 14 days on mada](https://docs.moyasar.com/guides/payment-operations) and which I did not find documented for STC Pay. Get a written fee quote, and compare Tap and HyperPay.

## 7. Saudi requirements that affect the design

### Data hosting: decide this first

- Supabase Cloud has [no Middle East region](https://supabase.com/docs/guides/platform/regions), and a project's region cannot be changed later.
- Today the data law [allows transfers abroad with conditions](https://www.kslaw.com/insights/articles/international-personal-data-transfers-under-saudi-arabias-data-protection-law), including safeguards and a risk assessment. A [US government trade note](https://www.trade.gov/market-intelligence/saudi-arabia-ict-cross-border-data-transfer-rules-now-under-enforcement) reads it more strictly and says personal data must be stored in the Kingdom unless exempt.
- [Draft changes from October 2026](https://www.clydeco.com/es/insights/2026/10/sdaia-publishes-draft-amendments-to-the-pdpl) would require personal data to be stored inside the Kingdom. Consultation closed on 5 November 2026; I could not confirm whether they were adopted.

**Recommendation:** use Supabase Cloud for development with fake data only. Run production as [self-hosted Supabase](https://supabase.com/docs/guides/self-hosting) in a Saudi cloud region. [Oracle](https://www.oracle.com/sa/cloud/cloud-regions/riyadh/) has a Riyadh region, and [a regional tracker](https://vision2030.ai/sectors/technology/saudi-arabia-cloud-regions/) lists Google Cloud in Dammam.

The cost is real: self-hosting means your team manages backups, updates, security and uptime. Budget for a DevOps person. If the client prefers Supabase Cloud, get written legal advice first.

### Tax invoices (ZATCA)

- [Wave 25](https://kpmg.com/us/en/taxnewsflash/news/2026/07/saudi-arabia-e-invoicing-mandatory-for-taxpayers-with-revenue-above-sar-187500.html) covers businesses with VAT revenue above SAR 187,500 and has a deadline of **1 February 2027**.
- Consumer invoices need a QR code and must be [reported within 24 hours](https://docs.invopop.com/timelines/saudi-arabia).
- Use a Phase 2 e-invoicing provider through its API. Do not build the cryptographic signing yourself for the first release.

### Riders

- Delivery is regulated by the Transport General Authority. Reports say non-Saudi app drivers must work through [licensed light transport companies](https://gulfnews.com/world/gulf/saudi/saudi-arabia-new-rules-for-delivery-services-sector-take-effect-1.101979587), and that apps must verify drivers' faces.
- Its 2026 warning says [company-owned vehicles also need a licence](https://www.zawya.com/en/world/middle-east/saudi-tga-warns-of-penalizing-delivery-apps-that-ship-their-products-through-unlicensed-carriers-332227), or the company must contract a licensed carrier.
- I could not confirm how this applies to a laundry's own staff. The client should ask the authority before hiring riders.

This section is research, not legal advice.

## 8. Build order

| Phase | Work | Finished when |
|---|---|---|
| 0. Decisions | Client answers, hosting, legal and rider checks, payment and SMS accounts | Scope signed |
| 1. Design | Arabic and English prototype, design system, user tests | Customers and riders complete the flow without help |
| 2. Foundation | Database, security rules, login, translations, automated builds | Access tests pass for every role |
| 3. Core flow | Booking, rider camera, offline upload, confirmation | An order is confirmed after a lost connection, with no missing photos |
| 4. Laundry and delivery | Receiving, tagging, stages, issues, delivery code | Every item is traceable from door to door |
| 5. Money | Payments, refunds, ZATCA invoices, reports | Payments and invoices match in testing |
| 6. Pilot | One branch, one area, real orders | Targets below are met |
| 7. Launch | Store release, support, monitoring | Client approves expansion |

Payment, SMS sender, app store and ZATCA approvals depend on outside parties, so start them in Phase 0. I have not given calendar dates because they depend on team size and those approvals.

Suggested pilot targets, to agree with the client:

- 100% of items have a photo or a recorded exception
- At least 90% of orders are confirmed without a support call
- Fewer than 1% of orders have a loss or damage complaint
- App crash-free rate above 99.5%

## 9. Main risks

| Risk | Response |
|---|---|
| Photos make pickup too slow | Time it in Phase 1; use the sealed-bag route for large orders |
| Data law changes | Host production in Saudi Arabia from the start |
| Self-hosting fails | Daily off-server backups, tested restores, monitoring, named owner |
| Rider licensing delays launch | Contract a licensed carrier for the pilot |
| Scope grows | Keep marketplace, wallet and AI out of the first release |

## 10. Questions for the client

1. Must photos be taken at the customer's door, or can large orders be photographed at the laundry?
2. Will riders be employees or from a delivery company?
3. Is pricing per item, per kilogram, or both?
4. Which city and how many branches come first?
5. Is cash on delivery required?
6. Is the business VAT registered, and does it already use an invoicing or POS system?

## 11. Client's reference site (reviewed 29 December 2026)

Reference: [washandiron.org](https://washandiron.org/). Its order page says it is still in a trial period.

**Keep from it:** navy, blue and lime theme; Readex Pro and IBM Plex Sans Arabic fonts; Saudi tone of voice; item basket; three services (normal 24 hours, express 12 hours, iron only); 12 SAR delivery fee; bottom navigation; free rewash request.

**Improve on it:**

| Reference site | Our approach |
|---|---|
| Rider counts items at the door | Rider photographs every item and records its condition |
| Customer is told if the count differs | Customer sees estimate against count and approves before cleaning |
| Customer sends photos within 48 hours if something is damaged | Pickup photos already exist for both sides |
| Tracking is by order | Tracking is by item, and only a problem item stops |
| No English version found | Arabic and English |

**Confirmed:** the client owns the site, so the app uses its brand, "غسيل وكوي" (Wash and Iron).

**Decided: build fresh.** The site is only a demo with no real users, so there is nothing to migrate and its code is not needed.

- One new Supabase backend serves the website, both apps and the dashboard.
- The Next.js website replaces the demo on the same domain at launch, keeping its look.
- Until then, the demo stays as a style reference. Its order form asks for names, phone numbers and addresses, so delete any test entries and switch the form off before launch.

**Get from the client:** original logo and garment images, and access to the domain.

**Check the business details:** the site's terms name مؤسسة موارد مستمرة للمقاولات, a contracting establishment, as operator. Confirm that its commercial registration covers laundry and online sales, and that the same legal name is used for ZATCA, the payment provider and the app stores.

## 12. Admin settings

The owner changes these in the dashboard, without a developer or an app update:

| Setting | Notes |
|---|---|
| Prices | Per item and service. Empty means not offered |
| Item images | JPG, PNG or WebP, resized automatically |
| Items and services | Add, rename in Arabic and English, reorder, hide |
| Delivery fee, hours, pickup windows, areas | Used at booking |
| Home page banner and offers | Arabic and English |

Rules for the build:

- **Orders keep their prices.** Each order stores the prices and delivery fee from its booking. A change affects new orders only.
- **Catalogue images and pickup photos are separate.** Changing a thobe's catalogue image never changes a customer's pickup photos. Nobody, including the admin, can replace pickup photos.
- **Hide, do not delete,** so old orders and invoices still make sense.
- **Permissions (decided):** only the owner can change prices, the delivery fee and item images. Branch managers, dispatchers, laundry staff and riders can view the catalogue but not edit it. The database enforces this, not only the screen.
- **History:** record who changed a price, when, and the old and new values. A price can also be scheduled for a future date.
- **Apps read the catalogue from Supabase,** so changes appear without a store update.

## 13. Guest ordering and access

- **Guest ordering (decided):** customers browse, see prices and fill a basket without an account. Sign-in by mobile number and code comes only when they press Book order, and the basket is kept.
- **Role-based access (decided):** each staff member has their own account and one role. The full access table is in `CLAUDE.md`.
- **Staff accounts:** the owner creates them, chooses the role and branch, and can switch them off.
