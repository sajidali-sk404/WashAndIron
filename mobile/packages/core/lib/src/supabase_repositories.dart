import 'dart:async';
import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'errors.dart';
import 'format.dart';
import 'models.dart';
import 'platform.dart';
import 'repositories.dart';

const _orderColumns = '*, time_slots(starts_at, ends_at)';

class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository(this._db);
  final SupabaseClient _db;

  @override
  String? get userId => _db.auth.currentUser?.id;

  @override
  Stream<String?> get userChanges => currentThen(
    () => userId,
    // A failed token refresh while offline is not a sign-out.
    _db.auth.onAuthStateChange
        .map((e) => e.session?.user.id)
        .handleError((Object _) {}),
  );

  @override
  Future<void> sendCode(String phone, {bool adding = false}) => guard(
    () => adding
        ? _db.auth.updateUser(UserAttributes(phone: phone))
        : _db.auth.signInWithOtp(phone: phone),
  );

  @override
  Future<void> signInWithGoogle() => guard(
    () => _db.auth.signInWithOAuth(
      OAuthProvider.google,
      redirectTo: 'com.washandiron.customer://sign-in',
    ),
  );

  @override
  String? get suggestedName {
    final name = _db.auth.currentUser?.userMetadata?['full_name'];
    return name is String ? name : null;
  }

  @override
  Future<void> verifyCode(String phone, String code, {bool adding = false}) =>
      guard(
        () => _db.auth.verifyOTP(
          phone: phone,
          token: digitsOnly(code),
          type: adding ? OtpType.phoneChange : OtpType.sms,
        ),
      );

  String get _me => userId ?? (throw const AppError('session_expired'));

  @override
  Future<Profile> profile() => guard(
    () async => Profile.fromJson(
      await _db
          .from('profiles')
          .select('id, full_name, phone')
          .eq('id', _me)
          .single(),
    ),
  );

  @override
  Future<void> saveName(String name) => guard(
    () => _db.from('profiles').update({'full_name': name}).eq('id', _me),
  );

  @override
  Future<StaffRole?> staffRole() => guard(() async {
    final row = await _db
        .from('staff_members')
        .select('role')
        .eq('user_id', _me)
        .eq('active', true)
        .maybeSingle();
    return row == null ? null : StaffRole.parse(row['role']);
  });

  @override
  Future<void> signOut() async {
    // Works offline too: the session on this phone is always removed.
    await _db.auth.signOut(scope: SignOutScope.local);
  }

  @override
  Future<void> deleteAccount() async {
    await guard(() => _db.rpc<void>('delete_account'));
    await _db.auth.signOut(scope: SignOutScope.local);
  }
}

class SupabaseCatalogueRepository implements CatalogueRepository {
  SupabaseCatalogueRepository(this._db);
  final SupabaseClient _db;

  @override
  Future<Catalogue> load() => guard(() async {
    final (services, types, zones, lists) = await (
      _db
          .from('services')
          .select()
          .eq('active', true)
          .order('sort_order', ascending: true),
      _db.from('item_types').select().order('sort_order', ascending: true),
      _db
          .from('zones')
          .select()
          .eq('active', true)
          .order('name_ar', ascending: true),
      // An owner can read future lists, so the current one is chosen here too.
      _db
          .from('price_lists')
          .select()
          .not('published_at', 'is', null)
          .lte('effective_from', DateTime.now().toUtc().toIso8601String())
          .order('effective_from')
          .order('published_at')
          .limit(1),
    ).wait;
    if (lists.isEmpty) throw const AppError('service_unavailable');
    final list = lists.first;
    final entries = await _db
        .from('price_list_entries')
        .select('service_id, item_type_id, price_halalas')
        .eq('price_list_id', list['id'] as String);
    return Catalogue(
      services: [for (final j in services) LaundryService.fromJson(j)],
      itemTypes: [
        for (final j in types)
          ItemType(
            id: j['id'] as String,
            name: LocalText.from(j),
            active: j['active'] as bool,
            imageUrl: j['image_path'] == null
                ? null
                : _db.storage
                      .from('catalogue')
                      .getPublicUrl(j['image_path'] as String),
          ),
      ],
      zones: [for (final j in zones) Zone.fromJson(j)],
      priceListId: list['id'] as String,
      deliveryFee: list['delivery_fee_halalas'] as int,
      prices: {
        for (final e in entries)
          (e['service_id'] as String, e['item_type_id'] as String):
              e['price_halalas'] as int,
      },
    );
  });
}

/// Shared by both apps: one order with everything around it. Row Level
/// Security decides which parts come back.
Future<OrderDetail> _loadOrder(SupabaseClient db, String id) async {
  final (order, items, issues, events, payments, refunds, complaints) = await (
    db.from('orders').select(_orderColumns).eq('id', id).maybeSingle(),
    db
        .from('order_items')
        .select('*, item_photos(id, view_no, version, storage_path)')
        .eq('order_id', id)
        .isFilter('removed_at', null)
        .order('created_at', ascending: true)
        .order('id', ascending: true),
    db.from('item_issues').select().eq('order_id', id).order('created_at'),
    db
        .from('order_events')
        .select('to_status, created_at, note')
        .eq('order_id', id)
        .order('seq', ascending: true),
    db
        .from('payments')
        .select('amount_halalas')
        .eq('order_id', id)
        .eq('status', 'paid'),
    db.from('refunds').select('amount_halalas, status').eq('order_id', id),
    db.from('complaints').select().eq('order_id', id).order('created_at'),
  ).wait;
  if (order == null) throw const AppError('not_found');
  int sum(List<Json> rows, [String? status]) => rows
      .where((r) => status == null || r['status'] == status)
      .fold(0, (a, r) => a + (r['amount_halalas'] as int));
  return OrderDetail(
    order: Order.fromJson(order),
    items: [for (final j in items) OrderItem.fromJson(j)],
    issues: [for (final j in issues) ItemIssue.fromJson(j)],
    events: [for (final j in events) OrderEvent.fromJson(j)],
    complaints: [for (final j in complaints) Complaint.fromJson(j)],
    paid: sum(payments),
    refundPending: sum(refunds, 'pending'),
    refunded: sum(refunds, 'succeeded'),
    approved: order['confirmed_revision'] != null,
  );
}

Stream<void> _changes(SupabaseClient db, List<String> tables) {
  late final StreamController<void> controller;
  RealtimeChannel? channel;
  controller = StreamController<void>(
    onListen: () {
      channel = db.channel('changes-${identityHashCode(controller)}');
      for (final table in tables) {
        channel!.onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: table,
          callback: (_) => controller.add(null),
        );
      }
      channel!.subscribe((status, _) {
        // After a reconnect something may have been missed.
        if (status == RealtimeSubscribeStatus.subscribed) controller.add(null);
      });
    },
    onCancel: () => channel == null ? null : db.removeChannel(channel!),
  );
  return controller.stream;
}

class SupabaseCustomerRepository implements CustomerRepository {
  SupabaseCustomerRepository(this._db);
  final SupabaseClient _db;

  String get _me =>
      _db.auth.currentUser?.id ?? (throw const AppError('session_expired'));

  @override
  Future<List<Address>> addresses() => guard(() async {
    final rows = await _db
        .from('addresses')
        .select()
        .eq('customer_id', _me)
        .isFilter('deleted_at', null)
        .order('created_at');
    return [for (final j in rows) Address.fromJson(j)];
  });

  @override
  Future<void> addAddress(Address address) =>
      guard(() => _db.from('addresses').upsert(address.toJson()));

  @override
  Future<void> deleteAddress(String id) => guard(
    () => _db
        .from('addresses')
        .update({'deleted_at': DateTime.now().toUtc().toIso8601String()})
        .eq('id', id),
  );

  @override
  Future<List<PickupSlot>> slots(String zoneId) => guard(() async {
    final rows = await _db.rpc<List<dynamic>>(
      'available_slots',
      params: {'p_zone_id': zoneId, 'p_days': 7},
    );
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
    required PaymentMethod method,
    String? notes,
    String? businessId,
  }) => guard(() async {
    final result = await _db.rpc<Json>(
      'book_order',
      params: {
        'p_order_id': orderId,
        'p_service_id': serviceId,
        'p_items': [
          for (final e in quantities.entries)
            {'item_type_id': e.key, 'quantity': e.value},
        ],
        'p_address_id': addressId,
        'p_slot_id': slot.slotId,
        'p_pickup_date': slot.date,
        'p_price_list_id': priceListId,
        'p_payment_method': method.wire,
        'p_notes': (notes?.trim().isEmpty ?? true) ? null : notes!.trim(),
        'p_organization_id': businessId,
      },
    );
    return result['order_number'] as String;
  });

  @override
  Future<List<Place>> searchPlaces(
    String query,
    GeoPoint near, {
    required bool arabic,
  }) => guard(() async {
    final result = await _db.functions.invoke(
      'places',
      body: {
        'action': 'search',
        'query': query,
        'lang': arabic ? 'ar' : 'en',
        'latitude': near.latitude,
        'longitude': near.longitude,
      },
    );
    return [
      for (final j in jsonList((result.data as Json)['places']))
        Place.fromJson(j),
    ];
  });

  @override
  Future<PinInfo> describePin(GeoPoint point, {required bool arabic}) async {
    final (zone, guess) = await (
      guard(
        () => _db.rpc<String?>(
          'zone_at',
          params: {
            'p_latitude': point.latitude,
            'p_longitude': point.longitude,
          },
        ),
      ),
      // Only a convenience: without it the address is typed by hand.
      guard<Json>(() async {
        final result = await _db.functions.invoke(
          'places',
          body: {
            'action': 'reverse',
            'lang': arabic ? 'ar' : 'en',
            'latitude': point.latitude,
            'longitude': point.longitude,
          },
        );
        return result.data as Json;
      }).onError<AppError>((_, _) => const {}),
    ).wait;
    return PinInfo(
      zoneId: zone,
      district: '${guess['district'] ?? ''}',
      street: '${guess['street'] ?? ''}',
    );
  }

  @override
  Future<Business?> business() => guard(() async {
    final row = await _db
        .from('organizations')
        .select('id, name, cr_number, vat_number')
        .eq('owner_id', _me)
        .maybeSingle();
    return row == null ? null : Business.fromJson(row);
  });

  @override
  Future<void> saveBusiness({
    required String name,
    required String crNumber,
    String? vatNumber,
  }) => guard(() async {
    final values = {
      'name': name,
      'cr_number': crNumber,
      'vat_number': vatNumber,
    };
    final existing = await business();
    await (existing == null
        ? _db.from('organizations').insert({...values, 'owner_id': _me})
        : _db.from('organizations').update(values).eq('id', existing.id));
  });

  @override
  Future<TrackedOrder> track(String number, String phone) => guard(() async {
    final result = await _db.rpc<Json>(
      'track_order',
      params: {'p_order_number': number, 'p_phone': phone},
    );
    return switch (result['result']) {
      'found' => TrackedOrder.fromJson(result),
      'too_many_tries' => throw const AppError('too_many_tries'),
      _ => throw const AppError('order_not_found'),
    };
  });

  @override
  Future<List<Order>> orders() => guard(() async {
    final rows = await _db
        .from('orders')
        .select(_orderColumns)
        .eq('customer_id', _me)
        .order('created_at')
        .limit(100);
    return [for (final j in rows) Order.fromJson(j)];
  });

  @override
  Future<OrderDetail> order(String id) => guard(() => _loadOrder(_db, id));

  @override
  Stream<void> changes() =>
      _changes(_db, const ['orders', 'order_items', 'item_issues']);

  @override
  Future<void> cancel(String orderId) => _call('cancel_order', orderId);

  @override
  Future<void> confirm(String orderId, int revision) =>
      _call('confirm_order', orderId, {'p_revision': revision});

  @override
  Future<void> requestCorrection(String orderId, String note) =>
      _call('request_correction', orderId, {'p_note': note});

  Future<void> _call(String name, String orderId, [Json extra = const {}]) =>
      guard(
        () => _db.rpc<void>(name, params: {'p_order_id': orderId, ...extra}),
      );

  @override
  Future<void> decideIssue(String issueId, IssueDecision decision) => guard(
    () => _db.rpc<void>(
      'decide_issue',
      params: {'p_issue_id': issueId, 'p_decision': decision.wire},
    ),
  );

  @override
  Future<String> deliveryCode(String orderId) => guard(
    () =>
        _db.rpc<String>('issue_delivery_code', params: {'p_order_id': orderId}),
  );

  @override
  Future<void> complain(String id, String orderId, String message) => guard(
    () => _db.rpc<void>(
      'file_complaint',
      params: {'p_id': id, 'p_order_id': orderId, 'p_message': message},
    ),
  );

  @override
  Future<int> createPayment(String paymentId, String orderId) =>
      guard(() async {
        final r = await _db.functions.invoke(
          'create-payment',
          body: {'payment_id': paymentId, 'order_id': orderId},
        );
        return (r.data as Json)['amount_halalas'] as int;
      });

  @override
  Future<bool> verifyPayment(String paymentId, String providerPaymentId) =>
      guard(() async {
        final r = await _db.functions.invoke(
          'verify-payment',
          body: {
            'payment_id': paymentId,
            'provider_payment_id': providerPaymentId,
          },
        );
        return (r.data as Json)['status'] == 'paid';
      });
}

class SupabasePhotoRepository implements PhotoRepository {
  SupabasePhotoRepository(this._db);
  final SupabaseClient _db;

  @override
  Future<Uri> link(String path, {bool issue = false}) => guard(
    () async => Uri.parse(
      await _db.storage
          .from(issue ? 'issue-photos' : 'item-photos')
          .createSignedUrl(path, 300),
    ),
  );
}

class SupabaseRiderRepository implements RiderRepository, CaptureBackend {
  SupabaseRiderRepository(this._db);
  final SupabaseClient _db;

  Future<void> _call(String name, Json params) =>
      guard(() => _db.rpc<void>(name, params: params));

  @override
  Future<List<RiderJob>> jobs() => guard(() async {
    final me =
        _db.auth.currentUser?.id ?? (throw const AppError('session_expired'));
    final rows = await _db
        .from('rider_jobs')
        .select(
          'id, kind, orders($_orderColumns, '
          'profiles!orders_customer_id_fkey(full_name, phone))',
        )
        .eq('rider_id', me)
        .eq('status', 'active')
        .order('created_at', ascending: true);
    return [
      for (final j in rows)
        if (j['orders'] != null) RiderJob.fromJson(j),
    ]..sort((a, b) {
      final day = a.order.pickupDate.compareTo(b.order.pickupDate);
      return day != 0
          ? day
          : (a.order.slotFrom ?? '').compareTo(b.order.slotFrom ?? '');
    });
  });

  @override
  Future<OrderDetail> order(String id) => guard(() => _loadOrder(_db, id));

  @override
  Stream<void> changes() => _changes(_db, const ['orders', 'rider_jobs']);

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
  Future<int> bagCount(String orderId) => guard(
    () async =>
        (await _db.from('bags').select('id').eq('order_id', orderId)).length,
  );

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
      guard(() => _db.rpc<int>('amount_due', params: {'p_order_id': orderId}));

  @override
  Future<int> recordCash(String paymentId, String orderId) => guard(
    () => _db.rpc<int>(
      'record_cash_payment',
      params: {'p_payment_id': paymentId, 'p_order_id': orderId},
    ),
  );

  @override
  Future<void> completeDelivery(String orderId, String code) async {
    final result = await guard(
      () => _db.rpc<Json>(
        'complete_delivery',
        params: {'p_order_id': orderId, 'p_code': digitsOnly(code)},
      ),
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
    () => _db.storage
        .from('item-photos')
        .uploadBinary(
          '$orderId/$itemId/$photoId.jpg',
          bytes,
          // The capture time travels with the file; other metadata is removed.
          fileOptions: FileOptions(
            contentType: 'image/jpeg',
            metadata: {'captured_at': capturedAt.toUtc().toIso8601String()},
          ),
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
