import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:app_links/app_links.dart';
import 'package:crypto/crypto.dart';
import 'package:url_launcher/url_launcher.dart';

import 'api_client.dart';
import 'errors.dart';
import 'format.dart';
import 'models.dart';
import 'platform.dart';
import 'repositories.dart';

/// Where Google sends the person back to the customer app.
const googleReturn = 'com.washandiron.customer://sign-in';

class ApiAuthRepository implements AuthRepository {
  ApiAuthRepository(this._api);
  final ApiClient _api;
  StreamSubscription<Uri>? _links;
  String? _verifier;
  String? _googleName;

  @override
  String? get userId => _api.userId;

  @override
  Stream<String?> get userChanges =>
      currentThen(() => userId, _api.userChanges);

  @override
  Future<void> sendCode(String phone, {bool adding = false}) =>
      guard(() => _api.post('/auth/code', {'phone': phone}, !adding));

  @override
  Future<void> verifyCode(String phone, String code, {bool adding = false}) =>
      guard(() async {
        final data = await _api.post('/auth/verify', {
          'phone': phone,
          'code': digitsOnly(code),
        }, !adding) as Json;
        final token = data['token'] as String?;
        if (token != null) {
          await _api.saveSession(token, (data['user'] as Json)['id'] as String);
        }
      });

  /// Opens the browser. The answer comes back as a link into the app, and only
  /// this app knows the matching verifier.
  @override
  Future<void> signInWithGoogle() => guard(() async {
    final random = Random.secure();
    final verifier = _verifier = base64UrlEncode(
      List.generate(32, (_) => random.nextInt(256)),
    );
    _links ??= AppLinks().uriLinkStream.listen(
      (link) => unawaited(_finish(link)),
    );
    final opened = await launchUrl(
      _api
          .url('/auth/google')
          .replace(
            queryParameters: {
              'redirect': googleReturn,
              'challenge': '${sha256.convert(utf8.encode(verifier))}',
            },
          ),
      mode: LaunchMode.externalApplication,
    );
    if (!opened) throw const AppError('google_failed');
  });

  Future<void> _finish(Uri link) async {
    final code = link.queryParameters['code'];
    final verifier = _verifier;
    if (!link.toString().startsWith(googleReturn) ||
        code == null ||
        verifier == null) {
      return;
    }
    try {
      final data = await _api.post('/auth/exchange', {
        'code': code,
        'verifier': verifier,
      }, true) as Json;
      _verifier = null;
      _googleName = data['suggested_name'] as String?;
      await _api.saveSession(
        data['token'] as String,
        (data['user'] as Json)['id'] as String,
      );
    } on Object {
      // The person stays on the sign-in screen and can try again.
    }
  }

  @override
  String? get suggestedName => _googleName;

  Future<Json> _me() => guard(() => _api.rpc<Json>('my_profile'));

  @override
  Future<Profile> profile() async => Profile.fromJson(await _me());

  @override
  Future<void> saveName(String name) =>
      guard(() => _api.rpc<Object?>('update_profile', {'full_name': name}));

  @override
  Future<StaffRole?> staffRole() async {
    final staff = (await _me())['staff'] as Json?;
    return staff == null ? null : StaffRole.parse(staff['role']);
  }

  @override
  Future<void> signOut() async {
    try {
      await guard(() => _api.post('/auth/signout'));
    } on AppError {
      // Offline: the session on this phone is still removed.
    }
    await _api.forget();
  }

  @override
  Future<void> deleteAccount() async {
    await guard(() => _api.rpc<Object?>('delete_account'));
    await _api.forget();
  }
}

class ApiCatalogueRepository implements CatalogueRepository {
  ApiCatalogueRepository(this._api);
  final ApiClient _api;

  @override
  Future<Catalogue> load() => guard(() async {
    final menu = await _api.rpc<Json>('catalogue');
    final list = menu['price_list'] as Json?;
    if (list == null) throw const AppError('service_unavailable');
    return Catalogue(
      services: [
        for (final j in jsonList(menu['services'])) LaundryService.fromJson(j),
      ],
      itemTypes: [
        for (final j in jsonList(menu['item_types']))
          ItemType(
            id: j['id'] as String,
            name: LocalText.from(j),
            active: j['active'] as bool,
            imageUrl: j['image_path'] == null
                ? null
                : _api.url('/files/catalogue/${j['image_path']}').toString(),
          ),
      ],
      zones: [for (final j in jsonList(menu['zones'])) Zone.fromJson(j)],
      priceListId: list['id'] as String,
      deliveryFee: list['delivery_fee_halalas'] as int,
      prices: {
        for (final e in jsonList(menu['entries']))
          (e['service_id'] as String, e['item_type_id'] as String):
              e['price_halalas'] as int,
      },
    );
  });
}

/// One order with everything around it. The server decides which parts come back.
Future<OrderDetail> _loadOrder(ApiClient api, String id) async =>
    orderDetailFromJson(
      await api.rpc<Json>('order_detail', {'p_order_id': id}),
    );

/// Also used by the staff screens, which read more from the same reply.
OrderDetail orderDetailFromJson(Json order) {
  List<Json> rows(String key) => jsonList(order[key]);
  int sum(List<Json> list, String status) => list
      .where((r) => r['status'] == status)
      .fold(0, (a, r) => a + (r['amount_halalas'] as int));
  final refunds = rows('refunds');
  return OrderDetail(
    order: Order.fromJson(order),
    items: [
      for (final j in rows('order_items'))
        if (j['removed_at'] == null) OrderItem.fromJson(j),
    ],
    issues: [for (final j in rows('item_issues')) ItemIssue.fromJson(j)],
    events: [for (final j in rows('order_events')) OrderEvent.fromJson(j)],
    complaints: [for (final j in rows('complaints')) Complaint.fromJson(j)],
    paid: sum(rows('payments'), 'paid'),
    refundPending: sum(refunds, 'pending'),
    refunded: sum(refunds, 'succeeded'),
    approved: order['confirmed_revision'] != null,
  );
}

class ApiCustomerRepository implements CustomerRepository {
  ApiCustomerRepository(this._api);
  final ApiClient _api;

  Future<void> _run(String name, Json params) =>
      guard(() => _api.rpc<Object?>(name, params));

  @override
  Future<List<Address>> addresses() => guard(() async {
    final rows = await _api.rpc<Object?>('my_addresses');
    return [for (final j in jsonList(rows)) Address.fromJson(j)];
  });

  @override
  Future<void> addAddress(Address address) =>
      _run('add_address', address.toJson());

  @override
  Future<void> deleteAddress(String id) => _run('remove_address', {'p_id': id});

  @override
  Future<List<PickupSlot>> slots(String zoneId) => guard(() async {
    final rows = await _api.rpc<Object?>('available_slots', {
      'p_zone_id': zoneId,
      'p_days': 7,
    });
    return [for (final j in jsonList(rows)) PickupSlot.fromJson(j)];
  });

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
  }) => guard(() async {
    final result = await _api.rpc<Json>('book_order', {
      'p_order_id': orderId,
      'p_service_id': serviceId,
      'p_items': [
        for (final e in quantities.entries)
          {'item_type_id': e.key, 'quantity': e.value},
      ],
      'p_address_id': addressId,
      'p_slot_id': slot.slotId,
      'p_pickup_date': slot.date,
      'p_pickup_time': time,
      'p_price_list_id': priceListId,
      'p_notes': (notes?.trim().isEmpty ?? true) ? null : notes!.trim(),
      'p_organization_id': businessId,
    });
    return result['order_number'] as String;
  });

  @override
  Future<List<Place>> searchPlaces(
    String query,
    GeoPoint near, {
    required bool arabic,
  }) => guard(() async {
    final result = await _api.post('/places', {
      'action': 'search',
      'query': query,
      'lang': arabic ? 'ar' : 'en',
      'latitude': near.latitude,
      'longitude': near.longitude,
    }) as Json;
    return [for (final j in jsonList(result['places'])) Place.fromJson(j)];
  });

  @override
  Future<PinInfo> describePin(GeoPoint point, {required bool arabic}) async {
    final (zone, guess) = await (
      guard(
        () => _api.rpc<String?>('zone_at', {
          'p_latitude': point.latitude,
          'p_longitude': point.longitude,
        }),
      ),
      // Only a convenience: without it the address is typed by hand.
      guard<Json>(
        () async => await _api.post('/places', {
          'action': 'reverse',
          'lang': arabic ? 'ar' : 'en',
          'latitude': point.latitude,
          'longitude': point.longitude,
        }) as Json,
      ).onError<AppError>((_, _) => const {}),
    ).wait;
    return PinInfo(
      zoneId: zone,
      district: '${guess['district'] ?? ''}',
      street: '${guess['street'] ?? ''}',
    );
  }

  @override
  Future<Business?> business() => guard(() async {
    final row = await _api.rpc<Json?>('my_business');
    return row == null ? null : Business.fromJson(row);
  });

  @override
  Future<void> saveBusiness({
    required String name,
    required String crNumber,
    String? vatNumber,
  }) => _run('save_business', {
    'name': name,
    'cr_number': crNumber,
    'vat_number': vatNumber,
  });

  @override
  Future<TrackedOrder> track(String number, String phone) => guard(() async {
    final result = await _api.rpc<Json>('track_order', {
      'p_order_number': number,
      'p_phone': phone,
    });
    return switch (result['result']) {
      'found' => TrackedOrder.fromJson(result),
      'too_many_tries' => throw const AppError('too_many_tries'),
      _ => throw const AppError('order_not_found'),
    };
  });

  @override
  Future<List<Order>> orders() => guard(() async {
    final rows = await _api.rpc<Object?>('my_orders');
    return [for (final j in jsonList(rows)) Order.fromJson(j)];
  });

  @override
  Future<OrderDetail> order(String id) => guard(() => _loadOrder(_api, id));

  @override
  Stream<void> changes() => _api.changes();

  @override
  Future<void> cancel(String orderId) =>
      _run('cancel_order', {'p_order_id': orderId});

  @override
  Future<void> confirm(String orderId, int revision) =>
      _run('confirm_order', {'p_order_id': orderId, 'p_revision': revision});

  @override
  Future<void> requestCorrection(String orderId, String note) =>
      _run('request_correction', {'p_order_id': orderId, 'p_note': note});

  @override
  Future<void> decideIssue(String issueId, IssueDecision decision) => _run(
    'decide_issue',
    {'p_issue_id': issueId, 'p_decision': decision.wire},
  );

  @override
  Future<String> deliveryCode(String orderId) => guard(
    () => _api.rpc<String>('issue_delivery_code', {'p_order_id': orderId}),
  );

  @override
  Future<void> complain(String id, String orderId, String message) => _run(
    'file_complaint',
    {'p_id': id, 'p_order_id': orderId, 'p_message': message},
  );

  @override
  Future<Uri> startPayment(String orderId) => guard(() async {
    final r = await _api.post('/payments/start', {'order_id': orderId}) as Json;
    return Uri.parse(r['url'] as String);
  });

  @override
  Future<bool> checkPayment(String orderId) => guard(() async {
    final r = await _api.post('/payments/check', {'order_id': orderId}) as Json;
    return r['paid'] == true;
  });
}

class ApiPhotoRepository implements PhotoRepository {
  ApiPhotoRepository(this._api);
  final ApiClient _api;

  @override
  Future<Uri> link(String path, {bool issue = false}) => guard(() async {
    final links = jsonList(
      await _api.post('/sign', {
        'bucket': issue ? 'issue-photos' : 'item-photos',
        'paths': [path],
      }),
    );
    if (links.isEmpty) throw const AppError('not_allowed');
    return Uri.parse(links.first['url'] as String);
  });
}

class ApiRiderRepository implements RiderRepository, CaptureBackend {
  ApiRiderRepository(this._api);
  final ApiClient _api;

  Future<void> _call(String name, Json params) =>
      guard(() => _api.rpc<Object?>(name, params));

  @override
  Future<List<RiderJob>> jobs() => guard(() async {
    final rows = jsonList(await _api.rpc<Object?>('rider_jobs'));
    return [for (final j in rows) RiderJob.fromJson(j)]..sort((a, b) {
      final day = a.order.pickupDate.compareTo(b.order.pickupDate);
      return day != 0
          ? day
          : (a.order.slotFrom ?? '').compareTo(b.order.slotFrom ?? '');
    });
  });

  @override
  Future<OrderDetail> order(String id) => guard(() => _loadOrder(_api, id));

  @override
  Stream<void> changes() => _api.changes();

  @override
  Future<void> startItemizing(String orderId) =>
      _call('start_itemizing', {'p_order_id': orderId});

  @override
  Future<void> receiveBags(String orderId, Map<String, String> seals) =>
      _call('receive_bags', {
        'p_order_id': orderId,
        'p_bags': [
          for (final e in seals.entries) {'id': e.key, 'seal_code': e.value},
        ],
      });

  @override
  Future<int> bagCount(String orderId) => guard(() async {
    final order = await _api.rpc<Json>('order_detail', {'p_order_id': orderId});
    return jsonList(order['bags']).length;
  });

  @override
  Future<void> submitItems(String orderId) =>
      _call('submit_items', {'p_order_id': orderId});

  @override
  Future<void> reopenItems(String orderId) =>
      _call('request_correction', {'p_order_id': orderId});

  @override
  Future<void> setOut(String orderId) =>
      _call('send_out_for_delivery', {'p_order_id': orderId});

  @override
  Future<int> amountDue(String orderId) =>
      guard(() => _api.rpc<int>('amount_due', {'p_order_id': orderId}));

  @override
  Future<void> completeDelivery(String orderId, String code) async {
    final result = await guard(
      () => _api.rpc<Json>('complete_delivery', {
        'p_order_id': orderId,
        'p_code': digitsOnly(code),
      }),
    );
    if (result['ok'] != true) throw AppError('${result['code']}');
  }

  @override
  Future<void> upsertItem({
    required String itemId,
    required String orderId,
    required String itemTypeId,
    required List<ItemCondition> conditions,
    required bool countOnly,
    String? note,
  }) => _call('upsert_item', {
    'p_item_id': itemId,
    'p_order_id': orderId,
    'p_item_type_id': itemTypeId,
    'p_conditions': [for (final c in conditions) c.wire],
    'p_condition_note': (note?.trim().isEmpty ?? true) ? null : note!.trim(),
    'p_count_only': countOnly,
  });

  @override
  Future<void> uploadPhoto({
    required String orderId,
    required String itemId,
    required String photoId,
    required DateTime capturedAt,
    required Uint8List bytes,
  }) => guard(
    () => _api.upload(
      'item-photos/$orderId/$itemId/$photoId.jpg',
      bytes,
      contentType: 'image/jpeg',
      // The capture time travels with the file; other metadata is removed.
      headers: {'X-Captured-At': capturedAt.toUtc().toIso8601String()},
    ),
    limit: const Duration(seconds: 90),
  );

  @override
  Future<void> registerPhoto(String photoId, String itemId) => _call(
    'register_item_photo',
    {'p_photo_id': photoId, 'p_item_id': itemId},
  );

  @override
  Future<void> removeItem(String itemId) =>
      _call('remove_item', {'p_item_id': itemId});
}
