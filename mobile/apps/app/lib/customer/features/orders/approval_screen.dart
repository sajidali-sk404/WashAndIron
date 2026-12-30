import 'package:core/core.dart';
import 'package:design/design.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

import '../../state.dart';
import 'order_screen.dart';

/// Nothing is cleaned until this screen is confirmed. The revision sent is the
/// one of the list on screen, so the customer approves exactly what they saw.
class ApprovalScreen extends ConsumerWidget {
  const ApprovalScreen(this.id, {super.key});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.tr;
    ref.listen(orderProvider(id), (previous, next) {
      final (before, after) = (previous?.value?.order, next.value?.order);
      if (before == null || after == null) return;
      if (after.status != OrderStatus.awaitingConfirmation &&
          before.status == OrderStatus.awaitingConfirmation) {
        if (context.canPop()) context.pop();
      } else if (after.revision != before.revision) {
        showMessage(context, l.staleRevision);
      }
    });
    return Scaffold(
      appBar: AppBar(title: Text(l.needsApproval)),
      body: Loaded(
        value: ref.watch(orderProvider(id)),
        retry: () => ref.invalidate(orderProvider(id)),
        data: (d) => _Approval(d),
      ),
    );
  }
}

class _Approval extends ConsumerWidget {
  const _Approval(this.detail);
  final OrderDetail detail;

  Future<void> _run(WidgetRef ref, Future<void> Function() call) async {
    try {
      await call();
    } finally {
      // Also after a refusal: a changed list must be shown again.
      ref
        ..invalidate(orderProvider(detail.order.id))
        ..invalidate(ordersProvider);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.tr;
    final o = detail.order;
    final c = ref.watch(catalogueProvider).value;
    final repository = ref.read(customerRepositoryProvider);
    final open = o.status == OrderStatus.awaitingConfirmation;
    final counted = <String, int>{};
    for (final i in detail.items) {
      counted.update(i.itemTypeId, (n) => n + 1, ifAbsent: () => 1);
    }
    return PageBody(
      actions: [
        ValueRow(l.total, context.money(o.total), strong: true),
        ActionButton(
          label: l.confirmAll,
          onPressed: !open
              ? null
              : () async {
                  await _run(ref, () => repository.confirm(o.id, o.revision));
                  if (context.mounted) showMessage(context, l.approvedThanks);
                },
        ),
        ActionButton(
          label: l.somethingWrong,
          outlined: true,
          onPressed: !open
              ? null
              : () async {
                  final note = await askForText(
                    context,
                    title: l.somethingWrong,
                    hint: l.correctionHint,
                    action: l.sendCorrection,
                  );
                  if (note == null) return;
                  await _run(
                    ref,
                    () => repository.requestCorrection(o.id, note),
                  );
                },
        ),
      ],
      children: [
        Text(l.approveTitle, style: context.text.headlineMedium),
        Text(l.approveHint, style: context.text.bodyLarge),
        Panel(
          color: Brand.soft,
          child: Table(
            defaultVerticalAlignment: TableCellVerticalAlignment.middle,
            columnWidths: const {0: FlexColumnWidth(1.2)},
            children: [
              TableRow(
                children: [
                  const SizedBox(),
                  for (final h in [l.youEstimated, l.weCounted])
                    Text(
                      h,
                      textAlign: TextAlign.center,
                      style: context.text.labelMedium,
                    ),
                ],
              ),
              for (final type in {...o.estimate.keys, ...counted.keys})
                TableRow(
                  children: [
                    Text(
                      c?.itemType(type)?.name.of(arabic: context.isArabic) ??
                          '',
                      style: context.text.bodyLarge,
                    ),
                    for (final (n, own) in [
                      (o.estimate[type] ?? 0, false),
                      (counted[type] ?? 0, true),
                    ])
                      Text(
                        '$n',
                        textAlign: TextAlign.center,
                        style: context.text.titleMedium?.copyWith(
                          color: own && n != (o.estimate[type] ?? 0)
                              ? Brand.error
                              : null,
                        ),
                      ),
                  ],
                ),
            ],
          ),
        ),
        for (final i in detail.items)
          Panel(
            padding: const EdgeInsets.all(12),
            child: ItemRow(
              item: i,
              type: c?.itemType(i.itemTypeId),
              photoSize: 96,
            ),
          ),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ValueRow(l.subtotal, context.money(o.subtotal)),
              ValueRow(l.deliveryFee, context.money(o.deliveryFee)),
              ValueRow(l.total, context.money(o.total), strong: true),
              Text(l.includesVat, style: context.text.bodySmall),
            ],
          ),
        ),
      ],
    );
  }
}
