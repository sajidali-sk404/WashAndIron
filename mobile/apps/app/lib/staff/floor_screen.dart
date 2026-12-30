import 'dart:async';

import 'package:core/core.dart';
import 'package:design/design.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

import 'common.dart';
import 'floor_order_screen.dart';
import 'state.dart';

class FloorScreen extends ConsumerStatefulWidget {
  const FloorScreen({super.key});
  @override
  ConsumerState<FloorScreen> createState() => _FloorScreenState();
}

class _FloorScreenState extends ConsumerState<FloorScreen> {
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final l = context.tr;
    const s = OrderStatus.riderAssigned;
    // What each column holds, for door orders and for sealed bags.
    final columns = <(String, List<OrderStatus>, List<OrderStatus>)>[
      (l.floorArriving, [OrderStatus.confirmed], [s]),
      (l.floorToList, [], [OrderStatus.received, OrderStatus.itemizing]),
      (l.floorWaiting, [], [OrderStatus.awaitingConfirmation]),
      (l.floorToClean, [OrderStatus.received], [OrderStatus.confirmed]),
      (l.floorCleaning, [OrderStatus.processing], [OrderStatus.processing]),
      (l.floorDone, [OrderStatus.ready], [OrderStatus.ready]),
    ];
    return Loaded(
      value: ref.watch(floorQueueProvider),
      retry: () => ref.invalidate(floorQueueProvider),
      data: (queue) => PageBody(
        onRefresh: () => ref.refresh(floorQueueProvider.future),
        children: [
          SearchField(
            label: l.floorScan,
            onSearch: (v) => setState(() => _search = v.toUpperCase()),
          ),
          for (final (title, door, laundry) in columns)
            ...() {
              final list = [
                for (final o in queue)
                  if (o.route != null &&
                      (o.route == CaptureRoute.laundry ? laundry : door)
                          .contains(o.status) &&
                      o.number.contains(_search))
                    o,
              ];
              return [
                Heading('$title (${list.length})'),
                for (final o in list)
                  Panel(
                    onTap: () =>
                        unawaited(push(context, FloorOrderScreen(o.id))),
                    child: Spread([
                      Ltr(o.number, style: context.text.titleLarge),
                      if (o.items > 0) Text(l.itemCount(o.items)),
                      if (o.holds > 0)
                        Pill(
                          l.floorHolds('${o.holds}'),
                          color: Brand.error,
                          textColor: Brand.white,
                        ),
                    ]),
                  ),
              ];
            }(),
        ],
      ),
    );
  }
}
