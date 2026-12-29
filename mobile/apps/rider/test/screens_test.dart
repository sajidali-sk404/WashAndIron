import 'dart:async';

import 'package:core/core.dart';
import 'package:core/testing.dart';
import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';
import 'package:rider/app.dart';
import 'package:rider/features/capture/database.dart';
import 'package:rider/state.dart';

import 'support/queue_fakes.dart';

late FakeAuth auth;
late FakeRider rider;
late FakeBackend backend;
late FakeFiles files;
late MemoryStore store;
final opened = <Uri>[];

final shot = img.encodeJpg(
  img.fill(
    img.Image(width: 40, height: 40),
    color: img.ColorRgb8(150, 170, 210),
  ),
);

Future<void> loadFonts() async {
  Future<ByteData> file(String name) =>
      rootBundle.load('packages/design/fonts/$name');
  await (FontLoader(
    'packages/design/ReadexPro',
  )..addFont(file('ReadexPro.ttf'))).load();
  await (FontLoader('packages/design/PlexArabic')
        ..addFont(file('IBMPlexSansArabic-Regular.ttf'))
        ..addFont(file('IBMPlexSansArabic-Medium.ttf'))
        ..addFont(file('IBMPlexSansArabic-Bold.ttf')))
      .load();
  await (FontLoader(
    'MaterialIcons',
  )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
}

class _FakeCamera extends StatefulWidget {
  const _FakeCamera(this.onReady);
  final ValueChanged<Future<Uint8List> Function()?> onReady;
  @override
  State<_FakeCamera> createState() => _FakeCameraState();
}

class _FakeCameraState extends State<_FakeCamera> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => widget.onReady(() async => shot),
    );
  }

  @override
  Widget build(BuildContext context) =>
      const ColoredBox(color: Color(0xFFDFE6F5), child: SizedBox.expand());
}

Future<void> settle(WidgetTester tester) async {
  // The database answers outside the fake clock.
  for (var i = 0; i < 4; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 15)),
    );
    await tester.pump(const Duration(milliseconds: 400));
  }
}

Future<void> open(
  WidgetTester tester,
  String path, {
  String language = 'ar',
  double scale = 1,
  Size size = const Size(360, 760),
}) async {
  tester.view
    ..physicalSize = size * 2
    ..devicePixelRatio = 2;
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  if (language == 'en') store.values['language'] = 'en';
  final db = RiderDatabase(
    DatabaseConnection(
      NativeDatabase.memory(),
      closeStreamsSynchronously: true,
    ),
  );
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        authRepositoryProvider.overrideWithValue(auth),
        riderRepositoryProvider.overrideWithValue(rider),
        captureBackendProvider.overrideWithValue(backend),
        catalogueRepositoryProvider.overrideWithValue(FakeCatalogue()),
        photoRepositoryProvider.overrideWithValue(FakePhotos()),
        localStoreProvider.overrideWithValue(store),
        databaseProvider.overrideWithValue(db),
        photoFilesProvider.overrideWithValue(files),
        cameraProvider.overrideWithValue(_FakeCamera.new),
        photoProcessorProvider.overrideWithValue((b) async => b),
        openerProvider.overrideWithValue((uri) async {
          opened.add(uri);
          return true;
        }),
      ],
      child: RiderApp(initialLocation: path),
    ),
  );
  addTearDown(() async {
    // Unmounting stops the queue and the timers before the database closes.
    await tester.pumpWidget(const SizedBox());
    unawaited(db.close());
    await tester.pump(const Duration(seconds: 1));
  });
  await settle(tester);
}

Future<void> tapText(WidgetTester tester, String text) async {
  final target = find.text(text);
  if (target.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      target,
      200,
      scrollable: find.byType(Scrollable).first,
    );
  }
  await tester.ensureVisible(target.first);
  await tester.pump();
  await tester.tap(target.first);
  await settle(tester);
}

RiderJob job(OrderStatus status, {JobKind kind = JobKind.pickup}) => RiderJob(
  id: 'j-${kind.wire}',
  kind: kind,
  order: testOrder(status: status, route: null),
  customerName: 'عميل تجريبي',
  customerPhone: '+966500000103',
);

OrderDetail detail(
  OrderStatus status, {
  CaptureRoute? route = CaptureRoute.door,
  List<OrderItem> items = const [],
  PaymentMethod method = PaymentMethod.cash,
  List<OrderEvent> events = const [],
}) => OrderDetail(
  order: testOrder(
    status: status,
    route: route,
    method: method,
    subtotal: 1700,
  ),
  items: items,
  events: events,
);

final correction = [
  OrderEvent(
    to: OrderStatus.itemizing,
    at: DateTime.utc(2026, 12, 29),
    note: 'ينقص قميص واحد',
  ),
];

void main() {
  setUpAll(loadFonts);
  setUp(() {
    auth = FakeAuth(userId: 'rider-1', role: StaffRole.rider);
    rider = FakeRider()
      ..list = [
        job(OrderStatus.riderAssigned),
        job(OrderStatus.outForDelivery, kind: JobKind.delivery),
      ];
    backend = FakeBackend();
    files = FakeFiles();
    store = MemoryStore();
    opened.clear();
  });

  final screens = <String, (String, OrderDetail?)>{
    'jobs': ('/', null),
    'route choice': (
      '/pickup/order-1',
      detail(OrderStatus.riderAssigned, route: null),
    ),
    'item list': (
      '/pickup/order-1',
      detail(OrderStatus.itemizing, items: testItems, events: correction),
    ),
    'camera': ('/pickup/order-1/capture', detail(OrderStatus.itemizing)),
    'waiting': (
      '/pickup/order-1',
      detail(OrderStatus.awaitingConfirmation, items: testItems),
    ),
    'delivery': ('/delivery/order-1', detail(OrderStatus.outForDelivery)),
    'paid delivery': (
      '/delivery/order-1',
      detail(OrderStatus.outForDelivery, method: PaymentMethod.online),
    ),
  };
  for (final MapEntry(key: name, value: (path, value)) in screens.entries) {
    for (final language in ['ar', 'en']) {
      for (final scale in [1.0, 2.0]) {
        testWidgets('$name fits in $language at ${scale}x', (tester) async {
          rider
            ..detail = value
            ..due = name == 'paid delivery' ? 0 : 2900;
          await open(tester, path, language: language, scale: scale);
          expect(tester.takeException(), isNull);
          final list = find.byType(ListView);
          for (var i = 0; i < 4 && list.evaluate().isNotEmpty; i++) {
            await tester.drag(list.first, const Offset(0, -500));
            await settle(tester);
            expect(tester.takeException(), isNull);
          }
        });
      }
    }
  }

  testWidgets('an account that is not a rider is refused', (tester) async {
    auth.role = StaffRole.laundryStaff;
    await open(tester, '/', language: 'en');
    expect(
      find.text('This account is not a rider account. Ask your manager.'),
      findsOneWidget,
    );
    expect(find.text('My jobs'), findsNothing);
    await tapText(tester, 'Sign out');
    expect(find.text('Rider sign-in'), findsOneWidget);
  });

  testWidgets('a known rider can open the app without signal', (tester) async {
    auth.roleError = const AppError('network');
    store.values['rider'] = 'rider-1';
    await open(tester, '/', language: 'en');
    expect(find.text('My jobs'), findsOneWidget);
  });

  testWidgets('call and map open outside the app', (tester) async {
    await open(tester, '/', language: 'en');
    await tapText(tester, 'Call');
    await tapText(tester, 'Map');
    expect(opened.first.toString(), 'tel:+966500000103');
    expect(opened.last.host, 'www.google.com');
  });

  testWidgets('a normal item takes three taps, then the camera is back', (
    tester,
  ) async {
    rider.detail = detail(OrderStatus.itemizing);
    await open(tester, '/pickup/order-1/capture', language: 'en');
    await tester.tap(find.byIcon(Icons.photo_camera_rounded)); // 1
    await settle(tester);
    await tester.tap(find.text('Thobe')); // 2
    await settle(tester);
    await tester.tap(find.text('Save item')); // 3
    await settle(tester);
    expect(backend.registered, hasLength(1));
    expect(find.text('Count, no photo · For private clothing'), findsOneWidget);
  });

  testWidgets('a counted item needs no photo', (tester) async {
    rider.detail = detail(OrderStatus.itemizing);
    await open(tester, '/pickup/order-1/capture', language: 'en');
    await tester.tap(find.text('Count, no photo · For private clothing'));
    await settle(tester);
    await tester.tap(find.text('Thobe'));
    await settle(tester);
    await tester.tap(find.text('Save item'));
    await settle(tester);
    expect(backend.calls, ['upsert']);
    expect(backend.items.values.single.countOnly, isTrue);
  });

  testWidgets('sending and signing out wait for the photos', (tester) async {
    backend.down = const AppError('network');
    rider.detail = detail(OrderStatus.itemizing, items: testItems);
    await open(tester, '/pickup/order-1/capture', language: 'en');
    await tester.tap(find.byIcon(Icons.photo_camera_rounded));
    await settle(tester);
    await tester.tap(find.text('Thobe'));
    await settle(tester);
    await tester.tap(find.text('Save item'));
    await settle(tester);
    await tester.pageBack();
    await settle(tester);
    expect(find.text('1 item waiting to upload'), findsOneWidget);
    await tapText(tester, 'Send to customer');
    expect(rider.calls, isEmpty);

    final container = ProviderScope.containerOf(
      tester.element(find.byType(RiderApp)),
    );
    Object? refused;
    unawaited(signOutSafely(container.read).onError((e, _) => refused = e));
    await settle(tester);
    expect(refused, isA<AppError>());
    expect(auth.userId, 'rider-1');

    backend.down = null;
    await tapText(tester, 'Try again');
    expect(find.text('1 item waiting to upload'), findsNothing);
    await tapText(tester, 'Send to customer');
    expect(rider.calls, ['submit']);
  });

  testWidgets('an open correction blocks sending until it is done', (
    tester,
  ) async {
    rider.detail = detail(
      OrderStatus.itemizing,
      items: testItems,
      events: correction,
    );
    await open(tester, '/pickup/order-1', language: 'en');
    expect(find.text('ينقص قميص واحد'), findsOneWidget);
    await tapText(tester, 'Send to customer');
    expect(rider.calls, isEmpty);
    await tapText(tester, 'I have fixed it');
    await tapText(tester, 'Send to customer');
    expect(rider.calls, ['submit']);
  });

  testWidgets('sealed bags need a number', (tester) async {
    rider.detail = detail(OrderStatus.riderAssigned, route: null);
    await open(tester, '/pickup/order-1', language: 'en');
    await tapText(tester, 'Large order: seal the bags');
    await tapText(tester, 'Receive the bags');
    expect(rider.calls, isEmpty);
    await tester.enterText(find.byType(TextField), 'S-١٢');
    await tapText(tester, 'Add seal');
    await tapText(tester, 'Receive the bags');
    expect(rider.calls, ['bags:S-12']);
  });

  testWidgets('cash first, then the code in Arabic digits', (tester) async {
    rider
      ..detail = detail(OrderStatus.outForDelivery)
      ..deliverErrors.add(const AppError('wrong_code'));
    await open(tester, '/delivery/order-1', language: 'en');
    expect(find.text('Collect 29 SAR in cash'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    await tapText(tester, 'I received the cash');
    await tester.enterText(find.byType(TextField), '٢٠٤٨١٦');
    await settle(tester);
    await tapText(tester, 'Complete delivery');
    expect(
      find.text('That code does not match. Ask the customer to read it again.'),
      findsOneWidget,
    );
    await tapText(tester, 'Complete delivery');
    expect(rider.calls, ['cash', 'deliver:٢٠٤٨١٦', 'deliver:٢٠٤٨١٦']);
    expect(find.text('My jobs'), findsOneWidget);
  });

  testWidgets('an unpaid online order asks for what is still owed', (
    tester,
  ) async {
    rider
      ..detail = detail(
        OrderStatus.outForDelivery,
        method: PaymentMethod.online,
      )
      ..due = 800;
    await open(tester, '/delivery/order-1', language: 'en');
    expect(find.text('Collect 8 SAR in cash'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('a paid order never asks for money', (tester) async {
    rider
      ..detail = detail(OrderStatus.outForDelivery)
      ..due = 0;
    await open(tester, '/delivery/order-1', language: 'en');
    expect(find.text('Already paid. Do not collect money.'), findsOneWidget);
    expect(find.text('I received the cash'), findsNothing);
  });

  testWidgets('cash recorded before a restart is not collected twice', (
    tester,
  ) async {
    rider
      ..detail = detail(OrderStatus.outForDelivery)
      ..cashError = const AppError('nothing_due');
    await open(tester, '/delivery/order-1', language: 'en');
    await tapText(tester, 'I received the cash');
    expect(find.text('Already paid. Do not collect money.'), findsOneWidget);
  });

  group('pictures', () {
    Future<void> picture(WidgetTester tester, String name, String path) async {
      await open(tester, path, size: const Size(390, 844));
      await expectLater(
        find.byType(RiderApp),
        matchesGoldenFile('goldens/$name.png'),
      );
    }

    testWidgets('jobs', (t) => picture(t, 'jobs_ar', '/'));
    testWidgets('item list', (t) {
      rider.detail = detail(
        OrderStatus.itemizing,
        items: testItems,
        events: correction,
      );
      return picture(t, 'items_ar', '/pickup/order-1');
    });
    testWidgets('item form', (t) async {
      rider.detail = detail(OrderStatus.itemizing);
      await open(t, '/pickup/order-1/capture', size: const Size(390, 844));
      await t.tap(find.byIcon(Icons.photo_camera_rounded));
      await settle(t);
      await t.tap(find.text('قميص'));
      await settle(t);
      await expectLater(
        find.byType(RiderApp),
        matchesGoldenFile('goldens/form_ar.png'),
      );
    });
    testWidgets('delivery', (t) {
      rider.detail = detail(OrderStatus.outForDelivery);
      return picture(t, 'delivery_ar', '/delivery/order-1');
    });
  });
}
