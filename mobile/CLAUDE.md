# Mobile: Flutter

One app for customers, riders and staff, in a Dart workspace. Android and iOS. Read the root `CLAUDE.md` for business rules.

Stack: Flutter 3.50, Riverpod 3 with code generation, go_router, the Cloudflare backend over HTTP, Drift for offline storage. Material comes from `package:material_ui`, not `package:flutter/material.dart`, which is deprecated.

## Commands

Run from `mobile/` unless noted.

```bash
flutter pub get                        # resolves the whole workspace
dart run build_runner build            # inside an app, after changing @riverpod or Drift code
flutter gen-l10n                       # inside packages/l10n
dart format .
flutter analyze
flutter test                           # inside each app and packages/core
flutter test --tags backend --run-skipped  # inside apps/app, needs the local backend
flutter run --dart-define-from-file=env/dev.json   # inside an app
```

Before finishing: format, analyze with no issues, and tests pass in every package you touched.

## Structure

```
pubspec.yaml            workspace root
apps/app/               lib/root.dart picks the shell from the signed-in role
                        lib/customer/  lib/rider/  lib/staff/
packages/core/          models, repositories, backend access, errors, formats (`Fmt`)
                        lib/testing.dart holds the fakes for tests
packages/design/        theme, brand widgets, garment icons
packages/l10n/          app_ar.arb, app_en.arb
```

The root `pubspec.yaml` lists members under `workspace:`. Each member has `resolution: workspace`. There is one lockfile, at the root.

Each role gets its own shell (`CustomerApp`, `RiderApp`, `StaffApp`), so staff have no route to booking. `lib/staff/common.dart` (`Access`) mirrors `web/lib/auth/staff-pages.ts`; change both together. Pickup photos come only from the in-app camera. `image_picker` is for catalogue images alone.

## Architecture

- Direction: widget > Riverpod notifier > repository > Supabase or Drift. Widgets hold no business logic and never call Supabase.
- Use `Notifier` and `AsyncNotifier` with `@riverpod`. Do not use the legacy `StateNotifier`, `StateProvider` or `ChangeNotifierProvider`. The few providers in `packages/core` are written by hand, so that package needs no build step.
- The sign-in token is kept in secure storage (`apps/app/lib/session_store.dart`). Never put it in shared preferences.
- Models are immutable. Order status and roles are enums that match the database names. Handle unknown values without crashing, because the backend may be newer than the installed app.
- Repositories are interfaces so tests can use fakes.
- Convert Supabase errors to app errors in `packages/core`. Show translated messages, never raw exception text.
- After an `await` in a widget, check `context.mounted`.

## Supabase

- `Supabase.initialize(url: ..., publishableKey: ...)`. Not the legacy `anonKey`. Never put a secret key in an app.
- Order state changes only through the backend RPCs.
- Realtime keeps an open screen fresh. After reconnecting or resuming, fetch again, because events can be missed.
- Customer sign-in is phone and one-time code. Staff accounts are created by the owner; staff cannot sign themselves up. The rider screens refuse any account without an active `rider` role.

## Rider app: photos and offline work

This is the most important code in the project.

1. Open the in-app camera. There is no gallery option.
2. Compress to about 1600 px on the long side. Keep the capture time in our own record, and remove other image metadata.
3. Save the file and a Drift row in one step **before** showing success. Create the item and photo UUIDs here.
4. A queue uploads the file, then registers it with the backend. Retry with increasing delays. Every step must be safe to repeat.
5. Delete the local copy only after the backend confirms it.

- **Send to customer** stays disabled while any photo is waiting or any requested fix is open. Show how many are waiting.
- The queue survives a closed app, a restart and an expired session. Block sign-out while photos are waiting.
- "Count, no photo" is a normal choice for private clothing. It records an item without an image (`p_count_only`).
- Condition codes, shared with the web app: `stain`, `tear`, `missing_button`, `faded`, `worn`.
- The capture time travels as storage metadata (`captured_at`).
- Do not rely on background upload finishing. Resume when the app opens or the signal returns.

## Customer app

- Open on the home screen, never on a sign-in screen. Browsing and the basket work without an account. The basket is stored locally and survives sign-in and a closed app.
- **Book order** is the only step that forces sign-in. After the code, return to the basket, not to home. Orders and saved addresses offer sign-in when opened by a guest.
- Offer account deletion inside the app. Apple requires it when an app can create accounts.
- The approval screen shows each photo, condition, item price, delivery fee and total, and compares the customer's estimate with the count.
- Send the revision number the customer saw when confirming. If the backend says it changed, reload and ask again.
- A notification only opens the order. It never confirms anything, and its text contains no private details.
- `lib/notifications/`: the bell, the list and the sound. A new backend kind needs a line in `notificationText` and both `.arb` files. The sound is a local notification, so it works only while the app is running.

- The address starts with a pin on the map (`features/map/`). `MAP_TILES` changes the picture server. Search runs on a button press only.
- `orderKindProvider` switches the whole app between the personal and the business basket.
- Google sign-in opens the browser and returns to `com.washandiron.customer://sign-in`. Keep Flutter's own deep linking off, or the router takes the link.

## Language and layout

- `packages/l10n` uses `l10n.yaml` and writes real files. Import `package:l10n/...`. Do not use `package:flutter_gen` or `synthetic-package`, which were removed.
- `app_ar.arb` is the template. Use ICU plurals: Arabic has six forms.
- Use `EdgeInsetsDirectional`, `AlignmentDirectional`, `PositionedDirectional` and `TextAlign.start`.
- Take colours and text styles from the theme, not literals.
- Money, dates and digits go through `Fmt` in `packages/core`. It decides `9` or `٩` in one place.

## Rider usability

One main action per screen, large buttons at the bottom, readable in sunlight, usable with one hand. Capturing a normal item should take no more than three taps.

## Tests

- Unit tests for notifiers, repositories and money.
- Upload queue: no signal, app closed mid-upload, duplicate retry, expired session, full storage.
- Widget or golden tests for main screens in Arabic and English, at 360 px wide and with large text.
- Camera, notifications and Apple Pay need real devices. Say so when they were not tested.
