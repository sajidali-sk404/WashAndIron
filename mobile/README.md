# Wash and Iron mobile app

One Flutter app for everyone, in `apps/app`. The signed-in role decides what it shows. Rules are in `CLAUDE.md`.

| Account | What opens |
|---|---|
| Guest or customer | Home, basket, orders, account |
| Rider | Own pickups and deliveries |
| Laundry staff | Laundry floor |
| Dispatcher | Orders, dispatch |
| Branch manager | Orders, dispatch, floor, reports, for their branch |
| Owner | All of the above for every branch, plus prices, branches and staff |

Staff never see the basket or booking screens.

## Run on a phone or emulator

You need the Android SDK (install Android Studio). iPhone builds need a Mac with Xcode.

1. Start the backend: `npm start` in `cloudflare/`.
2. In `apps/app`, copy `env/dev.example.json` to `env/dev.json`.
3. Set `API_URL` for your device:

   | Device | Address |
   |---|---|
   | Android emulator | `http://10.0.2.2:8787` |
   | Android phone on USB | `http://127.0.0.1:8787`, after `adb reverse tcp:8787 tcp:8787` |
   | iPhone simulator | `http://127.0.0.1:8787` |

4. From `mobile/`, run `flutter pub get`. Then, in `apps/app`:

   ```
   flutter run --dart-define-from-file=env/dev.json
   ```

Local sign-in code: `123456`. Owner `0500000001`, branch manager `0500000002`, dispatcher `0500000003`, laundry `0500000004`, rider `0500000005`, customer `0500000101`.

Customers pay online on Moyasar's page, which the backend opens. See `cloudflare/README.md`. The second test rider, `0500000015`, works in the other branch.

## Test

From `mobile/`: `flutter analyze`. In each package: `flutter test`.

With the backend running, in `apps/app`:

```
flutter test --tags backend --run-skipped
```

It creates invented orders in the local database.

After changing a screen on purpose, update its pictures: `flutter test --update-goldens`. Pictures are made on Windows and can differ slightly on other systems.

## Before publishing

- Replace the default app icons with the client's logo.
- Add store signing. Release builds use debug keys for now (`android/app/build.gradle.kts`).
- Switch payments to the live Moyasar account, and connect push notifications (`PushService`).
- Run the app tests with `--dart-define=API_URL=...` pointing at a backend that uses `PAYMENT_PROVIDER=fake`.
- Test the camera, offline uploads and app restarts on real phones.
