// Reads every staff screen's data from the LOCAL backend (`npm run dev` in
// cloudflare/), and checks what each role is refused:
//   flutter test --tags backend --run-skipped
@Tags(['backend'])
library;

import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';

const _url = String.fromEnvironment(
  'API_URL',
  defaultValue: 'http://127.0.0.1:8787',
);

void main() {
  setUpAll(() => ApiClient(_url).post('/dev/seed'));

  Future<ApiStaffRepository> signIn(String phone) async {
    final client = ApiClient(_url);
    final auth = ApiAuthRepository(client);
    await auth.sendCode(parseSaudiMobile(phone)!);
    await auth.verifyCode(parseSaudiMobile(phone)!, '123456');
    return ApiStaffRepository(client);
  }

  final refused = throwsA(
    isA<AppError>().having((e) => e.code, 'code', 'not_allowed'),
  );

  test('owner reads every area', () async {
    final owner = await signIn('0500000001');
    final list = await owner.orders(open: false);
    final board = await owner.board();
    expect(board.riders, isNotEmpty);
    for (final o in list.orders.take(5)) {
      final detail = await owner.order(o.order.id);
      expect(detail.detail.order.number, o.order.number);
    }
    for (final o in (await owner.queue()).take(5)) {
      expect((await owner.floorOrder(o.id)).number, o.number);
    }
    await owner.customers('');
    await owner.report('2026-01-01', '2027-12-31');
    final prices = await owner.priceSettings();
    expect(prices.current, isNotNull);
    expect(prices.items, isNotEmpty);
    final places = await owner.places();
    expect(places.areas, isNotEmpty);
    expect(places.slots, isNotEmpty);
    expect((await owner.team()).members, isNotEmpty);
  });

  test('a branch manager sees only their branch', () async {
    final owner = await signIn('0500000001');
    final manager = await signIn('0500000002');
    final mine = (await owner.team()).members
        .firstWhere((m) => m.phone == '+966500000002')
        .branchId;
    final orders = (await manager.orders(open: false)).orders;
    expect(orders.every((o) => o.branchId == mine), isTrue);
    expect(
      (await manager.board()).riders.every((r) => r.branchId == mine),
      isTrue,
    );
    expect(
      (await manager.report('2026-01-01', '2027-12-31')).length,
      lessThanOrEqualTo(1),
    );
    await expectLater(manager.places(), refused);
    await expectLater(manager.team(), refused);
  });

  test('dispatcher, laundry and rider are kept to their own work', () async {
    final dispatcher = await signIn('0500000003');
    await dispatcher.board();
    await expectLater(dispatcher.report('2026-01-01', '2026-12-31'), refused);
    final laundry = await signIn('0500000004');
    await laundry.queue();
    await laundry.priceSettings();
    await expectLater(laundry.board(), refused);
    await expectLater(laundry.customers(''), refused);
    final rider = await signIn('0500000005');
    await expectLater(rider.orders(), refused);
    await expectLater(rider.team(), refused);
  });
}
