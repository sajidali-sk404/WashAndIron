import 'package:core/core.dart';
import 'package:design/design.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'customer/state.dart';
import 'notifications/alerts.dart';
import 'root.dart';
import 'session_store.dart';

const _url = String.fromEnvironment('API_URL');
const _google = bool.fromEnvironment('GOOGLE_SIGN_IN');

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
  if (_url.isEmpty) {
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
  final preferences = _Preferences(store);
  final session = await SessionStore.open(preferences);
  final alerts = await LocalAlerts.open();
  runApp(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        localStoreProvider.overrideWithValue(preferences),
        apiProvider.overrideWithValue(ApiClient(_url, store: session)),
        googleSignInProvider.overrideWithValue(_google),
        alertsProvider.overrideWithValue(alerts),
      ],
      child: const Root(),
    ),
  );
}
