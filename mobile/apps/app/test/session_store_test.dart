import 'package:core/core.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wash_app/session_store.dart';

void main() {
  const secure = FlutterSecureStorage();

  test('an earlier sign-in moves to secure storage', () async {
    FlutterSecureStorage.setMockInitialValues({});
    final old = MemoryStore({'session': 'saved', 'basket': 'kept'});
    final store = await SessionStore.open(old);
    expect(store.read('session'), 'saved');
    expect(await secure.read(key: 'session'), 'saved');
    expect(old.values, {'basket': 'kept'}, reason: 'no readable copy is left');
  });

  test('a secure sign-in wins over a leftover one', () async {
    FlutterSecureStorage.setMockInitialValues({'session': 'newer'});
    final old = MemoryStore({'session': 'older'});
    expect((await SessionStore.open(old)).read('session'), 'newer');
    expect(old.values, isEmpty);
  });

  test('signing out removes it', () async {
    FlutterSecureStorage.setMockInitialValues({});
    final store = await SessionStore.open(MemoryStore());
    await store.write('session', 'token');
    expect(await secure.read(key: 'session'), 'token');
    await store.write('session', null);
    expect(store.read('session'), isNull);
    expect(await secure.read(key: 'session'), isNull);
  });
}
