import 'dart:typed_data';

import 'package:core/core.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'state.g.dart';

typedef OrderFilter = ({
  OrderStatus? status,
  bool open,
  String search,
  int page,
});

/// The repository, fetched again when the person changes or something moves.
StaffRepository _live(Ref ref) {
  ref.watch(userIdProvider.select((u) => u.value));
  final repository = ref.watch(staffRepositoryProvider);
  refreshOnChanges(ref, repository.changes());
  return repository;
}

@riverpod
Future<({List<DeskOrder> orders, bool more})> deskOrders(
  Ref ref,
  OrderFilter filter,
) => _live(ref).orders(
  status: filter.status,
  open: filter.open,
  search: filter.search,
  page: filter.page,
);

@riverpod
Future<({List<DeskOrder> orders, List<Rider> riders})> board(Ref ref) =>
    _live(ref).board();

@riverpod
Future<DeskDetail> deskOrder(Ref ref, String id) => _live(ref).order(id);

@riverpod
Future<List<CustomerSummary>> customers(Ref ref, String search) =>
    _live(ref).customers(search);

@riverpod
Future<List<BranchReport>> reports(Ref ref, String from, String to) =>
    _live(ref).report(from, to);

@riverpod
Future<List<FloorEntry>> floorQueue(Ref ref) => _live(ref).queue();

@riverpod
Future<FloorOrder> floorOrder(Ref ref, String id) => _live(ref).floorOrder(id);

@riverpod
Future<PriceSettings> priceSettings(Ref ref) => _live(ref).priceSettings();

@riverpod
Future<PlacesSettings> places(Ref ref) => _live(ref).places();

@riverpod
Future<Team> team(Ref ref) => _live(ref).team();

/// A picture from the phone's gallery, for the catalogue only. Pickup photos
/// come from the camera and nowhere else. Null when nothing was chosen.
@Riverpod(keepAlive: true)
Future<Uint8List?> Function() cataloguePicture(Ref ref) => () async {
  final file = await ImagePicker().pickImage(source: ImageSource.gallery);
  if (file == null) return null;
  return FlutterImageCompress.compressWithList(
    await file.readAsBytes(),
    minWidth: 600,
    minHeight: 600,
    quality: 82,
    format: CompressFormat.webp,
  );
};

/// Every change staff can make. The backend checks each one again.
@riverpod
class StaffActions extends _$StaffActions {
  @override
  void build() {}

  StaffRepository get _repository => ref.read(staffRepositoryProvider);

  Future<void> _run(String action, Json params) async {
    await _repository.run(action, params);
    _refresh();
  }

  void _refresh() {
    ref
      ..invalidate(deskOrdersProvider)
      ..invalidate(boardProvider)
      ..invalidate(deskOrderProvider)
      ..invalidate(floorQueueProvider)
      ..invalidate(floorOrderProvider)
      ..invalidate(priceSettingsProvider)
      ..invalidate(placesProvider)
      ..invalidate(teamProvider)
      ..invalidate(catalogueProvider);
  }

  Future<void> assignRider(String orderId, String riderId, JobKind kind) =>
      _run('assign_rider', {
        'p_order_id': orderId,
        'p_rider_id': riderId,
        'p_kind': kind.wire,
      });
  Future<void> sendOut(String orderId) =>
      _run('send_out_for_delivery', {'p_order_id': orderId});
  Future<void> cancelOrder(String orderId, String reason) =>
      _run('cancel_order', {'p_order_id': orderId, 'p_reason': reason});
  Future<void> requestInvoice(String orderId) =>
      _run('request_invoice', {'p_order_id': orderId});
  Future<void> answerComplaint(String id, String response) =>
      _run('close_complaint', {'p_id': id, 'p_response': response});

  /// `mark_received`, `start_itemizing`, `submit_items`, `request_correction`,
  /// `start_processing` or `mark_ready`.
  Future<void> moveOrder(String orderId, String step) =>
      _run(step, {'p_order_id': orderId});

  /// With a photo when [photo] is given. The item is saved first, so a failed
  /// upload leaves it on the list, asking for its photo again.
  Future<void> addItem({
    required String orderId,
    required String typeId,
    required List<ItemCondition> conditions,
    required String note,
    String? bagId,
    Uint8List? photo,
  }) async {
    final itemId = newId();
    await _run('upsert_item', {
      'p_item_id': itemId,
      'p_order_id': orderId,
      'p_item_type_id': typeId,
      'p_bag_id': bagId,
      'p_conditions': [for (final c in conditions) c.wire],
      'p_condition_note': note.trim().isEmpty ? null : note.trim(),
      'p_count_only': photo == null,
    });
    if (photo != null) await addPhoto(orderId, itemId, photo);
  }

  Future<void> addPhoto(String orderId, String itemId, Uint8List bytes) async {
    final photoId = newId();
    await _repository.upload(
      'item-photos/$orderId/$itemId/$photoId.jpg',
      bytes,
      'image/jpeg',
    );
    await _run('register_item_photo', {
      'p_photo_id': photoId,
      'p_item_id': itemId,
    });
  }

  Future<void> removeItem(String itemId) =>
      _run('remove_item', {'p_item_id': itemId});

  Future<void> reportIssue({
    required String orderId,
    required String itemId,
    required IssueKind kind,
    required String note,
    Uint8List? photo,
  }) async {
    final issueId = newId();
    await _run('report_issue', {
      'p_issue_id': issueId,
      'p_item_id': itemId,
      'p_kind': kind.wire,
      'p_note': note.trim().isEmpty ? null : note.trim(),
    });
    if (photo == null) return;
    final photoId = newId();
    await _repository.upload(
      'issue-photos/$orderId/$issueId/$photoId.jpg',
      photo,
      'image/jpeg',
    );
    await _run('register_issue_photo', {
      'p_photo_id': photoId,
      'p_issue_id': issueId,
    });
  }

  Future<void> itemFound(String issueId) =>
      _run('resolve_issue', {'p_issue_id': issueId});

  /// A new price list. Older lists and booked orders never change.
  Future<void> publishPrices({
    required int deliveryFee,
    required Prices prices,
    DateTime? from,
  }) async {
    final id = newId();
    final start = (from ?? DateTime.now()).toUtc().toIso8601String();
    await _repository.run('save_price_list', {
      'p_id': id,
      'p_name': start.substring(0, 10),
      'p_delivery_fee_halalas': deliveryFee,
      'p_effective_from': start,
      'p_entries': [
        for (final e in prices.entries)
          {
            'service_id': e.key.$1,
            'item_type_id': e.key.$2,
            'price_halalas': e.value,
          },
      ],
    });
    await _run('publish_price_list', {'p_id': id});
  }

  /// Adds or changes one row. Rows are switched off, never deleted.
  Future<void> saveSetting(String table, Json values, {bool add = false}) =>
      _run('save_setting', {
        'table': table,
        'mode': add ? 'add' : 'change',
        'values': {if (add) 'id': newId(), ...values},
      });

  Future<void> catalogueImage(String itemId, Uint8List webp) async {
    final path = '$itemId/${newId()}.webp';
    await _repository.upload('catalogue/$path', webp, 'image/webp');
    await saveSetting('item_types', {'id': itemId, 'image_path': path});
  }

  Future<void> createStaff({
    required String phone,
    required String name,
    required StaffRole role,
    String? branchId,
  }) => _run('create_staff', {
    'phone': phone,
    'full_name': name,
    'role': role.wire,
    'branch_id': role == StaffRole.owner ? null : branchId,
  });

  Future<void> updateStaff(
    String userId, {
    bool? active,
    StaffRole? role,
    String? branchId,
  }) => _run('update_staff', {
    'user_id': userId,
    'active': ?active,
    'role': ?role?.wire,
    if (role != null) 'branch_id': role == StaffRole.owner ? null : branchId,
  });
}
