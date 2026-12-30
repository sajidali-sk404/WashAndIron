import 'dart:async';

import 'package:core/core.dart';
import 'package:design/design.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

import '../rider/state.dart' show openerProvider;
import '../role.dart';
import 'common.dart';
import 'state.dart';

class DeskOrderScreen extends ConsumerStatefulWidget {
  const DeskOrderScreen(this.id, {super.key});
  final String id;
  @override
  ConsumerState<DeskOrderScreen> createState() => _DeskOrderScreenState();
}

class _DeskOrderScreenState extends ConsumerState<DeskOrderScreen> {
  @override
  Widget build(BuildContext context) {
    final l = context.tr;
    final id = widget.id;
    final role = ref.watch(accountProvider).value?.role ?? StaffRole.unknown;
    return StaffPage(
      title: l.dashNumber,
      body: Loaded(
        value: ref.watch(deskOrderProvider(id)),
        retry: () => ref.invalidate(deskOrderProvider(id)),
        data: (d) => PageBody(
          onRefresh: () => ref.refresh(deskOrderProvider(id).future),
          children: _children(d, Access.manages(role)),
        ),
      ),
    );
  }

  List<Widget> _children(DeskDetail d, bool manages) {
    final l = context.tr;
    final ar = context.isArabic;
    final o = d.detail.order;
    final actions = ref.read(staffActionsProvider.notifier);
    final catalogue = ref.watch(catalogueProvider).value;
    final canCancel =
        o.status == OrderStatus.booked ||
        o.status == OrderStatus.riderAssigned ||
        (o.route == CaptureRoute.door &&
            (o.status == OrderStatus.itemizing ||
                o.status == OrderStatus.awaitingConfirmation));
    final canInvoice =
        manages &&
        d.confirmed &&
        !d.invoices.any((i) => !i.creditNote) &&
        const [
          OrderStatus.confirmed,
          OrderStatus.received,
          OrderStatus.processing,
          OrderStatus.ready,
          OrderStatus.outForDelivery,
          OrderStatus.delivered,
        ].contains(o.status);
    final (lat, lng) = (o.address['latitude'], o.address['longitude']);
    Future<void> open(Uri uri) async {
      if (!await ref.read(openerProvider)(uri) && mounted) {
        showMessage(context, l.cannotOpen);
      }
    }

    return [
      Spread([
        Ltr(o.number, style: context.text.headlineSmall),
        StatusPill(o.status),
      ]),
      Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ValueRow(l.dashBranch, context.name(d.order.branch)),
            if (d.business case final b?) ...[
              ValueRow(l.bizBadge, b.name),
              ValueRow(l.bizCr, b.crNumber),
              if (b.vatNumber case final vat?) ValueRow(l.bizVat, vat),
            ],
            ValueRow(l.dashCustomer, d.customerName ?? l.dashNoDetails),
            if (d.customerPhone case final phone?)
              ActionButton(
                label: '${l.call}  \u2066$phone\u2069',
                outlined: true,
                icon: Icons.call_rounded,
                onPressed: () => open(Uri(scheme: 'tel', path: phone)),
              ),
            ValueRow(l.address, o.addressLine),
            if (lat != null && lng != null)
              TextButton(
                onPressed: () => unawaited(
                  open(
                    Uri.https('www.google.com', '/maps/search/', {
                      'api': '1',
                      'query': '$lat,$lng',
                    }),
                  ),
                ),
                child: Text(l.map),
              ),
            if (o.notes case final notes?) ValueRow(l.noteForRider, notes),
            ValueRow(l.service, context.name(d.order.service)),
            ValueRow(
              l.dashPickup,
              [
                Fmt.date(DateTime.parse(o.pickupDate), arabic: ar),
                if (o.slotFrom != null && o.slotTo != null)
                  Fmt.slot(o.slotFrom!, o.slotTo!, arabic: ar),
              ].join('\n'),
            ),
            for (final e in d.riders.entries)
              ValueRow(
                '${l.dashRider}: ${e.key == JobKind.pickup ? l.dashPickup : l.dispatchDeliveryJob}',
                e.value.isEmpty ? l.dashNoRider : e.value,
              ),
            if (d.cancelReason case final reason?)
              ValueRow(l.dashCancelReason, reason),
          ],
        ),
      ),
      if (manages) ...[
        Heading(l.yourItems),
        for (final item in d.detail.items)
          Panel(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 12,
              children: [
                if (item.photoPath case final path?)
                  EvidencePhoto(
                    path: path,
                    name: context.name(
                      catalogue?.itemType(item.itemTypeId)?.name,
                    ),
                  ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 4,
                    children: [
                      Text(
                        context.name(
                          catalogue?.itemType(item.itemTypeId)?.name,
                        ),
                        style: context.text.titleMedium,
                      ),
                      Text(
                        conditionLine(l, item.conditions, item.conditionNote),
                      ),
                      if (item.countOnly) Text(l.countedNoPhoto),
                      if (item.returned) Text(l.returned),
                      for (final issue in d.detail.issues.where(
                        (i) => i.itemId == item.id,
                      )) ...[
                        Text(
                          [
                            issueName(l, issue.kind),
                            ?issue.note,
                            if (issue.isOpen) l.onHold,
                          ].join(' · '),
                          style: const TextStyle(color: Brand.error),
                        ),
                        for (final path in issue.photoPaths)
                          EvidencePhoto(
                            path: path,
                            name: issueName(l, issue.kind),
                            issue: true,
                          ),
                      ],
                    ],
                  ),
                ),
                Text(context.money(item.unitPrice)),
              ],
            ),
          ),
        Panel(
          child: Column(
            children: [
              ValueRow(l.deliveryFee, context.money(o.deliveryFee)),
              ValueRow(l.total, context.money(o.total), strong: true),
              if (d.detail.paid > 0)
                ValueRow(l.paid, context.money(d.detail.paid)),
              for (final i in d.invoices)
                ValueRow(
                  '${i.creditNote ? l.dashCreditNote : l.dashInvoice} · ${switch (i.status) {
                    'issued' => l.dashInvoiceIssued,
                    'failed' => l.dashInvoiceFailed,
                    _ => l.dashInvoiceRequested,
                  }}',
                  context.money(i.amount),
                ),
            ],
          ),
        ),
        if (canInvoice)
          ActionButton(
            label: l.dashRequestInvoice,
            outlined: true,
            onPressed: () => actions.requestInvoice(o.id),
          ),
        if (d.detail.complaints.isNotEmpty) Heading(l.dashComplaints),
        for (final c in d.detail.complaints)
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                Text(c.message),
                if (c.response case final answer?)
                  Text(
                    '${l.dashAnswerLabel}: $answer',
                    style: context.text.bodySmall,
                  )
                else
                  ActionButton(
                    label: l.dashAnswer,
                    outlined: true,
                    onPressed: () async {
                      final text = await askForText(
                        context,
                        title: l.dashAnswerLabel,
                        hint: c.message,
                        action: l.dashAnswer,
                        maxLength: 2000,
                      );
                      if (text != null) {
                        await actions.answerComplaint(c.id, text);
                      }
                    },
                  ),
              ],
            ),
          ),
      ],
      Heading(l.dashHistory),
      Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 10,
          children: [
            for (final e in d.events)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(statusName(l, e.to), style: context.text.titleMedium),
                  if (e.note case final note?) Text(note),
                  Text(
                    '${e.by?.isNotEmpty ?? false ? e.by : l.dashSystem} · ${Fmt.moment(e.at, arabic: ar)}',
                    style: context.text.bodySmall,
                  ),
                ],
              ),
          ],
        ),
      ),
      if (canCancel)
        ActionButton(
          label: l.cancelOrder,
          outlined: true,
          danger: true,
          onPressed: () async {
            final reason = await askForText(
              context,
              title: l.cancelOrder,
              hint: l.dashCancelReason,
              action: l.cancelOrder,
            );
            if (reason != null) await actions.cancelOrder(o.id, reason);
          },
        ),
    ];
  }
}
