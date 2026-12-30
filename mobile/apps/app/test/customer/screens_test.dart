import 'package:core/core.dart';
import 'package:core/testing.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wash_app/customer/app.dart';
import 'package:wash_app/customer/features/map/map_picker.dart';
import 'package:wash_app/customer/state.dart';

late FakeAuth auth;
late FakeCustomer customer;
late MemoryStore store;
bool google = false;
GeoPoint? here;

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
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        authRepositoryProvider.overrideWithValue(auth),
        customerRepositoryProvider.overrideWithValue(customer),
        catalogueRepositoryProvider.overrideWithValue(FakeCatalogue()),
        photoRepositoryProvider.overrideWithValue(FakePhotos()),
        localStoreProvider.overrideWithValue(store),
        googleSignInProvider.overrideWithValue(google),
        mapTilesProvider.overrideWithValue(const SizedBox.shrink()),
        locatorProvider.overrideWithValue(
          () async => here ?? (throw const AppError('location_failed')),
        ),
      ],
      child: CustomerApp(initialLocation: path),
    ),
  );
  await tester.pumpAndSettle();
}

/// Scrolls the page until the text is on screen, then taps it.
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
  await tester.pumpAndSettle();
  await tester.tap(target.first);
  await tester.pumpAndSettle();
}

final awaiting = OrderDetail(
  order: testOrder(status: OrderStatus.awaitingConfirmation, subtotal: 2600),
  items: testItems,
  events: testEvents([
    OrderStatus.booked,
    OrderStatus.riderAssigned,
    OrderStatus.itemizing,
    OrderStatus.awaitingConfirmation,
  ]),
);

final onHold = OrderDetail(
  order: testOrder(status: OrderStatus.processing, subtotal: 2600),
  items: testItems,
  approved: true,
  issues: const [ItemIssue(id: 'x1', itemId: 'i2', kind: IssueKind.tear)],
  events: testEvents([
    OrderStatus.booked,
    OrderStatus.riderAssigned,
    OrderStatus.itemizing,
    OrderStatus.awaitingConfirmation,
    OrderStatus.confirmed,
    OrderStatus.received,
    OrderStatus.processing,
  ]),
);

final onTheWay = OrderDetail(
  order: testOrder(status: OrderStatus.outForDelivery, subtotal: 2600),
  items: testItems,
  approved: true,
);

void main() {
  setUpAll(loadFonts);
  setUp(() {
    auth = FakeAuth();
    customer = FakeCustomer();
    store = MemoryStore();
    google = false;
    here = null;
  });

  Future<void> signedIn(OrderDetail? detail) async {
    auth
      ..userId = 'user-1'
      ..name = 'عميل تجريبي';
    customer
      ..detail = detail
      ..list = [if (detail != null) detail.order];
  }

  const basket =
      '{"service":"svc-wash","items":{"type-thobe":2,"type-shirt":1},"order":null}';

  // Every main screen, both languages, on a small phone, also with large text.
  final screens = <String, (String, OrderDetail?, bool)>{
    'home': ('/', null, false),
    'home with an order': ('/', awaiting, true),
    'basket': ('/basket', null, false),
    'sign-in': ('/sign-in?next=book', null, false),
    'booking': ('/book', null, true),
    'new address': ('/address', null, true),
    'orders': ('/orders', awaiting, true),
    'order on hold': ('/order/order-1', onHold, true),
    'order with code': ('/order/order-1', onTheWay, true),
    'approval': ('/order/order-1/approve', awaiting, true),
    'account': ('/account', null, true),
    'guest account': ('/account', null, false),
    'guest orders': ('/orders', null, false),
    'business guest': ('/business', null, false),
    'business': ('/business', null, true),
  };
  for (final MapEntry(key: name, value: (path, detail, user))
      in screens.entries) {
    for (final language in ['ar', 'en']) {
      for (final scale in [1.0, 2.0]) {
        testWidgets('$name fits in $language at ${scale}x', (tester) async {
          store.values['basket'] = basket;
          if (user) await signedIn(detail);
          await open(tester, path, language: language, scale: scale);
          expect(tester.takeException(), isNull);
          // Walk down the page: overflow lower down must show too.
          final list = find.byType(ListView);
          for (var i = 0; i < 6 && list.evaluate().isNotEmpty; i++) {
            await tester.drag(list.first, const Offset(0, -500));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
          }
          expect(
            Directionality.of(tester.element(find.byType(Scaffold).first)),
            language == 'ar' ? TextDirection.rtl : TextDirection.ltr,
          );
        });
      }
    }
  }

  testWidgets('a guest books: basket, code, name, address, time, confirm', (
    tester,
  ) async {
    await open(tester, '/', language: 'en');
    await tapText(tester, 'Order a pickup');
    await tester.scrollUntilVisible(
      find.byTooltip('Add one Thobe'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byTooltip('Add one Thobe'));
    await tester.pumpAndSettle();
    expect(find.text('21 SAR'), findsWidgets);
    await tapText(tester, 'Book order');

    // Only now is an account needed, and the basket is still there.
    expect(find.text('Your basket is saved: 1 item'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '12');
    await tapText(tester, 'Send code');
    expect(
      find.text('Enter a Saudi mobile number starting with 05.'),
      findsOneWidget,
    );
    await tester.enterText(find.byType(TextField), '٠٥٠٠٠٠٠١٠٣');
    await tapText(tester, 'Send code');
    expect(auth.sentTo, '+966500000103');
    await tester.enterText(find.byType(TextField), '000000');
    await tapText(tester, 'Continue');
    expect(
      find.text('That code is not correct or has expired.'),
      findsOneWidget,
    );
    await tester.enterText(find.byType(TextField), '١٢٣٤٥٦');
    await tapText(tester, 'Continue');
    await tester.enterText(find.byType(TextField), 'Test Person');
    await tapText(tester, 'Create account');
    expect(auth.name, 'Test Person');

    await tapText(tester, 'المنزل');
    // The day and time are chosen by hand, inside the pickup hours.
    await tester.tap(find.byKey(const Key('pick-date')));
    await tester.pumpAndSettle();
    await tapText(tester, 'OK');
    await tester.tap(find.byKey(const Key('pick-time')));
    await tester.pumpAndSettle();
    await tapText(tester, 'OK');
    await tapText(tester, 'Continue');
    expect(find.text('Cash on delivery'), findsNothing);
    expect(find.text('Pay online'), findsOneWidget);
    await tapText(tester, 'Confirm booking');
    expect(customer.booked, hasLength(1));
  });

  testWidgets('a known customer is not asked for a name', (tester) async {
    auth.name = 'Known';
    store.values['basket'] = basket;
    await open(tester, '/sign-in?next=book', language: 'en');
    await tester.enterText(find.byType(TextField), '0500000103');
    await tapText(tester, 'Send code');
    await tester.enterText(find.byType(TextField), '123456');
    await tapText(tester, 'Continue');
    expect(find.text('Where should we pick up?'), findsOneWidget);
  });

  testWidgets('an address starts with a pin on the map', (tester) async {
    await signedIn(null);
    await open(tester, '/address', language: 'en');
    // Nothing is chosen for the person.
    await tapText(tester, 'Confirm this place');
    expect(find.text('Street'), findsNothing);

    await tapText(tester, 'Use my location');
    expect(find.textContaining('could not find your location'), findsOneWidget);
    // The message closes by itself and uncovers the button.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    here = const GeoPoint(21.5433, 39.1728);
    customer.pin = const PinInfo();
    await tapText(tester, 'Use my location');
    await tapText(tester, 'Confirm this place');
    expect(find.textContaining('do not collect from this place'), findsWidgets);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    customer.pin = const PinInfo(zoneId: 'zone-1', district: 'Olaya');
    await tester.scrollUntilVisible(
      find.byType(TextField),
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.enterText(find.byType(TextField), 'Olaya Towers');
    await tapText(tester, 'Search');
    await tapText(tester, 'Riyadh');
    await tapText(tester, 'Confirm this place');
    expect(find.text('Place on the map: Olaya'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Street'),
      'Invented Street 9',
    );
    await tapText(tester, 'Save address');
    final saved = customer.saved.first;
    expect((saved.zoneId, saved.district), ('zone-1', 'Olaya'));
    expect((saved.point!.latitude, saved.point!.longitude), (24.7, 46.69));
  });

  testWidgets('moving the map by hand moves the pin', (tester) async {
    await signedIn(null);
    await open(tester, '/address', language: 'en');
    await tester.timedDrag(
      find.byIcon(Icons.location_on_rounded),
      // Up and down too: the page around the map must not scroll instead.
      const Offset(0, -80),
      const Duration(milliseconds: 300),
      warnIfMissed: false,
    );
    await tester.pumpAndSettle();
    await tapText(tester, 'Confirm this place');
    expect(find.text('Place on the map: Olaya'), findsOneWidget);
  });

  testWidgets('a business order has its own basket and details', (
    tester,
  ) async {
    await signedIn(null);
    store.values['basket'] = basket;
    await open(tester, '/business', language: 'en');
    await tapText(tester, 'Start a business order');
    expect(find.text('Business order'), findsOneWidget);
    expect(find.text('29 SAR'), findsNothing);
    await tester.scrollUntilVisible(
      find.byTooltip('Type how many Thobe'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.byTooltip('Type how many Thobe'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Type how many Thobe'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '٥٠٠');
    await tapText(tester, 'Done');
    expect(find.text('4512 SAR'), findsWidgets);
    await tapText(tester, 'Book order');

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Business name'),
      'Test Hotel',
    );
    await tapText(tester, 'Save business details');
    expect(find.text('The registration number has 10 digits.'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(
        TextFormField,
        'Commercial registration or unified number',
      ),
      '1010000001',
    );
    await tapText(tester, 'Save business details');
    await tapText(tester, 'المنزل');
    await tester.tap(find.byKey(const Key('pick-date')));
    await tester.pumpAndSettle();
    await tapText(tester, 'OK');
    await tester.tap(find.byKey(const Key('pick-time')));
    await tester.pumpAndSettle();
    await tapText(tester, 'OK');
    await tapText(tester, 'Continue');
    await tapText(tester, 'Confirm booking');
    expect(customer.booked.single.businessId, 'org-1');
    // The personal basket is untouched.
    expect(store.read('basket'), basket);
  });

  testWidgets('a guest tracks an order with its number and phone', (
    tester,
  ) async {
    await open(tester, '/orders', language: 'en');
    await tester.enterText(find.byType(TextField).first, 'WI-١٠٠١');
    await tester.enterText(find.byType(TextField).last, '0500000101');
    await tapText(tester, 'Show my order');
    expect(customer.calls, ['track:1001:+966500000101']);
    expect(find.textContaining('No order matches'), findsOneWidget);
    customer.tracked = const TrackedOrder(
      number: 'WI-1001',
      status: OrderStatus.processing,
      pickupDate: '2026-12-31',
    );
    await tapText(tester, 'Show my order');
    expect(find.text('WI-1001'), findsWidgets);
  });

  testWidgets('Google sign-in still confirms a mobile number', (tester) async {
    google = true;
    auth.takenPhone = '+966500000101';
    store.values['basket'] = basket;
    await open(tester, '/sign-in?next=book', language: 'en');
    await tapText(tester, 'Continue with Google');
    expect(find.text('Add your mobile number'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '0500000101');
    await tapText(tester, 'Send code');
    expect(find.textContaining('already has an account'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '0500000103');
    await tapText(tester, 'Send code');
    await tester.enterText(find.byType(TextField), '123456');
    await tapText(tester, 'Continue');
    // Google's name is only a suggestion.
    expect(find.text('Google Name'), findsOneWidget);
    await tapText(tester, 'Create account');
    expect(auth.userId, 'google-1');
    expect(find.text('Where should we pick up?'), findsOneWidget);
  });

  testWidgets('Google is hidden until it is set up', (tester) async {
    await open(tester, '/sign-in', language: 'en');
    expect(find.text('Continue with Google'), findsNothing);
  });

  testWidgets('approval sends the revision on screen', (tester) async {
    await signedIn(awaiting);
    await open(tester, '/order/order-1/approve', language: 'en');
    expect(find.text('38 SAR'), findsWidgets);
    await tapText(tester, 'Confirm all items');
    expect(customer.calls, ['confirm:4']);
  });

  testWidgets('a changed list is shown again and not approved', (tester) async {
    await signedIn(awaiting);
    await open(tester, '/order/order-1/approve', language: 'en');
    customer
      ..confirmError = const AppError('stale_revision')
      ..detail = OrderDetail(
        order: testOrder(
          status: OrderStatus.awaitingConfirmation,
          revision: 6,
          subtotal: 900,
        ),
        items: [testItems.first],
      );
    await tapText(tester, 'Confirm all items');
    expect(
      find.text(
        'The list changed while you were looking. Please check it again.',
      ),
      findsOneWidget,
    );
    expect(find.text('21 SAR'), findsWidgets);
    customer
      ..confirmError = null
      ..calls.clear();
    await tapText(tester, 'Confirm all items');
    expect(customer.calls, ['confirm:6']);
  });

  testWidgets('a correction carries the note', (tester) async {
    await signedIn(awaiting);
    await open(tester, '/order/order-1/approve', language: 'en');
    await tapText(tester, 'Something is wrong');
    await tester.enterText(find.byType(TextField), 'One shirt is missing');
    await tester.pump();
    await tapText(tester, 'Ask for a correction');
    expect(customer.calls, ['correct:One shirt is missing']);
  });

  testWidgets('the customer decides about one item', (tester) async {
    await signedIn(onHold);
    await open(tester, '/order/order-1', language: 'en');
    await tapText(tester, 'Return it uncleaned');
    // Opening an unpaid order also asks whether it has been paid.
    expect(customer.calls, ['check', 'decide:x1:return']);
  });

  testWidgets('the delivery code is shown only on request', (tester) async {
    await signedIn(onTheWay);
    await open(tester, '/order/order-1', language: 'en');
    expect(find.text('204816'), findsNothing);
    await tapText(tester, 'Show delivery code');
    expect(find.text('204816'), findsOneWidget);
  });

  testWidgets('account deletion needs a second yes', (tester) async {
    await signedIn(null);
    await open(tester, '/account', language: 'en');
    await tapText(tester, 'Delete account');
    expect(auth.deleted, isFalse);
    await tester.tap(find.text('Delete account').last);
    await tester.pumpAndSettle();
    expect(auth.deleted, isTrue);
  });

  testWidgets('the language switch changes direction', (tester) async {
    await open(tester, '/account');
    await tapText(tester, 'English');
    expect(find.text('Account'), findsWidgets);
    expect(store.read('language'), 'en');
  });

  testWidgets('the home sections fit with large text and open', (tester) async {
    await open(tester, '/', scale: 1.6);
    Future<void> reach(Finder target) async {
      await tester.scrollUntilVisible(
        target,
        200,
        scrollable: find.byType(Scrollable).first,
        maxScrolls: 100,
      );
      await Scrollable.ensureVisible(tester.element(target), alignment: 0.5);
      await tester.pumpAndSettle();
    }

    await reach(find.text('بياناتك ومدفوعاتك في أمان'));
    final fee = find.text('كم رسوم التوصيل؟');
    await reach(fee);
    await tester.tap(fee);
    await tester.pumpAndSettle();
    expect(find.textContaining('لكل طلب'), findsOneWidget);
    final contact = find.widgetWithText(OutlinedButton, 'تواصل معنا');
    await reach(contact);
    await tester.tap(contact);
    await tester.pumpAndSettle();
    // No number is built in, so it says so.
    expect(find.textContaining('سيُضاف رقم التواصل'), findsOneWidget);
    await reach(find.text('من نحن'));
    await tester.tap(find.text('من نحن'));
    await tester.pumpAndSettle();
    expect(find.textContaining('مغسلة تأتي إليك'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  group('pictures', () {
    Future<void> picture(
      WidgetTester tester,
      String name,
      String path, {
      String language = 'ar',
    }) async {
      await open(tester, path, language: language, size: const Size(390, 844));
      await expectLater(
        find.byType(CustomerApp),
        matchesGoldenFile('goldens/$name.png'),
      );
    }

    testWidgets('home', (t) => picture(t, 'home_ar', '/'));
    testWidgets('basket', (t) {
      store.values['basket'] = basket;
      return picture(t, 'basket_ar', '/basket');
    });
    testWidgets('sign-in', (t) {
      store.values['basket'] = basket;
      return picture(t, 'sign_in_ar', '/sign-in?next=book');
    });
    testWidgets('map', (t) async {
      await signedIn(null);
      await picture(t, 'address_map_ar', '/address');
    });
    testWidgets('business', (t) => picture(t, 'business_ar', '/business'));
    testWidgets('approval', (t) async {
      await signedIn(awaiting);
      await picture(t, 'approval_ar', '/order/order-1/approve');
    });
    testWidgets('order on hold', (t) async {
      await signedIn(onHold);
      await picture(t, 'order_en', '/order/order-1', language: 'en');
    });
  });
}
