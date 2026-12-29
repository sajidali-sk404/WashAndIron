# Wash and Iron mobile apps

Two Flutter apps in one workspace: `apps/customer` and `apps/rider`. Rules are in `CLAUDE.md`.

## Run on a phone or emulator

You need the Android SDK (install Android Studio). iPhone builds need a Mac with Xcode.

1. Start the backend from the project root: `npm start`. Copy the publishable key it prints.
2. In the app folder, copy `env/dev.example.json` to `env/dev.json` and paste the key.
3. Set `SUPABASE_URL` for your device:

   | Device | Address |
   |---|---|
   | Android emulator | `http://10.0.2.2:54321` |
   | Android phone on USB | `http://127.0.0.1:54321`, after `adb reverse tcp:54321 tcp:54321` |
   | iPhone simulator | `http://127.0.0.1:54321` |

4. From `mobile/`, run `flutter pub get`. Then, in `apps/customer` or `apps/rider`:

   ```
   flutter run --dart-define-from-file=env/dev.json
   ```

Local sign-in code: `123456`. Customer `0500000101`, rider `0500000005`.

`FAKE_PAYMENTS: "true"` in the customer app offers a test online payment. It is ignored in release builds.

## Test

From `mobile/`: `flutter analyze`. In each package: `flutter test`.

With the backend running, in `apps/rider`:

```
flutter test --tags backend --run-skipped
```

It creates invented orders in the local database.

After changing a screen on purpose, update its pictures: `flutter test --update-goldens`. Pictures are made on Windows and can differ slightly on other systems.

## Before publishing

- Replace the default app icons with the client's logo.
- Add store signing. Release builds use debug keys for now (`android/app/build.gradle.kts`).
- Connect a payment provider (`PaymentGateway`) and push notifications (`PushService`).
- Test the camera, offline uploads and app restarts on real phones.
