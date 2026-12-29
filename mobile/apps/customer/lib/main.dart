import 'package:core/core.dart';
import 'package:design/design.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'state.dart';

const _url = String.fromEnvironment('SUPABASE_URL');
const _key = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
const _google = bool.fromEnvironment('GOOGLE_SIGN_IN');
const _fakePayments = bool.fromEnvironment('FAKE_PAYMENTS');

class _Preferences implements LocalStore {
  _Preferences(this._store);
  final SharedPreferencesWithCache _store;
  @override
  String? read(String key) => _store.getString(key);
  @override
  Future<void> write(String key, String? value) =>
      value == null ? _store.remove(key) : _store.setString(key, value);
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (_url.isEmpty || _key.isEmpty) {
    runApp(
      BrandApp(
        language: 'ar',
        title: (l) => l.appName,
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(child: Text(context.tr.configMissing)),
          ),
        ),
      ),
    );
    return;
  }
  final store = await SharedPreferencesWithCache.create(
    cacheOptions: const SharedPreferencesWithCacheOptions(),
  );
  await Supabase.initialize(url: _url, publishableKey: _key);
  runApp(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        localStoreProvider.overrideWithValue(_Preferences(store)),
        googleSignInProvider.overrideWithValue(_google),
        // Test payments can never reach a release build.
        if (_fakePayments && !kReleaseMode)
          paymentGatewayProvider.overrideWithValue(const FakePaymentGateway()),
      ],
      child: const CustomerApp(),
    ),
  );
}
