/// Fakes for tests. App code never imports this file.
library;

import 'dart:async';

import 'core.dart';

const wash = 'svc-wash';
const express = 'svc-express';
const thobe = 'type-thobe';
const shirt = 'type-shirt';
const abaya = 'type-abaya';
const blanket = 'type-blanket';

const testCatalogue = Catalogue(
  services: [
    LaundryService(
      id: wash,
      name: LocalText('غسيل وكوي عادي', 'Wash and iron'),
      turnaroundHours: 24,
    ),
    LaundryService(
      id: express,
      name: LocalText('غسيل وكوي مستعجل', 'Express wash and iron'),
      turnaroundHours: 12,
    ),
  ],
  itemTypes: [
    ItemType(id: thobe, name: LocalText('ثوب', 'Thobe')),
    ItemType(id: shirt, name: LocalText('قميص', 'Shirt')),
    ItemType(id: abaya, name: LocalText('عباية', 'Abaya')),
    ItemType(id: blanket, name: LocalText('بطانية', 'Blanket')),
  ],
  zones: [
    Zone(
      id: 'zone-1',
      name: LocalText('العليا', 'Olaya'),
      centre: GeoPoint(24.69, 46.685),
      radiusMetres: 6000,
    ),
  ],
  priceListId: 'list-1',
  deliveryFee: 1200,
  prices: {
    (wash, thobe): 900,
    (wash, shirt): 800,
    (wash, abaya): 2300,
    (wash, blanket): 2600,
    (express, thobe): 1300,
    (express, shirt): 1250,
  },
);

Catalogue catalogueWith({
  String priceListId = 'list-2',
  Map<(String, String), int>? prices,
}) => Catalogue(
  services: testCatalogue.services,
  itemTypes: testCatalogue.itemTypes,
  zones: testCatalogue.zones,
  priceListId: priceListId,
  deliveryFee: testCatalogue.deliveryFee,
  prices: prices ?? testCatalogue.prices,
);

Order testOrder({
  OrderStatus status = OrderStatus.booked,
  CaptureRoute? route = CaptureRoute.door,
  PaymentMethod method = PaymentMethod.cash,
  int revision = 4,
  int subtotal = 0,
}) => Order(
  id: 'order-1',
  number: 'WI-1001',
  status: status,
  route: route,
  serviceId: wash,
  pickupDate: '2026-12-31',
  slotFrom: '17:00:00',
  slotTo: '21:00:00',
  address: const {
    'district': 'العليا',
    'street': 'شارع تجريبي',
    'building': '10',
  },
  paymentMethod: method,
  estimate: const {thobe: 2, shirt: 1},
  estimatedTotal: 3800,
  deliveryFee: 1200,
  subtotal: subtotal,
  total: subtotal + 1200,
  revision: revision,
  createdAt: DateTime.utc(2026, 12, 29, 8),
);

const testItems = [
  OrderItem(id: 'i1', itemTypeId: thobe, unitPrice: 900),
  OrderItem(
    id: 'i2',
    itemTypeId: shirt,
    unitPrice: 800,
    conditions: [ItemCondition.stain, ItemCondition.missingButton],
    conditionNote: 'الياقة',
  ),
  OrderItem(id: 'i3', itemTypeId: thobe, unitPrice: 900, countOnly: true),
];

List<OrderEvent> testEvents(List<OrderStatus> steps) => [
  for (final (i, s) in steps.indexed)
    OrderEvent(to: s, at: DateTime.utc(2026, 12, 29, 8 + i, 5)),
];

class FakeAuth implements AuthRepository {
  FakeAuth({this.userId, this.name, this.role});
  @override
  String? userId;
  String? name;
  StaffRole? role;
  Object? roleError;
  String? sentTo;
  bool deleted = false;
  final _changes = StreamController<String?>.broadcast();

  void become(String? id) => _changes.add(userId = id);

  @override
  Stream<String?> get userChanges => currentThen(() => userId, _changes.stream);

  @override
  Future<void> sendCode(String phone, {bool adding = false}) async {
    if (adding && phone == takenPhone) throw const AppError('phone_taken');
    sentTo = phone;
  }

  /// A Google account starts without a number.
  bool hasPhone = true;
  String? takenPhone;
  @override
  Future<void> signInWithGoogle() async {
    hasPhone = false;
    become('google-1');
  }

  @override
  String? get suggestedName =>
      hasPhone && userId != 'google-1' ? null : 'Google Name';
  @override
  Future<void> verifyCode(
    String phone,
    String code, {
    bool adding = false,
  }) async {
    if (normaliseDigits(code) != '123456') throw const AppError('wrong_otp');
    hasPhone = true;
    if (!adding) become('user-1');
  }

  @override
  Future<Profile> profile() async => Profile(
    id: userId!,
    fullName: name,
    phone: hasPhone ? '+966500000103' : null,
  );
  @override
  Future<void> saveName(String name) async => this.name = name;
  @override
  Future<StaffRole?> staffRole() async =>
      roleError == null ? role : throw roleError!;
  @override
  Future<void> signOut() async => become(null);
  @override
  Future<void> deleteAccount() async {
    deleted = true;
    become(null);
  }
}

class FakeCatalogue implements CatalogueRepository {
  FakeCatalogue([this.catalogue = testCatalogue]);
  Catalogue catalogue;
  Object? error;
  @override
  Future<Catalogue> load() async => error == null ? catalogue : throw error!;
}

class FakePhotos implements PhotoRepository {
  @override
  Future<Uri> link(String path, {bool issue = false}) async =>
      throw const AppError('network');
}

class FakeCustomer implements CustomerRepository {
  List<Address> saved = [
    const Address(
      id: 'a1',
      zoneId: 'zone-1',
      label: 'المنزل',
      district: 'العليا',
      street: 'شارع تجريبي',
      building: '10',
    ),
  ];
  List<PickupSlot> freeSlots = const [
    PickupSlot(
      date: '2026-12-30',
      slotId: 's1',
      startsAt: '10:00:00',
      endsAt: '13:00:00',
      remaining: 20,
    ),
    PickupSlot(
      date: '2026-12-30',
      slotId: 's2',
      startsAt: '17:00:00',
      endsAt: '21:00:00',
      remaining: 2,
    ),
  ];
  List<Order> list = [];
  OrderDetail? detail;

  /// Thrown by the next bookings, one each.
  final bookErrors = <AppError>[];
  final booked =
      <
        ({
          String orderId,
          String priceListId,
          String slot,
          String time,
          String? businessId,
        })
      >[];
  final calls = <String>[];
  AppError? confirmError;
  final events = StreamController<void>.broadcast();

  @override
  Future<List<Address>> addresses() async => saved;
  @override
  Future<void> addAddress(Address address) async =>
      saved = [address, ...saved.where((a) => a.id != address.id)];
  @override
  Future<void> deleteAddress(String id) async =>
      saved = [...saved.where((a) => a.id != id)];
  @override
  Future<List<PickupSlot>> slots(String zoneId) async => freeSlots;
  @override
  Future<String> book({
    required String orderId,
    required String serviceId,
    required Map<String, int> quantities,
    required String addressId,
    required PickupSlot slot,
    required String priceListId,
    required String time,
    String? notes,
    String? businessId,
  }) async {
    booked.add((
      orderId: orderId,
      priceListId: priceListId,
      slot: slot.slotId,
      time: time,
      businessId: businessId,
    ));
    if (bookErrors.isNotEmpty) throw bookErrors.removeAt(0);
    return 'WI-1001';
  }

  PinInfo pin = const PinInfo(
    zoneId: 'zone-1',
    district: 'Olaya',
    street: 'Invented Street',
  );
  Business? company;
  TrackedOrder? tracked;

  @override
  Future<List<Place>> searchPlaces(
    String query,
    GeoPoint near, {
    required bool arabic,
  }) async => [
    Place(title: query, subtitle: 'Riyadh', point: const GeoPoint(24.7, 46.69)),
  ];
  @override
  Future<PinInfo> describePin(GeoPoint point, {required bool arabic}) async =>
      pin;
  @override
  Future<Business?> business() async => company;
  @override
  Future<void> saveBusiness({
    required String name,
    required String crNumber,
    String? vatNumber,
  }) async => company = Business(
    id: 'org-1',
    name: name,
    crNumber: crNumber,
    vatNumber: vatNumber,
  );
  @override
  Future<TrackedOrder> track(String number, String phone) async {
    calls.add('track:$number:$phone');
    return tracked ?? (throw const AppError('order_not_found'));
  }

  @override
  Future<List<Order>> orders() async => list;
  @override
  Future<OrderDetail> order(String id) async =>
      detail ?? (throw const AppError('not_found'));
  @override
  Stream<void> changes() => events.stream;
  @override
  Future<void> cancel(String orderId) async => calls.add('cancel');
  @override
  Future<void> confirm(String orderId, int revision) async {
    calls.add('confirm:$revision');
    if (confirmError != null) throw confirmError!;
  }

  @override
  Future<void> requestCorrection(String orderId, String note) async =>
      calls.add('correct:$note');
  @override
  Future<void> decideIssue(String issueId, IssueDecision decision) async =>
      calls.add('decide:$issueId:${decision.wire}');
  @override
  Future<String> deliveryCode(String orderId) async => '204816';
  @override
  Future<void> complain(String id, String orderId, String message) async =>
      calls.add('complain:$message');

  /// What the provider answers when asked.
  bool paid = false;
  @override
  Future<Uri> startPayment(String orderId) async {
    calls.add('start');
    return Uri.parse('https://checkout.test/$orderId');
  }

  @override
  Future<bool> checkPayment(String orderId) async {
    calls.add('check');
    return paid;
  }
}

class FakeRider implements RiderRepository {
  List<RiderJob> list = [];
  OrderDetail? detail;
  final calls = <String>[];
  final deliverErrors = <AppError>[];
  int due = 2900;
  @override
  Future<int> amountDue(String orderId) async => due;
  @override
  Future<List<RiderJob>> jobs() async => list;
  @override
  Future<OrderDetail> order(String id) async =>
      detail ?? (throw const AppError('not_found'));
  @override
  Stream<void> changes() => const Stream.empty();
  @override
  Future<void> startItemizing(String orderId) async => calls.add('start');
  @override
  Future<void> receiveBags(String orderId, Map<String, String> seals) async =>
      calls.add('bags:${seals.values.join(',')}');
  @override
  Future<int> bagCount(String orderId) async => 0;
  @override
  Future<void> submitItems(String orderId) async => calls.add('submit');
  @override
  Future<void> reopenItems(String orderId) async => calls.add('reopen');
  @override
  Future<void> setOut(String orderId) async => calls.add('out');

  @override
  Future<void> completeDelivery(String orderId, String code) async {
    calls.add('deliver:$code');
    if (deliverErrors.isNotEmpty) throw deliverErrors.removeAt(0);
  }
}

class FakeNotifications implements NotificationRepository {
  FakeNotifications([this.items = const []]);
  List<AppNotification> items;
  final events = StreamController<void>.broadcast();
  final marked = <String?>[];

  @override
  Future<NotificationFeed> load() async => NotificationFeed(
    userId: 'user-1',
    items: items,
    unread: items.where((n) => !n.read).length,
  );
  @override
  Future<void> markRead([String? id]) async => marked.add(id);
  @override
  Stream<void> changes() => events.stream;
}
