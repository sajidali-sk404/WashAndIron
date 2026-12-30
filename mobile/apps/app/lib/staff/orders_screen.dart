import 'dart:async';

import 'package:core/core.dart';
import 'package:design/design.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

import 'common.dart';
import 'order_screen.dart';
import 'state.dart';

class OrdersScreen extends ConsumerStatefulWidget {
  const OrdersScreen({super.key});
  @override
  ConsumerState<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends ConsumerState<OrdersScreen> {
  // Open orders first; a null status with `open` false means all.
  OrderFilter _filter = (status: null, open: true, search: '', page: 0);

  @override
  Widget build(BuildContext context) {
    final l = context.tr;
    final statuses = [...stepsFor(CaptureRoute.door), OrderStatus.cancelled];
    final tabs = <(String, OrderStatus?, bool)>[
      (l.dashOpen, null, true),
      (l.dashAll, null, false),
      for (final s in statuses) (statusName(l, s), s, false),
    ];
    final value = ref.watch(deskOrdersProvider(_filter));
    void page(int n) => setState(
      () => _filter = (
        status: _filter.status,
        open: _filter.open,
        search: _filter.search,
        page: n,
      ),
    );
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Column(
            spacing: 10,
            children: [
              SearchField(
                label: l.dashSearch,
                onSearch: (v) => setState(
                  () => _filter = (
                    status: null,
                    open: v.isEmpty,
                    search: v,
                    page: 0,
                  ),
                ),
              ),
              Choices(
                values: tabs,
                label: (t) => t.$1,
                selected: (t) => t.$2 == _filter.status && t.$3 == _filter.open,
                onSelect: (t) => setState(
                  () =>
                      _filter = (status: t.$2, open: t.$3, search: '', page: 0),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: Loaded(
            value: value,
            retry: () => ref.invalidate(deskOrdersProvider(_filter)),
            data: (data) => PageBody(
              onRefresh: () => ref.refresh(deskOrdersProvider(_filter).future),
              children: [
                if (data.orders.isEmpty) EmptyState(message: l.dashNone),
                for (final o in data.orders) DeskOrderCard(o),
                if (_filter.page > 0)
                  OutlinedButton(
                    onPressed: () => page(_filter.page - 1),
                    child: Text(l.dashPrev),
                  ),
                if (data.more)
                  OutlinedButton(
                    onPressed: () => page(_filter.page + 1),
                    child: Text(l.dashNextPage),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class DeskOrderCard extends StatelessWidget {
  const DeskOrderCard(this.entry, {this.footer, super.key});
  final DeskOrder entry;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final l = context.tr;
    final o = entry.order;
    return Panel(
      onTap: () => unawaited(push(context, DeskOrderScreen(o.id))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 6,
        children: [
          Spread([
            Ltr(o.number, style: context.text.titleLarge),
            StatusPill(o.status),
          ]),
          Text(
            o.businessName ?? entry.customerName ?? l.dashNoDetails,
            style: context.text.titleMedium,
          ),
          Text(
            '${context.name(entry.branch)} · ${context.name(entry.service)}',
            style: context.text.bodySmall,
          ),
          ValueRow(
            '${l.dashPickup}: ${Fmt.date(DateTime.parse(o.pickupDate), arabic: context.isArabic)}',
            context.money(o.total),
          ),
          if (entry.openIssues > 0)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Pill(l.onHold, color: Brand.error, textColor: Brand.white),
            ),
          ?footer,
        ],
      ),
    );
  }
}
