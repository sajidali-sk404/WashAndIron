import 'dart:async';

import 'package:core/core.dart';
import 'package:design/design.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

import '../../state.dart';
import 'track_form.dart';

class OrdersScreen extends ConsumerWidget {
  const OrdersScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.tr;
    if (ref.watch(userIdProvider).value == null) {
      return PageBody(
        children: [
          Text(l.tabOrders, style: context.text.headlineMedium),
          const TrackForm(),
          Text(l.ordersGuest, style: context.text.bodyLarge),
          ActionButton(
            label: l.signInTitle,
            outlined: true,
            onPressed: () => context.push('/sign-in'),
          ),
        ],
      );
    }
    return Loaded(
      value: ref.watch(ordersProvider),
      retry: () => ref.invalidate(ordersProvider),
      data: (orders) => PageBody(
        onRefresh: () => ref.refresh(ordersProvider.future),
        children: [
          Text(l.tabOrders, style: context.text.headlineMedium),
          if (orders.isEmpty)
            EmptyState(
              message: l.ordersEmpty,
              icon: Icons.local_laundry_service_outlined,
              action: FilledButton(
                onPressed: () => context.go('/basket'),
                child: Text(l.startOrder),
              ),
            ),
          for (final o in orders)
            Panel(
              onTap: () => unawaited(context.push('/order/${o.id}')),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 8,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    runSpacing: 6,
                    spacing: 10,
                    children: [
                      Ltr(o.number, style: context.text.titleMedium),
                      StatusPill(o.status),
                    ],
                  ),
                  if (o.businessName != null)
                    Text(o.businessName!, style: context.text.titleSmall),
                  ValueRow(
                    Fmt.date(
                      DateTime.parse(o.pickupDate),
                      arabic: context.isArabic,
                    ),
                    context.money(o.total),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
