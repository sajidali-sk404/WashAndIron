// Each role gets its own part of the one app, and nothing of the others.
import 'dart:async';
import 'dart:typed_data';

import 'package:core/core.dart';
import 'package:core/testing.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wash_app/customer/app.dart';
import 'package:wash_app/customer/state.dart';
import 'package:wash_app/root.dart';
import 'package:wash_app/staff/app.dart';

class _EmptyStaff implements StaffRepository {
  @override
  Stream<void> changes() => const Stream.empty();
  @override
  Future<({List<DeskOrder> orders, bool more})> orders({
    OrderStatus? status,
    bool open = false,
    String search = '',
    int page = 0,
  }) async => (orders: <DeskOrder>[], more: false);
  @override
  Future<({List<DeskOrder> orders, List<Rider> riders})> board() async =>
      (orders: <DeskOrder>[], riders: <Rider>[]);
  @override
  Future<List<FloorEntry>> queue() async => [];
  @override
  Future<List<BranchReport>> report(String from, String to) async => [];
  @override
  Future<void> run(String action, Json params) async {}
  @override
  Future<void> upload(String path, Uint8List bytes, String type) async {}
  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

Future<FakeAuth> open(WidgetTester tester, StaffRole? role) async {
  tester.view
    ..physicalSize = const Size(400, 900) * 2
    ..devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  final auth = FakeAuth(userId: 'user-1', name: 'Test', role: role);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        authRepositoryProvider.overrideWithValue(auth),
        customerRepositoryProvider.overrideWithValue(FakeCustomer()),
        catalogueRepositoryProvider.overrideWithValue(FakeCatalogue()),
        staffRepositoryProvider.overrideWithValue(_EmptyStaff()),
        notificationRepositoryProvider.overrideWithValue(FakeNotifications()),
        localStoreProvider.overrideWithValue(MemoryStore({'language': 'en'})),
      ],
      child: const Root(),
    ),
  );
  await tester.pumpAndSettle();
  return auth;
}

List<String> tabs(WidgetTester tester) => [
  for (final d in tester.widgetList<NavigationDestination>(
    find.byType(NavigationDestination),
  ))
    d.label,
];

void main() {
  testWidgets('a customer gets the shop', (tester) async {
    await open(tester, null);
    expect(find.byType(CustomerApp), findsOneWidget);
    expect(tabs(tester), ['Home', 'Basket', 'Orders', 'Account']);
  });

  const staff = {
    StaffRole.owner: ['Orders', 'Dispatch', 'Laundry floor', 'Reports', 'More'],
    StaffRole.branchManager: [
      'Orders',
      'Dispatch',
      'Laundry floor',
      'Reports',
      'More',
    ],
    StaffRole.dispatcher: ['Orders', 'Dispatch', 'More'],
    StaffRole.laundryStaff: ['Laundry floor', 'More'],
  };
  for (final MapEntry(key: role, value: expected) in staff.entries) {
    testWidgets('${role.wire} goes straight to work, with no booking', (
      tester,
    ) async {
      await open(tester, role);
      expect(find.byType(StaffApp), findsOneWidget);
      expect(find.byType(CustomerApp), findsNothing);
      expect(tabs(tester), expected);
      await tester.tap(find.text('More').last);
      await tester.pumpAndSettle();
      expect(
        find.text('Branches and times'),
        role == StaffRole.owner ? findsOneWidget : findsNothing,
      );
      expect(
        find.text('Staff'),
        role == StaffRole.owner ? findsOneWidget : findsNothing,
      );
      expect(
        find.text('Customers'),
        role == StaffRole.laundryStaff ? findsNothing : findsOneWidget,
      );
    });
  }

  testWidgets('signing out of staff returns to the shop', (tester) async {
    final auth = await open(tester, StaffRole.owner);
    auth.become(null);
    await tester.pumpAndSettle();
    expect(find.byType(CustomerApp), findsOneWidget);
    expect(find.byType(StaffApp), findsNothing);
  });
}
