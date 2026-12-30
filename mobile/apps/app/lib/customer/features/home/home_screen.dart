import 'dart:async';

import 'package:core/core.dart';
import 'package:design/design.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

import '../../state.dart';
import 'info_sections.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.tr;
    final open = [
      ...?ref.watch(ordersProvider).value?.where((o) => o.status.isOpen),
    ];
    return PageBody(
      onRefresh: () async {
        ref
          ..invalidate(catalogueProvider)
          ..invalidate(ordersProvider);
        await ref
            .read(catalogueProvider.future)
            .then<void>((_) {}, onError: (_) {});
      },
      children: [
        const _Hero(),
        for (final order in open.take(3))
          Panel(
            onTap: () => unawaited(context.push('/order/${order.id}')),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 6,
                    children: [
                      Text(
                        order.status == OrderStatus.awaitingConfirmation
                            ? l.needsApproval
                            : l.orderInProgress,
                        style: context.text.titleMedium,
                      ),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Ltr(order.number, style: context.text.bodySmall),
                          StatusPill(order.status),
                        ],
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: Brand.blue,
                  size: 30,
                ),
              ],
            ),
          ),
        Loaded(
          value: ref.watch(catalogueProvider),
          retry: () => ref.invalidate(catalogueProvider),
          data: (c) => _Catalogue(c),
        ),
        Panel(
          onTap: () => unawaited(context.push('/business')),
          child: Row(
            spacing: 12,
            children: [
              const Icon(Icons.apartment_rounded, color: Brand.blue, size: 32),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l.forBusiness, style: context.text.titleMedium),
                    Text(l.businessShort, style: context.text.bodySmall),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: Brand.blue),
            ],
          ),
        ),
        const SafetySection(),
        const FaqSection(),
        const ContactSection(),
        const FooterSection(),
      ],
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero();
  @override
  Widget build(BuildContext context) {
    final l = context.tr;
    return BubbleBanner(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Pill(l.appName),
          ),
          Text(
            l.heroTitle,
            style: context.text.headlineMedium?.copyWith(color: Brand.white),
          ),
          for (final (i, line) in [
            l.heroPhoto,
            l.heroApprove,
            l.heroNoClean,
          ].indexed)
            Entrance(
              order: i + 2,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 10,
                children: [
                  const Icon(Icons.check_circle_rounded, color: Brand.lime),
                  Expanded(
                    child: Text(
                      line,
                      style: context.text.bodyLarge?.copyWith(
                        color: Brand.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 2),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Brand.lime,
              foregroundColor: Brand.navy,
            ),
            onPressed: () => context.go('/basket'),
            child: Text(l.startOrder),
          ),
        ],
      ),
    );
  }
}

class _Catalogue extends ConsumerWidget {
  const _Catalogue(this.catalogue);
  final Catalogue catalogue;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.tr;
    final ar = context.isArabic;
    final first = catalogue.services.firstOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Text(l.services, style: context.text.headlineSmall),
        for (final s in catalogue.services)
          Panel(
            onTap: () {
              ref.read(basketProvider.notifier).setService(s.id);
              context.go('/basket');
            },
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.name.of(arabic: ar),
                        style: context.text.titleLarge,
                      ),
                      if (s.turnaroundHours != null)
                        Text(
                          l.turnaround('${s.turnaroundHours}'),
                          style: context.text.bodySmall,
                        ),
                    ],
                  ),
                ),
                if (catalogue.lowestPrice(s.id) case final price?)
                  Pill(l.fromPrice(context.money(price))),
              ],
            ),
          ),
        if (first != null) ...[
          const SizedBox(height: 4),
          Text(l.popularItems, style: context.text.headlineSmall),
          Text(first.name.of(arabic: ar), style: context.text.bodySmall),
          LayoutBuilder(
            builder: (context, box) {
              // Two or more columns, one when the text is very large.
              final scale = MediaQuery.textScalerOf(context).scale(1);
              final columns = (box.maxWidth / (150 * scale)).floor().clamp(
                1,
                6,
              );
              final width = (box.maxWidth - 10 * (columns - 1)) / columns;
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final t in catalogue.offered(first.id))
                    SizedBox(
                      width: width,
                      child: Panel(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          spacing: 6,
                          children: [
                            GarmentTile(item: t, size: 72),
                            Text(
                              t.name.of(arabic: ar),
                              textAlign: TextAlign.center,
                              style: context.text.titleMedium,
                            ),
                            Text(
                              context.money(catalogue.price(first.id, t.id)!),
                              style: context.text.bodyMedium,
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
        Text(
          l.pricesNote(context.money(catalogue.deliveryFee)),
          style: context.text.bodySmall,
        ),
      ],
    );
  }
}
