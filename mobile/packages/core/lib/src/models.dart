import 'package:flutter/foundation.dart';

typedef Json = Map<String, dynamic>;

List<Json> jsonList(Object? value) =>
    value is List ? value.cast<Json>() : const [];

T _parse<T extends Enum>(List<T> values, Object? wire, T unknown) => values
    .firstWhere((v) => (v as dynamic).wire == wire, orElse: () => unknown);

/// The names match the database enum. `unknown` keeps an old app working when
/// the backend is newer.
enum OrderStatus {
  booked('booked'),
  riderAssigned('rider_assigned'),
  itemizing('itemizing'),
  awaitingConfirmation('awaiting_confirmation'),
  confirmed('confirmed'),
  received('received'),
  processing('processing'),
  ready('ready'),
  outForDelivery('out_for_delivery'),
  delivered('delivered'),
  cancelled('cancelled'),
  unknown('');

  const OrderStatus(this.wire);
  final String wire;
  static OrderStatus parse(Object? v) => _parse(values, v, unknown);

  bool get isOpen => this != delivered && this != cancelled;
}

enum CaptureRoute {
  door('door'),
  laundry('laundry'),
  unknown('');

  const CaptureRoute(this.wire);
  final String wire;
  static CaptureRoute? parse(Object? v) =>
      v == null ? null : _parse(values, v, unknown);
}

enum PaymentMethod {
  online('online'),
  cash('cash'),
  unknown('');

  const PaymentMethod(this.wire);
  final String wire;
  static PaymentMethod parse(Object? v) => _parse(values, v, unknown);
}

enum StaffRole {
  rider('rider'),
  laundryStaff('laundry_staff'),
  dispatcher('dispatcher'),
  branchManager('branch_manager'),
  owner('owner'),
  unknown('');

  const StaffRole(this.wire);
  final String wire;
  static StaffRole parse(Object? v) => _parse(values, v, unknown);
}

enum JobKind {
  pickup('pickup'),
  delivery('delivery'),
  unknown('');

  const JobKind(this.wire);
  final String wire;
  static JobKind parse(Object? v) => _parse(values, v, unknown);
}

enum IssueKind {
  stain('stain'),
  tear('tear'),
  damage('damage'),
  missing('missing'),
  other('other'),
  unknown('');

  const IssueKind(this.wire);
  final String wire;
  static IssueKind parse(Object? v) => _parse(values, v, unknown);
}

enum IssueDecision {
  proceed('proceed'),
  returnItem('return'),
  found('found'),
  unknown('');

  const IssueDecision(this.wire);
  final String wire;
  static IssueDecision? parse(Object? v) =>
      v == null ? null : _parse(values, v, unknown);
}

/// Shared with the web app.
enum ItemCondition {
  stain('stain'),
  tear('tear'),
  missingButton('missing_button'),
  faded('faded'),
  worn('worn');

  const ItemCondition(this.wire);
  final String wire;
  static List<ItemCondition> parseAll(Object? value) => [
    for (final v in value is List ? value : const [])
      ...values.where((c) => c.wire == v),
  ];
}

@immutable
class LocalText {
  const LocalText(this.ar, this.en);
  LocalText.from(Json j) : this('${j['name_ar']}', '${j['name_en']}');
  final String ar;
  final String en;
  String of({required bool arabic}) => arabic ? ar : en;
}

@immutable
class LaundryService {
  const LaundryService({
    required this.id,
    required this.name,
    this.turnaroundHours,
  });
  LaundryService.fromJson(Json j)
    : id = j['id'] as String,
      name = LocalText.from(j),
      turnaroundHours = j['turnaround_hours'] as int?;
  final String id;
  final LocalText name;
  final int? turnaroundHours;
}

@immutable
class ItemType {
  const ItemType({
    required this.id,
    required this.name,
    this.imageUrl,
    this.active = true,
  });
  final String id;
  final LocalText name;

  /// The catalogue image, never a pickup photo.
  final String? imageUrl;
  final bool active;
}

@immutable
class GeoPoint {
  const GeoPoint(this.latitude, this.longitude);

  /// Six decimals, as the database keeps.
  GeoPoint.rounded(double latitude, double longitude)
    : this(
        double.parse(latitude.toStringAsFixed(6)),
        double.parse(longitude.toStringAsFixed(6)),
      );
  final double latitude;
  final double longitude;
}

@immutable
class Place {
  const Place({
    required this.title,
    required this.subtitle,
    required this.point,
  });
  Place.fromJson(Json j)
    : title = j['title'] as String,
      subtitle = j['subtitle'] as String,
      point = GeoPoint(
        (j['latitude'] as num).toDouble(),
        (j['longitude'] as num).toDouble(),
      );
  final String title;
  final String subtitle;
  final GeoPoint point;
}

/// The served area under a pin (null when there is none), with a guess at the
/// address. An empty guess is typed by hand.
@immutable
class PinInfo {
  const PinInfo({this.zoneId, this.district = '', this.street = ''});
  final String? zoneId;
  final String district;
  final String street;
}

@immutable
class Business {
  const Business({
    required this.id,
    required this.name,
    required this.crNumber,
    this.vatNumber,
  });
  Business.fromJson(Json j)
    : id = j['id'] as String,
      name = j['name'] as String,
      crNumber = j['cr_number'] as String,
      vatNumber = j['vat_number'] as String?;
  final String id;
  final String name;
  final String crNumber;
  final String? vatNumber;
}

/// Progress shown to a guest who knows the order number and phone number.
@immutable
class TrackedOrder {
  const TrackedOrder({
    required this.number,
    required this.status,
    required this.pickupDate,
    this.service,
  });
  TrackedOrder.fromJson(Json j)
    : number = j['order_number'] as String,
      status = OrderStatus.parse(j['status']),
      pickupDate = j['pickup_date'] as String,
      service = j['service'] == null
          ? null
          : LocalText.from(j['service'] as Json);
  final String number;
  final OrderStatus status;
  final String pickupDate;
  final LocalText? service;
}

@immutable
class Zone {
  const Zone({
    required this.id,
    required this.name,
    this.centre,
    this.radiusMetres,
  });
  Zone.fromJson(Json j)
    : id = j['id'] as String,
      name = LocalText.from(j),
      centre = j['radius_m'] == null
          ? null
          : GeoPoint(
              (j['latitude'] as num).toDouble(),
              (j['longitude'] as num).toDouble(),
            ),
      radiusMetres = j['radius_m'] as int?;
  final String id;
  final LocalText name;

  /// Null when the owner has not drawn the area on the map.
  final GeoPoint? centre;
  final int? radiusMetres;
}

@immutable
class Catalogue {
  const Catalogue({
    required this.services,
    required this.itemTypes,
    required this.zones,
    required this.priceListId,
    required this.deliveryFee,
    required this.prices,
  });
  final List<LaundryService> services;
  final List<ItemType> itemTypes;
  final List<Zone> zones;
  final String priceListId;
  final int deliveryFee;
  final Map<(String serviceId, String itemTypeId), int> prices;

  /// Null means the item is not offered for that service.
  int? price(String serviceId, String itemTypeId) =>
      prices[(serviceId, itemTypeId)];

  List<ItemType> offered(String serviceId) => [
    for (final t in itemTypes)
      if (t.active && price(serviceId, t.id) != null) t,
  ];

  int? lowestPrice(String serviceId) {
    final all = [for (final t in offered(serviceId)) price(serviceId, t.id)!]
      ..sort();
    return all.firstOrNull;
  }

  ItemType? itemType(String id) =>
      itemTypes.where((t) => t.id == id).firstOrNull;
  LaundryService? service(String id) =>
      services.where((s) => s.id == id).firstOrNull;
}

@immutable
class Profile {
  const Profile({required this.id, this.fullName, this.phone});
  Profile.fromJson(Json j)
    : id = j['id'] as String,
      fullName = j['full_name'] as String?,
      phone = j['phone'] as String?;
  final String id;
  final String? fullName;
  final String? phone;
}

@immutable
class Address {
  const Address({
    required this.id,
    required this.zoneId,
    required this.district,
    required this.street,
    this.label,
    this.building,
    this.notes,
    this.point,
  });
  Address.fromJson(Json j)
    : id = j['id'] as String,
      zoneId = j['zone_id'] as String,
      district = j['district'] as String,
      street = j['street'] as String,
      label = j['label'] as String?,
      building = j['building'] as String?,
      notes = j['notes'] as String?,
      point = j['latitude'] == null
          ? null
          : GeoPoint(
              (j['latitude'] as num).toDouble(),
              (j['longitude'] as num).toDouble(),
            );
  final String id;
  final String zoneId;
  final String district;
  final String street;
  final String? label;
  final String? building;
  final String? notes;
  final GeoPoint? point;

  String get line => [
    district,
    street,
    if (building?.isNotEmpty ?? false) building!,
  ].join('، ');
  Json toJson() => {
    'id': id,
    'zone_id': zoneId,
    'district': district,
    'street': street,
    'label': label,
    'building': building,
    'notes': notes,
    'latitude': point?.latitude,
    'longitude': point?.longitude,
  };
}

@immutable
class PickupSlot {
  const PickupSlot({
    required this.date,
    required this.slotId,
    required this.startsAt,
    required this.endsAt,
    required this.remaining,
  });
  PickupSlot.fromJson(Json j)
    : date = j['pickup_date'] as String,
      slotId = j['slot_id'] as String,
      startsAt = j['starts_at'] as String,
      endsAt = j['ends_at'] as String,
      remaining = j['remaining'] as int;

  /// `yyyy-mm-dd`, a Riyadh calendar day.
  final String date;
  final String slotId;
  final String startsAt;
  final String endsAt;
  final int remaining;

  String get key => '$date/$slotId';
}

@immutable
class Order {
  const Order({
    required this.id,
    required this.number,
    required this.status,
    required this.serviceId,
    required this.pickupDate,
    required this.address,
    required this.paymentMethod,
    required this.estimate,
    required this.estimatedTotal,
    required this.deliveryFee,
    required this.subtotal,
    required this.total,
    required this.revision,
    required this.createdAt,
    this.route,
    this.slotFrom,
    this.slotTo,
    this.notes,
    this.businessName,
    this.customerId = '',
    this.priceListId = '',
  });
  factory Order.fromJson(Json j) {
    final slot = j['time_slots'] as Json?;
    final address = (j['address'] as Json?) ?? const {};
    return Order(
      id: j['id'] as String,
      number: j['order_number'] as String,
      status: OrderStatus.parse(j['status']),
      route: CaptureRoute.parse(j['capture_route']),
      serviceId: j['service_id'] as String,
      priceListId: '${j['price_list_id'] ?? ''}',
      customerId: '${j['customer_id'] ?? ''}',
      pickupDate: j['pickup_date'] as String,
      slotFrom: slot?['starts_at'] as String?,
      slotTo: slot?['ends_at'] as String?,
      address: address,
      notes: j['notes'] as String?,
      businessName: (j['business'] as Json?)?['name'] as String?,
      paymentMethod: PaymentMethod.parse(j['payment_method']),
      estimate: {
        for (final e in jsonList(j['estimate']))
          e['item_type_id'] as String: e['quantity'] as int,
      },
      estimatedTotal: j['estimated_total_halalas'] as int,
      deliveryFee: j['delivery_fee_halalas'] as int,
      subtotal: j['subtotal_halalas'] as int,
      total: j['total_halalas'] as int,
      revision: j['items_revision'] as int,
      createdAt: DateTime.parse(j['created_at'] as String),
    );
  }
  final String id;
  final String number;
  final OrderStatus status;
  final CaptureRoute? route;
  final String serviceId;
  final String priceListId;
  final String customerId;
  final String pickupDate;
  final String? slotFrom;
  final String? slotTo;
  final Json address;

  /// Set when the order was booked for a business.
  final String? businessName;
  final String? notes;
  final PaymentMethod paymentMethod;
  final Map<String, int> estimate;
  final int estimatedTotal;
  final int deliveryFee;
  final int subtotal;
  final int total;
  final int revision;
  final DateTime createdAt;

  String get addressLine => [
    address['district'],
    address['street'],
    address['building'],
  ].whereType<String>().where((s) => s.isNotEmpty).join('، ');
}

@immutable
class OrderItem {
  const OrderItem({
    required this.id,
    required this.itemTypeId,
    required this.unitPrice,
    this.conditions = const [],
    this.conditionNote,
    this.countOnly = false,
    this.returned = false,
    this.photoPath,
  });
  factory OrderItem.fromJson(Json j) {
    // Main view first, then the newest version of it.
    final photos = jsonList(j['item_photos']).toList()
      ..sort((a, b) {
        final view = (a['view_no'] as int).compareTo(b['view_no'] as int);
        return view != 0
            ? view
            : (b['version'] as int).compareTo(a['version'] as int);
      });
    return OrderItem(
      id: j['id'] as String,
      itemTypeId: j['item_type_id'] as String,
      unitPrice: j['unit_price_halalas'] as int,
      conditions: ItemCondition.parseAll(j['conditions']),
      conditionNote: j['condition_note'] as String?,
      countOnly: j['count_only'] == true,
      returned: j['returned_at'] != null,
      photoPath: photos.firstOrNull?['storage_path'] as String?,
    );
  }
  final String id;
  final String itemTypeId;
  final int unitPrice;
  final List<ItemCondition> conditions;
  final String? conditionNote;
  final bool countOnly;
  final bool returned;
  final String? photoPath;
}

@immutable
class ItemIssue {
  const ItemIssue({
    required this.id,
    required this.itemId,
    required this.kind,
    this.note,
    this.photoPaths = const [],
    this.decision,
  });
  ItemIssue.fromJson(Json j)
    : id = j['id'] as String,
      itemId = j['item_id'] as String,
      kind = IssueKind.parse(j['kind']),
      note = j['note'] as String?,
      photoPaths = [...(j['photo_paths'] as List? ?? const []).cast<String>()],
      decision = IssueDecision.parse(j['decision']);
  final String id;
  final String itemId;
  final IssueKind kind;
  final String? note;
  final List<String> photoPaths;
  final IssueDecision? decision;
  bool get isOpen => decision == null;
}

@immutable
class OrderEvent {
  const OrderEvent({required this.to, required this.at, this.note});
  OrderEvent.fromJson(Json j)
    : to = OrderStatus.parse(j['to_status']),
      at = DateTime.parse(j['created_at'] as String),
      note = j['note'] as String?;
  final OrderStatus to;
  final DateTime at;
  final String? note;
}

@immutable
class Complaint {
  const Complaint({required this.id, required this.message, this.response});
  Complaint.fromJson(Json j)
    : id = j['id'] as String,
      message = j['message'] as String,
      response = j['response'] as String?;
  final String id;
  final String message;
  final String? response;
}

@immutable
class OrderDetail {
  const OrderDetail({
    required this.order,
    this.items = const [],
    this.issues = const [],
    this.events = const [],
    this.complaints = const [],
    this.paid = 0,
    this.refundPending = 0,
    this.refunded = 0,
    this.approved = false,
  });
  final Order order;

  /// Items taken off during itemizing are left out.
  final List<OrderItem> items;
  final List<ItemIssue> issues;

  /// Oldest first.
  final List<OrderEvent> events;
  final List<Complaint> complaints;
  final int paid;
  final int refundPending;
  final int refunded;
  final bool approved;

  int get due => order.total - (paid - refundPending - refunded);
  ItemIssue? openIssue(String itemId) =>
      issues.where((i) => i.itemId == itemId && i.isOpen).firstOrNull;
  int get openIssues => issues.where((i) => i.isOpen).length;

  /// The customer's latest correction note, while the list is being fixed.
  String? get correctionNote {
    if (order.status != OrderStatus.itemizing) return null;
    final last = events.lastOrNull;
    return last?.to == OrderStatus.itemizing ? last?.note : null;
  }
}

@immutable
class RiderJob {
  const RiderJob({
    required this.id,
    required this.kind,
    required this.order,
    this.customerName,
    this.customerPhone,
  });
  factory RiderJob.fromJson(Json j) {
    final order = j['orders'] as Json;
    final customer = order['profiles'] as Json?;
    return RiderJob(
      id: j['id'] as String,
      kind: JobKind.parse(j['kind']),
      order: Order.fromJson(order),
      customerName: customer?['full_name'] as String?,
      customerPhone: customer?['phone'] as String?,
    );
  }
  final String id;
  final JobKind kind;
  final Order order;
  final String? customerName;
  final String? customerPhone;
}
