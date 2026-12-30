import 'dart:async';

import 'package:core/core.dart';
import 'package:design/design.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

import '../../state.dart';

class BasketScreen extends ConsumerWidget {
  const BasketScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => Loaded(
    value: ref.watch(catalogueProvider),
    retry: () => ref.invalidate(catalogueProvider),
    data: (c) => _Basket(c),
  );
}

class _Basket extends ConsumerWidget {
  const _Basket(this.catalogue);
  final Catalogue catalogue;

  Future<void> _book(BuildContext context, WidgetRef ref) async {
    final auth = ref.read(authRepositoryProvider);
    final profile = auth.userId == null ? null : await auth.profile();
    if (profile?.phone == null || (profile!.fullName?.trim().isEmpty ?? true)) {
      if (context.mounted) unawaited(context.push('/sign-in?next=book'));
      return;
    }
    if (context.mounted) unawaited(context.push('/book'));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.tr;
    final ar = context.isArabic;
    final basket = ref.watch(basketProvider);
    final notifier = ref.read(basketProvider.notifier);
    final service = basket.serviceId ?? '';
    return PageBody(
      actions: [
        ValueRow(
          '${l.estimatedTotal} (${l.itemCount(basket.count)})',
          basket.isEmpty ? '-' : context.money(basket.total(catalogue)),
          strong: true,
        ),
        ActionButton(
          label: l.bookOrder,
          onPressed: basket.isEmpty ? null : () => _book(context, ref),
        ),
      ],
      children: [
        if (ref.watch(orderKindProvider) == OrderKind.business)
          Panel(
            color: Brand.lime,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ref.watch(businessProvider).value?.name ?? l.businessOrder,
                  style: context.text.titleMedium,
                ),
                TextButton(
                  onPressed: () => ref
                      .read(orderKindProvider.notifier)
                      .choose(OrderKind.personal),
                  child: Text(l.backToPersonal),
                ),
              ],
            ),
          ),
        Text(l.chooseService, style: context.text.headlineSmall),
        for (final s in catalogue.services)
          ChoicePanel(
            selected: s.id == service,
            onTap: () => notifier.setService(s.id),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Icon(
                  s.id == service
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_off_rounded,
                  color: Brand.blue,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.name.of(arabic: ar),
                        style: context.text.titleMedium,
                      ),
                      if (s.turnaroundHours != null)
                        Text(
                          l.turnaround('${s.turnaroundHours}'),
                          style: context.text.bodySmall,
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 2),
        Text(l.addItems, style: context.text.headlineSmall),
        if (basket.isEmpty) Text(l.basketEmpty, style: context.text.bodySmall),
        for (final t in catalogue.offered(service))
          Panel(
            padding: const EdgeInsets.all(12),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              runSpacing: 8,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    GarmentTile(item: t, size: 56),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t.name.of(arabic: ar),
                          style: context.text.titleMedium,
                        ),
                        Text(
                          context.money(catalogue.price(service, t.id)!),
                          style: context.text.bodySmall,
                        ),
                      ],
                    ),
                  ],
                ),
                QuantityStepper(
                  name: t.name.of(arabic: ar),
                  value: basket.quantities[t.id] ?? 0,
                  onChanged: (q) => notifier.setQuantity(t.id, q),
                ),
              ],
            ),
          ),
        Panel(
          color: Brand.soft,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ValueRow(l.subtotal, context.money(basket.subtotal(catalogue))),
              ValueRow(l.deliveryFee, context.money(catalogue.deliveryFee)),
              const SizedBox(height: 4),
              Text(
                '${l.includesVat}. ${l.estimateNote}',
                style: context.text.bodySmall,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
