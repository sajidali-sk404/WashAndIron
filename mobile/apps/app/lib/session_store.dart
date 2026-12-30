import 'package:core/core.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// The sign-in token, kept in the Android Keystore or the iOS Keychain. It is
/// read once at start, because [LocalStore.read] answers at once.
class SessionStore implements LocalStore {
  SessionStore._(this._secure, this._values);
  final FlutterSecureStorage _secure;
  final Map<String, String> _values;

  static const _key = 'session';

  /// Moves a sign-in saved by an earlier version out of [old], so nobody has to
  /// sign in again.
  static Future<SessionStore> open(
    LocalStore old, {
    FlutterSecureStorage secure = const FlutterSecureStorage(
      // Never copied to another phone with a backup.
      iOptions: IOSOptions(
        accessibility: KeychainAccessibility.first_unlock_this_device,
      ),
    ),
  }) async {
    String? value;
    try {
      value = await secure.read(key: _key);
      final earlier = old.read(_key);
      if (earlier != null) {
        if (value == null) {
          await secure.write(key: _key, value: earlier);
          value = earlier;
        }
        await old.write(_key, null);
      }
    } on PlatformException {
      // The phone cannot open its secure storage: start signed out rather
      // than not start at all. An earlier sign-in stays for the next try.
    }
    return SessionStore._(secure, {_key: ?value});
  }

  @override
  String? read(String key) => _values[key];

  @override
  Future<void> write(String key, String? value) {
    if (value == null) {
      _values.remove(key);
      return _secure.delete(key: key);
    }
    _values[key] = value;
    return _secure.write(key: key, value: value);
  }
}
