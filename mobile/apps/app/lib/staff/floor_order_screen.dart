import 'dart:async';
import 'dart:typed_data';

import 'package:core/core.dart';
import 'package:design/design.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

import '../rider/state.dart' show cameraProvider, photoProcessorProvider;
import '../role.dart';
import 'common.dart';
import 'state.dart';

/// Laundry work on one order. It shows no name, phone number or address.
class FloorOrderScreen extends ConsumerWidget {
  const FloorOrderScreen(this.id, {super.key});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.tr;
    // Only laundry staff may add pickup photos here.
    final canPhotograph =
        ref.watch(accountProvider).value?.role == StaffRole.laundryStaff;
    final actions = ref.read(staffActionsProvider.notifier);
    final catalogue = ref.watch(catalogueProvider).value;
    return StaffPage(
      title: l.dashFloor,
      body: Loaded(
        value: ref.watch(floorOrderProvider(id)),
        retry: () => ref.invalidate(floorOrderProvider(id)),
        data: (order) {
          final laundry = order.route == CaptureRoute.laundry;
          final status = order.status;
          final listing = laundry && status == OrderStatus.itemizing;
          final working = const [
            OrderStatus.confirmed,
            OrderStatus.received,
            OrderStatus.processing,
            OrderStatus.ready,
          ].contains(status);
          final held = order.issues.any((i) => i.isOpen);
          final unready = order.items.any(
            (i) => !i.countOnly && i.photoPath == null,
          );
          // (backend step, label, blocked)
          final next = switch (status) {
            OrderStatus.confirmed when !laundry => (
              'mark_received',
              l.floorReceive,
              false,
            ),
            OrderStatus.riderAssigned when laundry => (
              'mark_received',
              l.floorReceive,
              false,
            ),
            OrderStatus.received when laundry => (
              'start_itemizing',
              l.floorList,
              false,
            ),
            OrderStatus.itemizing when laundry => (
              'submit_items',
              l.floorSubmit,
              order.items.isEmpty || unready,
            ),
            OrderStatus.received ||
            OrderStatus.confirmed => ('start_processing', l.floorClean, false),
            OrderStatus.processing => ('mark_ready', l.floorReady, held),
            _ => null,
          };
          return PageBody(
            onRefresh: () => ref.refresh(floorOrderProvider(id).future),
            actions: [
              if (next != null)
                ActionButton(
                  label: next.$2,
                  onPressed: next.$3
                      ? null
                      : () => actions.moveOrder(order.id, next.$1),
                ),
              if (next != null && next.$3)
                Text(
                  held ? l.errItemOnHold : l.ePhotoMissing,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Brand.error),
                ),
              if (listing)
                ActionButton(
                  label: l.floorAddItem,
                  outlined: true,
                  icon: Icons.add_rounded,
                  onPressed: () => push(
                    context,
                    _AddItemScreen(order, canPhotograph: canPhotograph),
                  ),
                ),
            ],
            children: [
              Spread([
                Ltr(order.number, style: context.text.headlineSmall),
                StatusPill(status),
              ]),
              if (order.correction case final note?)
                Panel(
                  color: Brand.lime,
                  child: Text('${l.floorCorrection}: $note'),
                ),
              if (order.bags.isNotEmpty)
                Text('${l.floorBags}: ${order.bags.values.join(' · ')}'),
              if (status == OrderStatus.awaitingConfirmation) ...[
                Text(l.floorSent),
                if (laundry)
                  ActionButton(
                    label: l.floorTakeBack,
                    outlined: true,
                    onPressed: () =>
                        actions.moveOrder(order.id, 'request_correction'),
                  ),
              ],
              if (!laundry &&
                  const [
                    OrderStatus.booked,
                    OrderStatus.riderAssigned,
                    OrderStatus.itemizing,
                  ].contains(status))
                Text(l.floorWaitingRider),
              if (order.items.isNotEmpty)
                Heading(
                  l.itemCount(order.items.where((i) => !i.returned).length),
                ),
              if (working && order.items.isNotEmpty) Text(l.floorCompare),
              for (final item in order.items)
                _item(
                  context,
                  ref,
                  order,
                  item,
                  context.name(catalogue?.itemType(item.itemTypeId)?.name),
                  listing: listing,
                  working: working,
                  canPhotograph: canPhotograph,
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _item(
    BuildContext context,
    WidgetRef ref,
    FloorOrder order,
    FloorItem item,
    String name, {
    required bool listing,
    required bool working,
    required bool canPhotograph,
  }) {
    final l = context.tr;
    final actions = ref.read(staffActionsProvider.notifier);
    final issues = [
      for (final i in order.issues)
        if (i.itemId == item.id) i,
    ];
    final open = issues.any((i) => i.isOpen);
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              if (item.photoPath case final path?)
                EvidencePhoto(path: path, name: name, size: 110),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 4,
                  children: [
                    Text(name, style: context.text.titleMedium),
                    Text(conditionLine(l, item.conditions, item.note)),
                    if (item.countOnly)
                      Text(l.countedNoPhoto)
                    else if (item.photoPath == null)
                      Text(
                        l.floorNoPhotoYet,
                        style: const TextStyle(color: Brand.error),
                      ),
                    if (open)
                      Pill(
                        l.onHold,
                        color: Brand.error,
                        textColor: Brand.white,
                      ),
                    if (item.returned) Text(l.floorReturned),
                  ],
                ),
              ),
            ],
          ),
          for (final issue in issues) ...[
            Text([issueName(l, issue.kind), ?issue.note].join(': ')),
            for (final path in issue.photoPaths)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: EvidencePhoto(
                  path: path,
                  name: issueName(l, issue.kind),
                  issue: true,
                ),
              ),
            if (issue.isOpen && issue.kind == IssueKind.missing)
              ActionButton(
                label: l.floorFound,
                outlined: true,
                onPressed: () => actions.itemFound(issue.id),
              ),
          ],
          if (listing && canPhotograph && !item.countOnly)
            ActionButton(
              label: item.photoPath == null ? l.floorTakePhoto : l.floorRetake,
              outlined: true,
              icon: Icons.photo_camera_rounded,
              onPressed: () async {
                final photo = await takePhoto(context);
                if (photo != null) {
                  await actions.addPhoto(order.id, item.id, photo);
                }
              },
            ),
          if (listing)
            ActionButton(
              label: l.commonRemove,
              outlined: true,
              danger: true,
              onPressed: () => actions.removeItem(item.id),
            ),
          if (working && !open && !item.returned)
            TextButton(
              onPressed: () =>
                  unawaited(push(context, _IssueScreen(order.id, item.id))),
              child: Text(l.floorReport),
            ),
        ],
      ),
    );
  }
}

/// The in-app camera. There is no gallery: photos are evidence.
Future<Uint8List?> takePhoto(BuildContext context) => Navigator.of(context)
    .push<Uint8List>(MaterialPageRoute(builder: (_) => const _CameraScreen()));

class _CameraScreen extends ConsumerStatefulWidget {
  const _CameraScreen();
  @override
  ConsumerState<_CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends ConsumerState<_CameraScreen> {
  Future<Uint8List> Function()? _shutter;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Brand.navy,
    appBar: AppBar(title: Text(context.tr.floorTakePhoto)),
    body: PageCamera(
      camera: ref.watch(cameraProvider),
      onReady: (shutter) {
        if (mounted) setState(() => _shutter = shutter);
      },
    ),
    bottomNavigationBar: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: ActionButton(
          label: context.tr.takePhoto,
          icon: Icons.photo_camera_rounded,
          onPressed: _shutter == null
              ? null
              : () async {
                  final process = ref.read(photoProcessorProvider);
                  final photo = await process(await _shutter!());
                  if (context.mounted) Navigator.pop(context, photo);
                },
        ),
      ),
    ),
  );
}

/// Keeps one camera alive while the button below changes.
class PageCamera extends StatefulWidget {
  const PageCamera({required this.camera, required this.onReady, super.key});
  final Widget Function(ValueChanged<Future<Uint8List> Function()?>) camera;
  final ValueChanged<Future<Uint8List> Function()?> onReady;
  @override
  State<PageCamera> createState() => _PageCameraState();
}

class _PageCameraState extends State<PageCamera> {
  late final Widget _view = widget.camera(widget.onReady);
  @override
  Widget build(BuildContext context) => _view;
}

class _AddItemScreen extends ConsumerStatefulWidget {
  const _AddItemScreen(this.order, {required this.canPhotograph});
  final FloorOrder order;
  final bool canPhotograph;
  @override
  ConsumerState<_AddItemScreen> createState() => _AddItemScreenState();
}

class _AddItemScreenState extends ConsumerState<_AddItemScreen> {
  String? _type;
  late String? _bag = widget.order.bags.keys.firstOrNull;
  final _conditions = <ItemCondition>{};
  final _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _save(Uint8List? photo) async {
    await ref
        .read(staffActionsProvider.notifier)
        .addItem(
          orderId: widget.order.id,
          typeId: _type!,
          bagId: _bag,
          conditions: [..._conditions],
          note: _note.text,
          photo: photo,
        );
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.tr;
    return StaffPage(
      title: l.floorAddItem,
      body: Loaded(
        value: ref.watch(catalogueProvider),
        retry: () => ref.invalidate(catalogueProvider),
        data: (catalogue) => PageBody(
          actions: [
            if (widget.canPhotograph)
              ActionButton(
                label: l.floorAddPhoto,
                icon: Icons.photo_camera_rounded,
                onPressed: _type == null
                    ? null
                    : () async {
                        final photo = await takePhoto(context);
                        if (photo != null) await _save(photo);
                      },
              ),
            ActionButton(
              label: l.floorAddCount,
              outlined: true,
              onPressed: _type == null ? null : () => _save(null),
            ),
          ],
          children: [
            Heading(l.floorType),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final t in catalogue.itemTypes.where((t) => t.active))
                  ChoiceChip(
                    label: Text(context.name(t.name)),
                    selected: _type == t.id,
                    onSelected: (_) => setState(() => _type = t.id),
                  ),
              ],
            ),
            Heading(l.floorCondition),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final c in ItemCondition.values)
                  FilterChip(
                    label: Text(conditionName(l, c)),
                    selected: _conditions.contains(c),
                    onSelected: (on) => setState(
                      () => on ? _conditions.add(c) : _conditions.remove(c),
                    ),
                  ),
              ],
            ),
            if (widget.order.bags.length > 1) ...[
              Heading(l.floorBags),
              Choices(
                values: [...widget.order.bags.keys],
                label: (id) => widget.order.bags[id]!,
                selected: (id) => id == _bag,
                onSelect: (id) => setState(() => _bag = id),
              ),
            ],
            TextField(
              controller: _note,
              maxLength: 500,
              decoration: InputDecoration(
                labelText: '${l.floorNote} (${l.commonOptional})',
                counterText: '',
              ),
            ),
            Text(l.floorCountHint, style: context.text.bodySmall),
          ],
        ),
      ),
    );
  }
}

class _IssueScreen extends ConsumerStatefulWidget {
  const _IssueScreen(this.orderId, this.itemId);
  final String orderId;
  final String itemId;
  @override
  ConsumerState<_IssueScreen> createState() => _IssueScreenState();
}

class _IssueScreenState extends ConsumerState<_IssueScreen> {
  IssueKind _kind = IssueKind.stain;
  final _note = TextEditingController();
  Uint8List? _photo;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.tr;
    return StaffPage(
      title: l.floorReport,
      body: PageBody(
        actions: [
          ActionButton(
            label: l.floorSendProblem,
            onPressed: () async {
              await ref
                  .read(staffActionsProvider.notifier)
                  .reportIssue(
                    orderId: widget.orderId,
                    itemId: widget.itemId,
                    kind: _kind,
                    note: _note.text,
                    photo: _photo,
                  );
              if (context.mounted) Navigator.pop(context);
            },
          ),
        ],
        children: [
          Heading(l.floorProblem),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final k in IssueKind.values)
                if (k != IssueKind.unknown)
                  ChoiceChip(
                    label: Text(issueName(l, k)),
                    selected: _kind == k,
                    onSelected: (_) => setState(() => _kind = k),
                  ),
            ],
          ),
          TextField(
            controller: _note,
            maxLength: 500,
            decoration: InputDecoration(
              labelText: '${l.floorNote} (${l.commonOptional})',
              counterText: '',
            ),
          ),
          ActionButton(
            label: l.floorProblemPhoto,
            outlined: true,
            icon: _photo == null
                ? Icons.photo_camera_rounded
                : Icons.check_rounded,
            onPressed: () async {
              final photo = await takePhoto(context);
              if (photo != null && mounted) setState(() => _photo = photo);
            },
          ),
        ],
      ),
    );
  }
}
