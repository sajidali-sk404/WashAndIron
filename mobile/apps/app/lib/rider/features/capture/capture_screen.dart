import 'dart:typed_data';

import 'package:core/core.dart';
import 'package:design/design.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

import '../../state.dart';
import '../jobs/pickup_screen.dart';
import 'camera_pane.dart';
import 'upload_queue.dart';

/// Shutter, item type, save: three taps for a normal item, and the camera opens
/// again for the next one. With [itemId] it changes an item already listed.
class CaptureScreen extends ConsumerStatefulWidget {
  const CaptureScreen({required this.orderId, this.itemId, super.key});
  final String orderId;
  final String? itemId;
  @override
  ConsumerState<CaptureScreen> createState() => _CaptureScreenState();
}

class _CaptureScreenState extends ConsumerState<CaptureScreen> {
  TakePhoto? _take;
  Uint8List? _photo;
  bool _countOnly = false;
  bool _camera = true;
  String? _type;
  final _conditions = <ItemCondition>{};
  final _note = TextEditingController();
  OrderItem? _server;
  LocalItem? _local;

  bool get _editing => widget.itemId != null;

  @override
  void initState() {
    super.initState();
    if (!_editing) return;
    _camera = false;
    _server = ref
        .read(orderProvider(widget.orderId))
        .value
        ?.items
        .where((i) => i.id == widget.itemId)
        .firstOrNull;
    _local = ref
        .read(localItemsProvider(widget.orderId))
        .value
        ?.where((i) => i.row.id == widget.itemId)
        .firstOrNull;
    final d = _current;
    if (d == null) return;
    _type = d.itemTypeId;
    _countOnly = d.countOnly;
    _conditions.addAll(d.conditions);
    _note.text = d.note ?? '';
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  /// The item as it was when this screen opened.
  ItemDraft? get _current =>
      _local?.draft ??
      (_server == null
          ? null
          : ItemDraft(
              itemTypeId: _server!.itemTypeId,
              conditions: _server!.conditions,
              note: _server!.conditionNote,
              countOnly: _server!.countOnly,
            ));

  Future<void> _shoot() async {
    final raw = await _take!();
    final photo = await ref.read(photoProcessorProvider)(raw);
    if (!mounted) return;
    setState(() {
      _photo = photo;
      _camera = false;
      _countOnly = false;
    });
  }

  Future<void> _save() async {
    final queue = ref.read(uploadQueueProvider);
    final note = _note.text.trim();
    final draft = ItemDraft(
      itemTypeId: _type!,
      conditions: [
        for (final c in ItemCondition.values)
          if (_conditions.contains(c)) c,
      ],
      note: note.isEmpty ? null : note,
      countOnly: _countOnly,
    );
    if (_editing) {
      await queue.edit(widget.orderId, widget.itemId!, draft, photo: _photo);
      if (mounted) context.pop();
      return;
    }
    await queue.capture(widget.orderId, draft, photo: _photo);
    if (!mounted) return;
    showMessage(context, context.tr.photoSaved);
    setState(() {
      _photo = null;
      _countOnly = false;
      _camera = true;
      _type = null;
      _conditions.clear();
      _note.clear();
    });
  }

  Future<void> _remove() async {
    final l = context.tr;
    if (!await confirmDialog(
      context,
      title: l.discardQuestion,
      confirm: l.remove,
      cancel: l.back,
    )) {
      return;
    }
    await ref
        .read(uploadQueueProvider)
        .remove(widget.orderId, widget.itemId!, _current!);
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) =>
      _camera ? _buildCamera(context) : _buildForm(context);

  Widget _buildCamera(BuildContext context) {
    final l = context.tr;
    return Scaffold(
      backgroundColor: Brand.navy,
      appBar: AppBar(title: Text(l.takePhoto)),
      body: Column(
        children: [
          Expanded(
            child: ref.watch(cameraProvider)((take) {
              if (mounted) setState(() => _take = take);
            }),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                spacing: 10,
                children: [
                  ActionButton(
                    label: l.takePhoto,
                    icon: Icons.photo_camera_rounded,
                    onPressed: _take == null ? null : _shoot,
                  ),
                  TextButton(
                    style: TextButton.styleFrom(foregroundColor: Brand.lime),
                    onPressed: () => setState(() {
                      _photo = null;
                      _countOnly = true;
                      _camera = false;
                    }),
                    child: Text('${l.countNoPhoto} · ${l.countHint}'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildForm(BuildContext context) {
    final l = context.tr;
    final ar = context.isArabic;
    final order = ref.watch(orderProvider(widget.orderId)).value?.order;
    final types =
        ref.watch(catalogueProvider).value?.offered(order?.serviceId ?? '') ??
        const <ItemType>[];
    final hasPhoto =
        _photo != null || _local?.photoId != null || _server?.photoPath != null;
    return PopScope(
      // Back from a fresh shot returns to the camera.
      canPop: _editing,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) setState(() => _camera = true);
      },
      child: Scaffold(
        appBar: AppBar(title: Text(_editing ? l.edit : l.addItem)),
        body: PageBody(
          actions: [
            ActionButton(
              label: l.saveItem,
              onPressed: _type == null || !(hasPhoto || _countOnly)
                  ? null
                  : _save,
            ),
          ],
          children: [
            Row(
              spacing: 14,
              children: [
                if (_photo != null)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: Image.memory(
                      _photo!,
                      width: 120,
                      height: 120,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const SizedBox.square(
                        dimension: 120,
                        child: ColoredBox(color: Brand.soft),
                      ),
                    ),
                  )
                else if (_local?.photoId != null)
                  LocalPhoto(_local!.photoId!, size: 120)
                else if (_server?.photoPath != null)
                  EvidencePhoto(
                    path: _server!.photoPath!,
                    name: l.itemType,
                    size: 120,
                  ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_countOnly && !hasPhoto)
                        Text(l.countedNoPhoto, style: context.text.titleMedium),
                      TextButton.icon(
                        onPressed: () => setState(() => _camera = true),
                        icon: const Icon(Icons.photo_camera_outlined),
                        label: Text(hasPhoto ? l.retake : l.takePhoto),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            Text(l.itemType, style: context.text.titleLarge),
            LayoutBuilder(
              builder: (context, box) {
                final scale = MediaQuery.textScalerOf(context).scale(1);
                final columns = (box.maxWidth / (92 * scale)).floor().clamp(
                  1,
                  6,
                );
                final width = (box.maxWidth - 8 * (columns - 1)) / columns;
                return Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final t in types)
                      SizedBox(
                        width: width,
                        child: ChoicePanel(
                          selected: t.id == _type,
                          onTap: () => setState(() => _type = t.id),
                          padding: const EdgeInsets.all(8),
                          child: Column(
                            spacing: 4,
                            children: [
                              GarmentTile(item: t, size: 48),
                              Text(
                                t.name.of(arabic: ar),
                                textAlign: TextAlign.center,
                                style: context.text.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
            Text(l.condition, style: context.text.titleLarge),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilterChip(
                  label: Text(l.condGood),
                  selected: _conditions.isEmpty,
                  onSelected: (_) => setState(_conditions.clear),
                ),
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
            TextField(
              controller: _note,
              maxLength: 500,
              decoration: InputDecoration(
                labelText: l.conditionNote,
                counterText: '',
              ),
            ),
            if (_editing)
              ActionButton(
                label: l.remove,
                outlined: true,
                danger: true,
                onPressed: _remove,
              ),
          ],
        ),
      ),
    );
  }
}
