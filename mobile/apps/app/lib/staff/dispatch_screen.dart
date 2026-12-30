import 'package:core/core.dart';
import 'package:design/design.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

import 'common.dart';
import 'orders_screen.dart';
import 'state.dart';

class DispatchScreen extends ConsumerStatefulWidget {
  const DispatchScreen({super.key});
  @override
  ConsumerState<DispatchScreen> createState() => _DispatchScreenState();
}

class _DispatchScreenState extends ConsumerState<DispatchScreen> {
  int _column = 0;

  @override
  Widget build(BuildContext context) {
    final l = context.tr;
    return Loaded(
      value: ref.watch(boardProvider),
      retry: () => ref.invalidate(boardProvider),
      data: (board) {
        final columns = [
          (
            l.dispatchPickups,
            [
              for (final o in board.orders)
                if (o.order.status == OrderStatus.booked) o,
            ],
          ),
          (
            l.dispatchDeliveries,
            [
              for (final o in board.orders)
                if (o.order.status == OrderStatus.ready) o,
            ],
          ),
          (
            l.dispatchRoad,
            [
              for (final o in board.orders)
                if (o.order.status == OrderStatus.outForDelivery ||
                    o.rider(JobKind.pickup) != null)
                  o,
            ],
          ),
        ];
        return PageBody(
          onRefresh: () => ref.refresh(boardProvider.future),
          children: [
            Choices(
              values: const [0, 1, 2],
              label: (i) => '${columns[i].$1} (${columns[i].$2.length})',
              selected: (i) => i == _column,
              onSelect: (i) => setState(() => _column = i),
            ),
            if (columns[_column].$2.isEmpty)
              EmptyState(message: l.dispatchNone),
            for (final o in columns[_column].$2)
              DeskOrderCard(o, footer: _rider(o, board.riders)),
          ],
        );
      },
    );
  }

  Widget? _rider(DeskOrder entry, List<Rider> all) {
    final l = context.tr;
    final status = entry.order.status;
    final kind = switch (status) {
      OrderStatus.booked || OrderStatus.riderAssigned => JobKind.pickup,
      OrderStatus.ready || OrderStatus.outForDelivery => JobKind.delivery,
      _ => null,
    };
    if (kind == null) return null;
    final riders = [
      for (final r in all)
        if (r.branchId == entry.branchId) r,
    ];
    final current = entry.rider(kind);
    final actions = ref.read(staffActionsProvider.notifier);
    if (riders.isEmpty) return Text(l.dispatchNoRiders);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        DropdownButtonFormField<String>(
          key: ValueKey('${entry.order.id}-$current'),
          isExpanded: true,
          initialValue: riders.any((r) => r.id == current) ? current : null,
          decoration: InputDecoration(labelText: l.dispatchChoose),
          items: [
            for (final r in riders)
              DropdownMenuItem(
                value: r.id,
                child: Text('${r.name} (${l.dispatchJobs('${r.jobs}')})'),
              ),
          ],
          onChanged: (rider) async {
            if (rider == null || rider == current) return;
            try {
              await actions.assignRider(entry.order.id, rider, kind);
            } on Object catch (error) {
              ref.invalidate(boardProvider);
              if (mounted) {
                showMessage(context, errorText(l, errorCode(error)));
              }
            }
          },
        ),
        if (status == OrderStatus.ready && current != null)
          ActionButton(
            label: l.dispatchSend,
            onPressed: () => actions.sendOut(entry.order.id),
          ),
      ],
    );
  }
}
