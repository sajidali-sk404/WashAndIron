// Every staff screen with data from the LOCAL backend, in both languages, on a
// 360 px phone with large text. Run after the other backend tests, so there are
// orders:  flutter test --tags backend --run-skipped
@Tags(['backend'])
library;

import 'dart:io';

import 'package:core/core.dart';
import 'package:core/testing.dart';
import 'package:design/design.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wash_app/customer/features/map/map_picker.dart';
import 'package:wash_app/root.dart';

const _url = String.fromEnvironment(
  'API_URL',
  defaultValue: 'http://127.0.0.1:8787',
);

/// The real answers, fetched before the screen is built.
class _Recorded implements StaffRepository {
  late ({List<DeskOrder> orders, bool more}) list;
  late ({List<DeskOrder> orders, List<Rider> riders}) dispatch;
  final details = <String, DeskDetail>{};
  late List<FloorEntry> entries;
  final floor = <String, FloorOrder>{};
  late List<CustomerSummary> people;
  late List<BranchReport> sales;
  late PriceSettings prices;
  late PlacesSettings setup;
  late Team staff;
  late Catalogue menu;

  Future<void> load() async {
    final client = ApiClient(_url);
    await client.post('/dev/seed');
    final auth = ApiAuthRepository(client);
    await auth.sendCode('+966500000001');
    await auth.verifyCode('+966500000001', '123456');
    final api = ApiStaffRepository(client);
    list = await api.orders();
    dispatch = await api.board();
    for (final o in list.orders) {
      details[o.order.id] = await api.order(o.order.id);
    }
    entries = await api.queue();
    for (final e in entries) {
      floor[e.id] = await api.floorOrder(e.id);
    }
    people = await api.customers('');
    sales = await api.report('2026-01-01', '2027-12-31');
    prices = await api.priceSettings();
    setup = await api.places();
    staff = await api.team();
    menu = await ApiCatalogueRepository(client).load();
  }

  @override
  Stream<void> changes() => const Stream.empty();
  @override
  Future<({List<DeskOrder> orders, bool more})> orders({
    OrderStatus? status,
    bool open = false,
    String search = '',
    int page = 0,
  }) async => list;
  @override
  Future<({List<DeskOrder> orders, List<Rider> riders})> board() async =>
      dispatch;
  @override
  Future<DeskDetail> order(String id) async => details[id]!;
  @override
  Future<List<FloorEntry>> queue() async => entries;
  @override
  Future<FloorOrder> floorOrder(String id) async => floor[id]!;
  @override
  Future<List<CustomerSummary>> customers(String search) async => people;
  @override
  Future<List<BranchReport>> report(String from, String to) async => sales;
  @override
  Future<PriceSettings> priceSettings() async => prices;
  @override
  Future<PlacesSettings> places() async => setup;
  @override
  Future<Team> team() async => staff;
  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _Menu implements CatalogueRepository {
  _Menu(this.menu);
  final Catalogue menu;
  @override
  Future<Catalogue> load() async => menu;
}

void main() {
  final data = _Recorded();
  setUpAll(() async {
    HttpOverrides.global = null;
    await data.load();
  });

  /// Scrolls to the end, so overflow lower down shows too.
  Future<void> check(WidgetTester tester, String screen) async {
    await tester.pumpAndSettle();
    final list = find.byType(ListView);
    for (var i = 0; i < 12 && list.evaluate().isNotEmpty; i++) {
      await tester.drag(list.last, const Offset(0, -500));
      await tester.pumpAndSettle();
    }
    expect(tester.takeException(), isNull, reason: screen);
  }

  Future<void> back(WidgetTester tester) async {
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await tester.pumpAndSettle();
  }

  for (final language in ['ar', 'en']) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('staff screens fit in $language at ${scale}x', (
        tester,
      ) async {
        tester.view
          ..physicalSize = const Size(360, 760) * 2
          ..devicePixelRatio = 2;
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        await tester.pumpWidget(
          ProviderScope(
            retry: (_, _) => null,
            overrides: [
              authRepositoryProvider.overrideWithValue(
                FakeAuth(userId: 'u', name: 'T', role: StaffRole.owner),
              ),
              staffRepositoryProvider.overrideWithValue(data),
              catalogueRepositoryProvider.overrideWithValue(_Menu(data.menu)),
              photoRepositoryProvider.overrideWithValue(FakePhotos()),
              mapTilesProvider.overrideWithValue(const SizedBox.shrink()),
              localStoreProvider.overrideWithValue(
                MemoryStore({'language': language}),
              ),
            ],
            child: const Root(),
          ),
        );
        await tester.pumpAndSettle();
        Future<void> tab(int i) async {
          await tester.tap(find.byType(NavigationDestination).at(i));
          await tester.pumpAndSettle();
        }

        Future<bool> openFirst(Finder finder, String screen) async {
          // Lists are lazy: scroll until the row has been built.
          final list = find.byType(ListView);
          for (var i = 0; i < 30 && finder.evaluate().isEmpty; i++) {
            await tester.drag(list.last, const Offset(0, -200));
            await tester.pumpAndSettle();
          }
          if (finder.evaluate().isEmpty) return false;
          await tester.ensureVisible(finder.first);
          await tester.pumpAndSettle();
          await tester.tap(finder.first);
          await check(tester, screen);
          return true;
        }

        await tester.pumpAndSettle();
        final number = data.list.orders.first.order.number;
        expect(await openFirst(find.text(number), 'order detail'), isTrue);
        await back(tester);
        await check(tester, 'orders');
        await tab(1);
        await check(tester, 'dispatch');
        await tab(2);
        await check(tester, 'floor');
        await tab(0);
        await tab(2);
        // The first order in the queue that has a column on screen.
        final shown = find.byWidgetPredicate(
          (w) => w is Ltr && data.entries.any((e) => e.number == w.value),
        );
        expect(await openFirst(shown, 'floor order'), isTrue);
        await back(tester);
        await tab(3);
        await check(tester, 'reports');
        await tab(4);
        await check(tester, 'more');
        const entries = [
          Icons.people_alt_rounded,
          Icons.sell_rounded,
          Icons.map_rounded,
          Icons.badge_rounded,
        ];
        for (final icon in entries) {
          await tab(3);
          await tab(4);
          expect(await openFirst(find.byIcon(icon), '$icon'), isTrue);
          if (icon == Icons.badge_rounded) {
            await tester.tap(find.byType(FilledButton).last);
            await check(tester, 'new staff');
            await back(tester);
          }
          await back(tester);
        }
      });
    }
  }
}
