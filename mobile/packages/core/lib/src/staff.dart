// What the owner and branch staff see and do. The backend decides what each
// role may read and change; the screens only offer what it will accept.
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'api_client.dart';
import 'api_repositories.dart';
import 'errors.dart';
import 'models.dart';
import 'providers.dart';

LocalText? _names(Object? j) => j == null ? null : LocalText.from(j as Json);
DateTime _time(Object? v) => DateTime.parse(v as String);

/// An order as the desk sees it: owner, branch manager and dispatcher.
class DeskOrder {
  DeskOrder.fromJson(Json j)
    : order = Order.fromJson(j),
      branchId = j['branch_id'] as String,
      branch = _names(j['branches']),
      service = _names(j['services']),
      customerName = (j['profiles'] as Json?)?['full_name'] as String?,
      customerPhone = (j['profiles'] as Json?)?['phone'] as String?,
      openIssues = jsonList(j['item_issues'])
          .where((i) => i['decision'] == null)
          .length,
      _jobs = jsonList(j['rider_jobs']);
  final Order order;
  final String branchId;
  final LocalText? branch;
  final LocalText? service;
  final String? customerName;
  final String? customerPhone;
  final int openIssues;
  final List<Json> _jobs;

  /// The rider working on this kind of job now.
  String? rider(JobKind kind) =>
      _jobs
              .where((j) => j['kind'] == kind.wire && j['status'] == 'active')
              .firstOrNull?['rider_id']
          as String?;
}

class Rider {
  Rider.fromJson(Json j)
    : id = j['user_id'] as String,
      branchId = j['branch_id'] as String,
      name = '${j['full_name'] ?? ''}',
      jobs = j['jobs'] as int;
  final String id;
  final String branchId;
  final String name;
  final int jobs;
}

class Refund {
  Refund.fromJson(Json j)
    : id = j['id'] as String,
      amount = j['amount_halalas'] as int,
      pendingCash =
          j['status'] == 'pending' &&
          (j['payments'] as Json?)?['method'] == 'cash';
  final String id;
  final int amount;
  final bool pendingCash;
}

class Invoice {
  Invoice.fromJson(Json j)
    : creditNote = j['kind'] != 'invoice',
      status = j['status'] as String,
      amount = j['amount_halalas'] as int;
  final bool creditNote;
  final String status;
  final int amount;
}

class DeskEvent {
  DeskEvent(Json j, Map<String, String> names)
    : to = OrderStatus.parse(j['to_status']),
      at = _time(j['created_at']),
      note = j['note'] as String?,
      by = names[j['actor_id']];
  final OrderStatus to;
  final DateTime at;
  final String? note;
  final String? by;
}

class DeskDetail {
  DeskDetail(Json j, Map<String, String> names)
    : order = DeskOrder.fromJson({...j, 'profiles': null}),
      detail = orderDetailFromJson(j),
      customerName = names[j['customer_id']],
      business = j['business'] == null
          ? null
          : Business.fromJson({'id': '', ...j['business'] as Json}),
      cancelReason = j['cancel_reason'] as String?,
      refunds = [for (final r in jsonList(j['refunds'])) Refund.fromJson(r)],
      invoices = [for (final i in jsonList(j['invoices'])) Invoice.fromJson(i)],
      events = [
        for (final e in jsonList(j['order_events'])) DeskEvent(e, names),
      ],
      riders = {
        for (final r in jsonList(j['rider_jobs']))
          if (r['status'] != 'cancelled')
            JobKind.parse(r['kind']): names[r['rider_id']] ?? '',
      },
      confirmed = jsonList(j['confirmations']).isNotEmpty;
  final DeskOrder order;
  final OrderDetail detail;
  final String? customerName;
  String? customerPhone;
  final Business? business;
  final String? cancelReason;
  final List<Refund> refunds;
  final List<Invoice> invoices;
  final List<DeskEvent> events;
  final Map<JobKind, String> riders;
  final bool confirmed;
}

class FloorEntry {
  FloorEntry.fromJson(Json j)
    : id = j['order_id'] as String,
      number = j['order_number'] as String,
      status = OrderStatus.parse(j['status']),
      route = CaptureRoute.parse(j['capture_route']),
      items = j['items_count'] as int,
      holds = j['open_issues'] as int;
  final String id;
  final String number;
  final OrderStatus status;
  final CaptureRoute? route;
  final int items;
  final int holds;
}

class FloorItem {
  FloorItem.fromJson(Json j, List<Json> photos)
    : id = j['id'] as String,
      itemTypeId = j['item_type_id'] as String,
      conditions = ItemCondition.parseAll(j['conditions']),
      note = j['condition_note'] as String?,
      countOnly = j['count_only'] == true,
      returned = j['returned_at'] != null,
      photoPath = _latest(photos.where((p) => p['item_id'] == j['id']));
  final String id;
  final String itemTypeId;
  final List<ItemCondition> conditions;
  final String? note;
  final bool countOnly;
  final bool returned;
  final String? photoPath;

  /// The newest version of the main view.
  static String? _latest(Iterable<Json> photos) {
    final sorted = photos.toList()
      ..sort((a, b) {
        final view = (a['view_no'] as int).compareTo(b['view_no'] as int);
        return view != 0
            ? view
            : (b['version'] as int).compareTo(a['version'] as int);
      });
    return sorted.firstOrNull?['storage_path'] as String?;
  }
}

/// Never a name, phone number or address: laundry staff must not see them.
class FloorOrder {
  FloorOrder.fromJson(Json j)
    : id = j['order_id'] as String,
      number = j['order_number'] as String,
      status = OrderStatus.parse(j['status']),
      route = CaptureRoute.parse(j['capture_route']),
      correction = j['correction'] as String?,
      bags = {
        for (final b in jsonList(j['bags']))
          b['id'] as String: '${b['seal_code']}',
      },
      items = [
        for (final i in jsonList(j['items']))
          FloorItem.fromJson(i, jsonList(j['photos'])),
      ],
      issues = [for (final i in jsonList(j['issues'])) ItemIssue.fromJson(i)];
  final String id;
  final String number;
  final OrderStatus status;
  final CaptureRoute? route;
  final String? correction;
  final Map<String, String> bags;
  final List<FloorItem> items;
  final List<ItemIssue> issues;
}

class CustomerSummary {
  CustomerSummary.fromJson(Json j)
    : name = j['full_name'] as String?,
      phone = j['phone'] as String?,
      orders = j['orders'] as int;
  final String? name;
  final String? phone;
  final int orders;
}

class BranchReport {
  BranchReport.fromJson(Json j)
    : branch = _names(j['branch']),
      booked = j['orders_booked'] as int,
      delivered = j['orders_delivered'] as int,
      cancelled = j['orders_cancelled'] as int,
      sales = j['delivered_total_halalas'] as int;
  final LocalText? branch;
  final int booked;
  final int delivered;
  final int cancelled;
  final int sales;
}

/// A named row the owner switches on and off: a service, branch or area.
class SettingRow {
  SettingRow.fromJson(Json j)
    : id = j['id'] as String,
      name = LocalText.from(j),
      active = j['active'] as bool;
  final String id;
  final LocalText name;
  final bool active;
}

class PriceItem extends SettingRow {
  PriceItem.fromJson(super.j)
    : imagePath = j['image_path'] as String?,
      sortOrder = j['sort_order'] as int,
      super.fromJson();
  final String? imagePath;
  final int sortOrder;
}

/// Prices are keyed by (service id, item type id).
typedef Prices = Map<(String, String), int>;

class PriceListInfo {
  PriceListInfo.fromJson(Json j, Map<String, String> names)
    : id = j['id'] as String,
      deliveryFee = j['delivery_fee_halalas'] as int,
      from = _time(j['effective_from']),
      publisher = names[j['published_by']],
      prices = {
        for (final e in jsonList(j['price_list_entries']))
          (e['service_id'] as String, e['item_type_id'] as String):
              e['price_halalas'] as int,
      };
  final String id;
  final int deliveryFee;
  final DateTime from;
  final String? publisher;
  final Prices prices;
}

class PriceSettings {
  const PriceSettings({
    required this.services,
    required this.items,
    required this.lists,
  });
  final List<SettingRow> services;
  final List<PriceItem> items;

  /// Newest first.
  final List<PriceListInfo> lists;

  /// The list in force now.
  PriceListInfo? get current =>
      lists.where((l) => !l.from.isAfter(DateTime.now())).firstOrNull;
}

class Area extends SettingRow {
  Area.fromJson(super.j)
    : branchId = j['branch_id'] as String,
      zone = Zone.fromJson(j),
      super.fromJson();
  final String branchId;
  final Zone zone;
}

class SlotRow {
  SlotRow.fromJson(Json j)
    : id = j['id'] as String,
      branchId = j['branch_id'] as String,
      weekday = j['weekday'] as int,
      startsAt = j['starts_at'] as String,
      endsAt = j['ends_at'] as String,
      capacity = j['capacity'] as int,
      active = j['active'] as bool;
  final String id;
  final String branchId;

  /// 0 is Sunday.
  final int weekday;
  final String startsAt;
  final String endsAt;
  final int capacity;
  final bool active;
}

class PlacesSettings {
  const PlacesSettings({
    required this.branches,
    required this.areas,
    required this.slots,
  });
  final List<SettingRow> branches;
  final List<Area> areas;
  final List<SlotRow> slots;
}

class StaffMember {
  StaffMember.fromJson(Json j)
    : userId = j['user_id'] as String,
      role = StaffRole.parse(j['role']),
      active = j['active'] as bool,
      branchId = j['branch_id'] as String?,
      branch = _names(j['branches']),
      name = (j['profiles'] as Json?)?['full_name'] as String?,
      phone = (j['profiles'] as Json?)?['phone'] as String?;
  final String userId;
  final StaffRole role;
  final bool active;
  final String? branchId;
  final LocalText? branch;
  final String? name;
  final String? phone;
}

class Team {
  const Team(this.members, this.branches);
  final List<StaffMember> members;
  final Map<String, LocalText> branches;
}

abstract interface class StaffRepository {
  Stream<void> changes();

  Future<({List<DeskOrder> orders, bool more})> orders({
    OrderStatus? status,
    bool open = false,
    String search = '',
    int page = 0,
  });
  Future<({List<DeskOrder> orders, List<Rider> riders})> board();
  Future<DeskDetail> order(String id);
  Future<List<CustomerSummary>> customers(String search);

  /// Dates are `yyyy-mm-dd`, Riyadh days.
  Future<List<BranchReport>> report(String from, String to);
  Future<List<FloorEntry>> queue();
  Future<FloorOrder> floorOrder(String id);
  Future<PriceSettings> priceSettings();
  Future<PlacesSettings> places();
  Future<Team> team();

  /// One change, by the backend's name for it. Safe to repeat where the backend
  /// takes an id from the caller.
  Future<void> run(String action, Json params);

  /// `bucket/path`, as the backend's file routes expect it. Never overwrites.
  Future<void> upload(String path, Uint8List bytes, String contentType);
}

class ApiStaffRepository implements StaffRepository {
  ApiStaffRepository(this._api);
  final ApiClient _api;

  Future<T> _rpc<T>(String name, [Json params = const {}]) =>
      guard(() => _api.rpc<T>(name, params));

  @override
  Stream<void> changes() => _api.changes();

  @override
  Future<({List<DeskOrder> orders, bool more})> orders({
    OrderStatus? status,
    bool open = false,
    String search = '',
    int page = 0,
  }) async {
    final r = await _rpc<Json>('list_orders', {
      'status': status?.wire,
      'open': open,
      'search': search,
      'page': page,
    });
    return (
      orders: [for (final j in jsonList(r['orders'])) DeskOrder.fromJson(j)],
      more: r['more'] == true,
    );
  }

  @override
  Future<({List<DeskOrder> orders, List<Rider> riders})> board() async {
    final r = await _rpc<Json>('dispatch_board');
    return (
      orders: [for (final j in jsonList(r['orders'])) DeskOrder.fromJson(j)],
      riders: [for (final j in jsonList(r['riders'])) Rider.fromJson(j)],
    );
  }

  @override
  Future<DeskDetail> order(String id) => guard(() async {
    final j = await _api.rpc<Json>('order_detail', {'p_order_id': id});
    final people = jsonList(
      await _api.rpc<Object?>('names_of', {
        'ids': <String>{
          '${j['customer_id']}',
          for (final e in jsonList(j['order_events']))
            if (e['actor_id'] != null) '${e['actor_id']}',
          for (final r in jsonList(j['rider_jobs'])) '${r['rider_id']}',
        }.toList(),
      }),
    );
    return DeskDetail(j, {
        for (final p in people) p['id'] as String: '${p['full_name'] ?? ''}',
      })
      ..customerPhone =
          people.where((p) => p['id'] == j['customer_id']).firstOrNull?['phone']
              as String?;
  });

  @override
  Future<List<CustomerSummary>> customers(String search) async {
    final rows = await _rpc<Object?>('customers', {'search': search});
    return [for (final j in jsonList(rows)) CustomerSummary.fromJson(j)];
  }

  @override
  Future<List<BranchReport>> report(String from, String to) async {
    final rows = await _rpc<Object?>('report_summary', {
      'p_from': from,
      'p_to': to,
    });
    return [for (final j in jsonList(rows)) BranchReport.fromJson(j)];
  }

  @override
  Future<List<FloorEntry>> queue() async {
    final rows = await _rpc<Object?>('staff_order_queue');
    return [for (final j in jsonList(rows)) FloorEntry.fromJson(j)];
  }

  @override
  Future<FloorOrder> floorOrder(String id) async => FloorOrder.fromJson(
    await _rpc<Json>('staff_order_detail', {'p_order_id': id}),
  );

  @override
  Future<PriceSettings> priceSettings() async {
    final r = await _rpc<Json>('price_settings');
    final names = {
      for (final p in jsonList(r['names']))
        p['id'] as String: '${p['full_name'] ?? ''}',
    };
    return PriceSettings(
      services: [
        for (final j in jsonList(r['services'])) SettingRow.fromJson(j),
      ],
      items: [for (final j in jsonList(r['items'])) PriceItem.fromJson(j)],
      lists: [
        for (final j in jsonList(r['lists'])) PriceListInfo.fromJson(j, names),
      ],
    );
  }

  @override
  Future<PlacesSettings> places() async {
    final r = await _rpc<Json>('places');
    return PlacesSettings(
      branches: [
        for (final j in jsonList(r['branches'])) SettingRow.fromJson(j),
      ],
      areas: [for (final j in jsonList(r['zones'])) Area.fromJson(j)],
      slots: [for (final j in jsonList(r['slots'])) SlotRow.fromJson(j)],
    );
  }

  @override
  Future<Team> team() async {
    final r = await _rpc<Json>('staff_list');
    return Team(
      [for (final j in jsonList(r['staff'])) StaffMember.fromJson(j)],
      {
        for (final b in jsonList(r['branches']))
          b['id'] as String: LocalText.from(b),
      },
    );
  }

  @override
  Future<void> run(String action, Json params) => _rpc<Object?>(action, params);

  @override
  Future<void> upload(String path, Uint8List bytes, String contentType) =>
      guard(
        () => _api.upload(path, bytes, contentType: contentType),
        limit: const Duration(seconds: 90),
      );
}

final staffRepositoryProvider = Provider<StaffRepository>(
  (ref) => ApiStaffRepository(ref.watch(apiProvider)),
);
