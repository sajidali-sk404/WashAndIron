import 'dart:async';

import 'package:core/core.dart';
import 'package:design/design.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

import '../../../rider/state.dart' show openerProvider;
import '../../state.dart';

class OrderScreen extends ConsumerWidget {
  const OrderScreen(this.id, {super.key});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.tr;
    final value = ref.watch(orderProvider(id));
    final number = value.value?.order.number;
    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 8,
          children: [
            Text(l.orderNumber),
            if (number != null) Flexible(child: Ltr(number)),
          ],
        ),
      ),
      body: Loaded(
        value: value,
        retry: () => ref.invalidate(orderProvider(id)),
        data: (d) => _Order(d),
      ),
    );
  }
}

class _Order extends ConsumerWidget {
  const _Order(this.detail);
  final OrderDetail detail;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.tr;
    final ar = context.isArabic;
    final o = detail.order;
    final c = ref.watch(catalogueProvider).value;
    final repository = ref.read(customerRepositoryProvider);
    void reload() => ref
      ..invalidate(orderProvider(o.id))
      ..invalidate(ordersProvider);

    final awaiting = o.status == OrderStatus.awaitingConfirmation;
    final canCancel =
        o.status == OrderStatus.booked || o.status == OrderStatus.riderAssigned;

    return PageBody(
      onRefresh: () => ref.refresh(orderProvider(o.id).future),
      actions: [
        if (awaiting)
          FilledButton(
            onPressed: () => unawaited(context.push('/order/${o.id}/approve')),
            child: Text(l.needsApproval),
          ),
      ],
      children: [
        for (final issue in detail.issues.where((i) => i.isOpen))
          _IssueCard(detail: detail, issue: issue, onDone: reload),
        if (o.status == OrderStatus.ready ||
            o.status == OrderStatus.outForDelivery)
          _CodeCard(o.id),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 14,
            children: [
              Text(l.progress, style: context.text.titleLarge),
              StatusTimeline(order: o, events: detail.events),
            ],
          ),
        ),
        _MoneyCard(detail, onPaid: reload),
        if (detail.items.isNotEmpty)
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                Text(l.yourItems, style: context.text.titleLarge),
                for (final i in detail.items)
                  ItemRow(
                    item: i,
                    type: c?.itemType(i.itemTypeId),
                    onHold: detail.openIssue(i.id) != null,
                  ),
              ],
            ),
          ),
        Panel(
          child: Column(
            children: [
              ValueRow(
                l.service,
                c?.service(o.serviceId)?.name.of(arabic: ar) ?? '',
              ),
              ValueRow(
                l.pickupTime,
                [
                  Fmt.date(DateTime.parse(o.pickupDate), arabic: ar),
                  if (o.slotFrom != null)
                    Fmt.slot(o.slotFrom!, o.slotTo!, arabic: ar),
                ].join('\n'),
              ),
              if (o.addressLine.isNotEmpty) ValueRow(l.address, o.addressLine),
            ],
          ),
        ),
        for (final x in detail.complaints)
          Panel(
            color: Brand.soft,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(x.message, style: context.text.bodyLarge),
                const SizedBox(height: 6),
                Text(
                  x.response == null
                      ? l.complaintSent
                      : '${l.complaintReply}: ${x.response}',
                  style: context.text.titleMedium,
                ),
              ],
            ),
          ),
        if (!o.status.isOpen)
          ActionButton(
            label: l.orderAgain,
            onPressed: () {
              final counts = <String, int>{};
              for (final i in detail.items.where((i) => !i.returned)) {
                counts.update(i.itemTypeId, (n) => n + 1, ifAbsent: () => 1);
              }
              final again = Basket(
                serviceId: o.serviceId,
                quantities: counts.isEmpty ? o.estimate : counts,
              );
              ref
                  .read(orderKindProvider.notifier)
                  .choose(
                    o.businessName == null
                        ? OrderKind.personal
                        : OrderKind.business,
                  );
              ref
                  .read(basketProvider.notifier)
                  .replace(c == null ? again : again.fitTo(c));
              context.go('/basket');
            },
          ),
        if (o.status == OrderStatus.delivered || detail.approved)
          ActionButton(
            label: l.reportProblem,
            outlined: true,
            onPressed: () async {
              final text = await askForText(
                context,
                title: l.reportProblem,
                hint: l.complaintHint,
                action: l.send,
                maxLength: 2000,
              );
              if (text == null) return;
              await repository.complain(newId(), o.id, text);
              reload();
              if (context.mounted) showMessage(context, l.complaintSent);
            },
          ),
        if (canCancel)
          ActionButton(
            label: l.cancelOrder,
            outlined: true,
            danger: true,
            onPressed: () async {
              if (!await confirmDialog(
                context,
                title: l.cancelQuestion,
                confirm: l.cancelOrder,
                cancel: l.keepOrder,
              )) {
                return;
              }
              try {
                await repository.cancel(o.id);
              } finally {
                reload();
              }
            },
          ),
      ],
    );
  }
}

/// One item with its photo, condition and price.
class ItemRow extends StatelessWidget {
  const ItemRow({
    required this.item,
    required this.type,
    this.onHold = false,
    this.photoSize = 72,
    super.key,
  });
  final OrderItem item;
  final ItemType? type;
  final bool onHold;
  final double photoSize;
  @override
  Widget build(BuildContext context) {
    final l = context.tr;
    final name = type?.name.of(arabic: context.isArabic) ?? '';
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (item.photoPath != null)
          EvidencePhoto(path: item.photoPath!, name: name, size: photoSize)
        else
          GarmentTile(item: type, size: photoSize),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 2,
            children: [
              Text(name, style: context.text.titleMedium),
              Text(
                conditionLine(l, item.conditions, item.conditionNote),
                style: context.text.bodySmall?.copyWith(
                  color: item.conditions.isEmpty ? Brand.muted : Brand.error,
                ),
              ),
              if (item.countOnly && item.photoPath == null)
                Text(l.countedNoPhoto, style: context.text.bodySmall),
              if (item.returned)
                Pill(l.returned, color: Brand.soft)
              else if (onHold)
                Pill(l.onHold),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Text(
          context.money(item.unitPrice),
          style: context.text.titleMedium?.copyWith(
            decoration: item.returned ? TextDecoration.lineThrough : null,
          ),
        ),
      ],
    );
  }
}

class _IssueCard extends ConsumerWidget {
  const _IssueCard({
    required this.detail,
    required this.issue,
    required this.onDone,
  });
  final OrderDetail detail;
  final ItemIssue issue;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.tr;
    final item = detail.items.where((i) => i.id == issue.itemId).firstOrNull;
    final type = ref
        .watch(catalogueProvider)
        .value
        ?.itemType(item?.itemTypeId ?? '');
    final name = type?.name.of(arabic: context.isArabic) ?? '';
    final missing = issue.kind == IssueKind.missing;
    Future<void> decide(IssueDecision d) async {
      try {
        await ref.read(customerRepositoryProvider).decideIssue(issue.id, d);
      } finally {
        onDone();
      }
    }

    return Panel(
      color: Brand.lime,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Text(l.issueTitle, style: context.text.titleLarge),
          Text(
            '$name: ${switch (issue.kind) {
              IssueKind.stain => l.issueStain,
              IssueKind.tear => l.issueTear,
              IssueKind.damage => l.issueDamage,
              IssueKind.missing => l.issueMissing,
              _ => l.issueOther,
            }}'
            '${issue.note == null ? '' : '. ${issue.note}'}',
            style: context.text.bodyLarge,
          ),
          if (item?.photoPath != null || issue.photoPaths.isNotEmpty)
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                if (item?.photoPath != null)
                  EvidencePhoto(path: item!.photoPath!, name: name),
                for (final p in issue.photoPaths)
                  EvidencePhoto(path: p, name: name, issue: true),
              ],
            ),
          Text(l.issueRest, style: context.text.bodyMedium),
          ActionButton(
            label: missing ? l.continueWithout : l.cleanAnyway,
            onPressed: () => decide(IssueDecision.proceed),
          ),
          ActionButton(
            label: missing ? l.removeFromBill : l.returnItem,
            outlined: true,
            onPressed: () => decide(IssueDecision.returnItem),
          ),
        ],
      ),
    );
  }
}

class _MoneyCard extends ConsumerStatefulWidget {
  const _MoneyCard(this.detail, {required this.onPaid});
  final OrderDetail detail;
  final VoidCallback onPaid;

  @override
  ConsumerState<_MoneyCard> createState() => _MoneyCardState();
}

class _MoneyCardState extends ConsumerState<_MoneyCard> {
  OrderDetail get detail => widget.detail;

  bool get _canPay =>
      detail.approved &&
      detail.due > 0 &&
      detail.order.status.isOpen &&
      detail.order.status != OrderStatus.awaitingConfirmation &&
      detail.order.status != OrderStatus.itemizing;

  @override
  void initState() {
    super.initState();
    // The app may have been closed while the payment page was open.
    if (_canPay) unawaited(Future.microtask(_check));
  }

  /// Quiet: the button says so when the person asks.
  Future<bool> _check() async {
    try {
      final paid = await ref
          .read(customerRepositoryProvider)
          .checkPayment(detail.order.id);
      if (paid && mounted) widget.onPaid();
      return paid;
    } on AppError {
      return false;
    }
  }

  Future<void> _pay() async {
    final page = await ref
        .read(customerRepositoryProvider)
        .startPayment(detail.order.id);
    if (!await ref.read(openerProvider)(page) && mounted) {
      showMessage(context, context.tr.cannotOpen);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Back from the payment page.
    ref.listen(resumeProvider, (_, _) {
      if (_canPay) unawaited(_check());
    });
    final l = context.tr;
    final o = detail.order;
    final counted = detail.items.isNotEmpty;
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 6,
        children: [
          Text(l.payTitle, style: context.text.titleLarge),
          if (counted) ValueRow(l.subtotal, context.money(o.subtotal)),
          ValueRow(l.deliveryFee, context.money(o.deliveryFee)),
          ValueRow(
            counted ? l.total : l.estimatedTotal,
            context.money(counted ? o.total : o.estimatedTotal),
            strong: true,
          ),
          Text(l.includesVat, style: context.text.bodySmall),
          if (detail.refundPending > 0)
            Text(l.refundPending(context.money(detail.refundPending))),
          if (detail.refunded > 0)
            Text(l.refunded(context.money(detail.refunded))),
          if (o.status != OrderStatus.cancelled && detail.approved)
            if (detail.due <= 0)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Pill(l.paid),
              )
            else if (_canPay) ...[
              Text(l.payOnPage, style: context.text.bodySmall),
              ActionButton(
                label: l.payNow(context.money(detail.due)),
                onPressed: _pay,
              ),
              ActionButton(
                label: l.checkPayment,
                outlined: true,
                onPressed: () async {
                  if (!await _check() && context.mounted) {
                    showMessage(context, l.notPaidYet);
                  }
                },
              ),
            ] else
              Text(
                l.dueOnDelivery(context.money(detail.due)),
                style: context.text.bodyLarge,
              ),
        ],
      ),
    );
  }
}

class _CodeCard extends ConsumerWidget {
  const _CodeCard(this.orderId);
  final String orderId;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.tr;
    final code = ref.watch(deliveryCodesProvider)[orderId];
    return Panel(
      color: Brand.lime,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          Text(l.codeTitle, style: context.text.titleLarge),
          Text(l.codeHint, style: context.text.bodyLarge),
          if (code != null)
            Center(
              child: FittedBox(
                child: Semantics(
                  // Read digit by digit.
                  label: code.split('').join(' '),
                  excludeSemantics: true,
                  child: Ltr(
                    code,
                    style: context.text.headlineMedium?.copyWith(
                      fontSize: 40,
                      letterSpacing: 10,
                    ),
                  ),
                ),
              ),
            ),
          ActionButton(
            label: code == null ? l.showCode : l.newCode,
            outlined: code != null,
            onPressed: () =>
                ref.read(deliveryCodesProvider.notifier).request(orderId),
          ),
        ],
      ),
    );
  }
}
