import 'package:core/core.dart';
import 'package:l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

import 'motion.dart';
import 'theme.dart';
import 'widgets.dart';

String statusName(AppLocalizations l, OrderStatus s) => switch (s) {
  OrderStatus.booked => l.sBooked,
  OrderStatus.riderAssigned => l.sRiderAssigned,
  OrderStatus.itemizing => l.sItemizing,
  OrderStatus.awaitingConfirmation => l.sAwaiting,
  OrderStatus.confirmed => l.sConfirmed,
  OrderStatus.received => l.sReceived,
  OrderStatus.processing => l.sProcessing,
  OrderStatus.ready => l.sReady,
  OrderStatus.outForDelivery => l.sOut,
  OrderStatus.delivered => l.sDelivered,
  OrderStatus.cancelled => l.sCancelled,
  OrderStatus.unknown => l.sUnknown,
};

class StatusPill extends StatelessWidget {
  const StatusPill(this.status, {super.key});
  final OrderStatus status;
  @override
  Widget build(BuildContext context) => Pill(
    statusName(context.tr, status),
    color: switch (status) {
      OrderStatus.awaitingConfirmation ||
      OrderStatus.ready ||
      OrderStatus.outForDelivery => Brand.lime,
      OrderStatus.cancelled => const Color(0xFFF7E3E0),
      _ => Brand.soft,
    },
    textColor: status == OrderStatus.cancelled ? Brand.error : Brand.navy,
  );
}

/// The steps for the order's own route.
List<OrderStatus> stepsFor(CaptureRoute? route) => route == CaptureRoute.laundry
    ? const [
        OrderStatus.booked,
        OrderStatus.riderAssigned,
        OrderStatus.received,
        OrderStatus.itemizing,
        OrderStatus.awaitingConfirmation,
        OrderStatus.confirmed,
        OrderStatus.processing,
        OrderStatus.ready,
        OrderStatus.outForDelivery,
        OrderStatus.delivered,
      ]
    : const [
        OrderStatus.booked,
        OrderStatus.riderAssigned,
        OrderStatus.itemizing,
        OrderStatus.awaitingConfirmation,
        OrderStatus.confirmed,
        OrderStatus.received,
        OrderStatus.processing,
        OrderStatus.ready,
        OrderStatus.outForDelivery,
        OrderStatus.delivered,
      ];

class StatusTimeline extends StatelessWidget {
  const StatusTimeline({required this.order, required this.events, super.key});
  final Order order;
  final List<OrderEvent> events;

  @override
  Widget build(BuildContext context) {
    if (order.status == OrderStatus.cancelled) {
      return Align(
        alignment: AlignmentDirectional.centerStart,
        child: StatusPill(order.status),
      );
    }
    final steps = stepsFor(order.route);
    final current = steps.indexOf(order.status);
    return Column(
      children: [
        for (final (i, step) in steps.indexed)
          Entrance(
            order: i,
            child: _Step(
              name: statusName(context.tr, step),
              at: i <= current
                  ? events.where((e) => e.to == step).lastOrNull?.at
                  : null,
              done:
                  i < current || step == OrderStatus.delivered && i == current,
              now: i == current,
              last: i == steps.length - 1,
            ),
          ),
      ],
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({
    required this.name,
    required this.at,
    required this.done,
    required this.now,
    required this.last,
  });
  final String name;
  final DateTime? at;
  final bool done;
  final bool now;
  final bool last;
  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      selected: now,
      checked: done,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Column(
              children: [
                Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: done
                        ? Brand.blue
                        : now
                        ? Brand.lime
                        : Brand.white,
                    border: Border.all(
                      width: 2,
                      color: done || now ? Brand.blue : Brand.line,
                    ),
                  ),
                  child: done
                      ? const Icon(
                          Icons.check_rounded,
                          size: 15,
                          color: Brand.white,
                        )
                      : null,
                ),
                if (!last)
                  Expanded(
                    child: Container(
                      width: 2,
                      color: done ? Brand.blue : Brand.line,
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: now
                          ? context.text.titleMedium
                          : context.text.bodyLarge?.copyWith(
                              color: done ? Brand.navy : Brand.muted,
                            ),
                    ),
                    if (at != null)
                      Text(
                        Fmt.moment(at!, arabic: context.isArabic),
                        style: context.text.bodySmall,
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
