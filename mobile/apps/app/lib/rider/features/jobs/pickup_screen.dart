import 'dart:async';

import 'package:core/core.dart';
import 'package:design/design.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

import '../../app.dart';
import '../../state.dart';
import '../capture/upload_queue.dart';
import 'jobs_screen.dart';

class PickupScreen extends ConsumerWidget {
  const PickupScreen(this.orderId, {super.key});
  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(orderProvider(orderId));
    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 8,
          children: [
            Text(context.tr.pickup),
            if (value.value != null)
              Flexible(child: Ltr(value.value!.order.number)),
          ],
        ),
      ),
      body: Loaded(
        value: value,
        retry: () => ref.invalidate(orderProvider(orderId)),
        data: (d) => switch (d.order.status) {
          OrderStatus.riderAssigned
              when d.order.route == CaptureRoute.laundry =>
            _Message(
              d,
              icon: Icons.local_shipping_outlined,
              text: context.tr.bagsReceived,
            ),
          OrderStatus.riderAssigned => _ChooseRoute(d),
          OrderStatus.itemizing when d.order.route == CaptureRoute.door =>
            _Items(d),
          OrderStatus.awaitingConfirmation => _Waiting(d),
          OrderStatus.confirmed => _Message(
            d,
            icon: Icons.verified_rounded,
            text: context.tr.customerApproved,
          ),
          final s => _Message(
            d,
            icon: Icons.info_outline_rounded,
            text: statusName(context.tr, s),
          ),
        },
      ),
    );
  }
}

/// The customer's details for this order, when the job is in the list.
Widget? _jobCard(WidgetRef ref, String orderId) {
  final job = ref
      .watch(jobsProvider)
      .value
      ?.where((j) => j.order.id == orderId)
      .firstOrNull;
  return job == null ? null : JobCard(job);
}

class _Message extends ConsumerWidget {
  const _Message(this.detail, {required this.icon, required this.text});
  final OrderDetail detail;
  final IconData icon;
  final String text;
  @override
  Widget build(BuildContext context, WidgetRef ref) => PageBody(
    onRefresh: () => ref.refresh(orderProvider(detail.order.id).future),
    actions: [
      FilledButton(
        onPressed: () => context.go('/'),
        child: Text(context.tr.myJobs),
      ),
    ],
    children: [
      EmptyState(message: text, icon: icon),
      ?_jobCard(ref, detail.order.id),
    ],
  );
}

class _ChooseRoute extends ConsumerStatefulWidget {
  const _ChooseRoute(this.detail);
  final OrderDetail detail;
  @override
  ConsumerState<_ChooseRoute> createState() => _ChooseRouteState();
}

class _ChooseRouteState extends ConsumerState<_ChooseRoute> {
  bool _bags = false;
  final _seal = TextEditingController();

  /// Bag id to seal number. The ids stay the same when a request is repeated.
  final _seals = <String, String>{};

  @override
  void dispose() {
    _seal.dispose();
    super.dispose();
  }

  void _addSeal() {
    final code = normaliseDigits(_seal.text).trim();
    if (code.isEmpty || _seals.containsValue(code)) return;
    setState(() {
      _seals[newId()] = code;
      _seal.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = context.tr;
    final o = widget.detail.order;
    final repository = ref.read(riderRepositoryProvider);
    final c = ref.watch(catalogueProvider).value;
    Future<void> then(Future<void> call) async {
      try {
        await call;
      } finally {
        ref.invalidate(orderProvider(o.id));
      }
    }

    return PageBody(
      actions: _bags
          ? [
              ActionButton(
                label: l.receiveBags,
                onPressed: _seals.isEmpty
                    ? null
                    : () => then(repository.receiveBags(o.id, {..._seals})),
              ),
              TextButton(
                onPressed: () => setState(() => _bags = false),
                child: Text(l.back),
              ),
            ]
          : [
              ActionButton(
                label: l.photographNow,
                icon: Icons.photo_camera_rounded,
                onPressed: () => then(repository.startItemizing(o.id)),
              ),
              ActionButton(
                label: l.sealedBags,
                outlined: true,
                onPressed: () => setState(() => _bags = true),
              ),
            ],
      children: _bags
          ? [
              Text(l.sealedBags, style: context.text.headlineSmall),
              Text(l.sealHint, style: context.text.bodyLarge),
              TextField(
                controller: _seal,
                maxLength: 40,
                textDirection: TextDirection.ltr,
                onSubmitted: (_) => _addSeal(),
                decoration: InputDecoration(
                  labelText: l.sealNumber,
                  counterText: '',
                ),
              ),
              OutlinedButton(onPressed: _addSeal, child: Text(l.addSeal)),
              for (final e in _seals.entries)
                Panel(
                  padding: const EdgeInsetsDirectional.only(start: 16, end: 4),
                  child: Row(
                    children: [
                      const Icon(Icons.shopping_bag_outlined),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Ltr(e.value, style: context.text.titleMedium),
                      ),
                      IconButton(
                        tooltip: '${l.remove} ${e.value}',
                        onPressed: () => setState(() => _seals.remove(e.key)),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                ),
            ]
          : [
              ?_jobCard(ref, o.id),
              Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(l.estimateLabel, style: context.text.titleLarge),
                    for (final e in o.estimate.entries)
                      ValueRow(
                        c?.itemType(e.key)?.name.of(arabic: context.isArabic) ??
                            '',
                        '${e.value}',
                      ),
                  ],
                ),
              ),
              Text(l.atDoorTitle, style: context.text.titleLarge),
            ],
    );
  }
}

class _Waiting extends ConsumerWidget {
  const _Waiting(this.detail);
  final OrderDetail detail;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.tr;
    final o = detail.order;
    return PageBody(
      onRefresh: () => ref.refresh(orderProvider(o.id).future),
      actions: [
        if (o.route == CaptureRoute.door)
          ActionButton(
            label: l.fixList,
            outlined: true,
            onPressed: () async {
              try {
                await ref.read(riderRepositoryProvider).reopenItems(o.id);
              } finally {
                ref.invalidate(orderProvider(o.id));
              }
            },
          ),
      ],
      children: [
        EmptyState(
          message: l.waitingCustomer,
          icon: Icons.hourglass_top_rounded,
          action: Text(
            l.waitingCustomerHint,
            textAlign: TextAlign.center,
            style: context.text.bodySmall,
          ),
        ),
        Panel(
          child: ValueRow(
            l.itemCount(detail.items.length),
            context.money(o.total),
            strong: true,
          ),
        ),
        ?_jobCard(ref, o.id),
      ],
    );
  }
}

class _Items extends ConsumerStatefulWidget {
  const _Items(this.detail);
  final OrderDetail detail;
  @override
  ConsumerState<_Items> createState() => _ItemsState();
}

class _ItemsState extends ConsumerState<_Items> {
  /// The correction the rider says is done. A new one must be answered again.
  int? _fixedAt;

  @override
  Widget build(BuildContext context) {
    final l = context.tr;
    final d = widget.detail;
    final o = d.order;
    final c = ref.watch(catalogueProvider).value;
    final localValue = ref.watch(localItemsProvider(o.id));
    final local = {
      for (final i in localValue.value ?? const <LocalItem>[]) i.row.id: i,
    };
    // What is on the phone wins until the backend has confirmed it.
    final rows = [
      for (final i in d.items)
        if (!(local[i.id]?.row.removed ?? false)) (i.id, i, local[i.id]),
      for (final i in local.values)
        if (!i.row.removed && !d.items.any((x) => x.id == i.row.id))
          (i.row.id, null, i),
    ];
    final fixOpen = d.correctionNote != null && _fixedAt != d.events.length;
    final canSend =
        localValue.hasValue && local.isEmpty && rows.isNotEmpty && !fixOpen;
    void capture([String? item]) => unawaited(
      context.push(
        '/pickup/${o.id}/capture${item == null ? '' : '?item=$item'}',
      ),
    );

    return PageBody(
      onRefresh: () => ref.refresh(orderProvider(o.id).future),
      actions: [
        FilledButton.icon(
          onPressed: capture,
          icon: const Icon(Icons.photo_camera_rounded),
          label: Text(l.addItem),
        ),
        ActionButton(
          label: l.sendToCustomer,
          outlined: true,
          onPressed: !canSend
              ? null
              : () async {
                  try {
                    await ref.read(riderRepositoryProvider).submitItems(o.id);
                  } finally {
                    ref.invalidate(orderProvider(o.id));
                  }
                },
        ),
      ],
      children: [
        const WaitingBanner(),
        if (d.correctionNote != null)
          Panel(
            color: Brand.lime,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 10,
              children: [
                Text(l.customerAsked, style: context.text.titleLarge),
                Text(d.correctionNote!, style: context.text.bodyLarge),
                if (fixOpen)
                  FilledButton(
                    onPressed: () => setState(() => _fixedAt = d.events.length),
                    child: Text(l.fixDone),
                  )
                else
                  Text(l.fixDone, style: context.text.titleMedium),
              ],
            ),
          ),
        ValueRow(
          l.itemCount(rows.length),
          '${l.estimateLabel}: '
          '${o.estimate.values.fold(0, (a, b) => a + b)}',
          strong: true,
        ),
        for (final (id, server, mine) in rows)
          _ItemCard(
            key: ValueKey(id),
            server: server,
            local: mine,
            type: c?.itemType(mine?.row.itemTypeId ?? server!.itemTypeId),
            onEdit: () => capture(id),
          ),
      ],
    );
  }
}

class _ItemCard extends ConsumerWidget {
  const _ItemCard({
    required this.server,
    required this.local,
    required this.type,
    required this.onEdit,
    super.key,
  });
  final OrderItem? server;
  final LocalItem? local;
  final ItemType? type;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.tr;
    final name = type?.name.of(arabic: context.isArabic) ?? '';
    final draft = local?.draft;
    final conditions = draft?.conditions ?? server!.conditions;
    final note = draft == null ? server!.conditionNote : draft.note;
    final countOnly = draft?.countOnly ?? server!.countOnly;
    final error = local?.row.lastError;
    return Panel(
      onTap: onEdit,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          if (local?.photoId != null)
            LocalPhoto(local!.photoId!)
          else if (server?.photoPath != null)
            EvidencePhoto(path: server!.photoPath!, name: name, size: 72)
          else
            GarmentTile(item: type, size: 72),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                Text(name, style: context.text.titleMedium),
                Text(
                  conditionLine(l, conditions, note),
                  style: context.text.bodySmall?.copyWith(
                    color: conditions.isEmpty ? Brand.muted : Brand.error,
                  ),
                ),
                if (countOnly)
                  Text(l.countedNoPhoto, style: context.text.bodySmall),
                if (local == null)
                  Pill(l.uploaded, color: Brand.soft)
                else if (error == null || error == 'network')
                  Pill(l.waitingUpload)
                else
                  Text(
                    '${l.uploadProblem}: ${errorText(l, error)}',
                    style: context.text.labelMedium?.copyWith(
                      color: Brand.error,
                    ),
                  ),
              ],
            ),
          ),
          const Icon(Icons.edit_outlined, color: Brand.blue),
        ],
      ),
    );
  }
}

/// A photo that is still on this phone.
class LocalPhoto extends ConsumerWidget {
  const LocalPhoto(this.photoId, {this.size = 72, super.key});
  final String photoId;
  final double size;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bytes = ref.watch(localPhotoProvider(photoId)).value;
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: SizedBox.square(
        dimension: size,
        child: bytes == null
            ? const ColoredBox(color: Brand.soft)
            : Image.memory(
                bytes,
                fit: BoxFit.cover,
                cacheWidth: (size * 3).round(),
                errorBuilder: (_, _, _) => const ColoredBox(color: Brand.soft),
              ),
      ),
    );
  }
}
