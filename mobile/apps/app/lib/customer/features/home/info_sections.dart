import 'dart:async';

import 'package:core/core.dart';
import 'package:design/design.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

import '../../../rider/state.dart' show openerProvider;

/// The company's public number, as +9665XXXXXXXX. Empty until one is given.
const contactPhone = String.fromEnvironment('CONTACT_PHONE');

/// Opens WhatsApp, or says the number is not there yet.
Future<void> contactUs(BuildContext context, WidgetRef ref) async {
  final l = context.tr;
  if (contactPhone.isEmpty) {
    showMessage(context, l.infoContactSoon);
    return;
  }
  final uri = Uri.parse('https://wa.me/${contactPhone.substring(1)}');
  if (!await ref.read(openerProvider)(uri) && context.mounted) {
    showMessage(context, contactPhone);
  }
}

class SafetySection extends StatelessWidget {
  const SafetySection({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.tr;
    TextStyle? white(TextStyle? style) => style?.copyWith(color: Brand.white);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Brand.navy,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Text(
            l.infoSafetyTag,
            style: context.text.labelMedium?.copyWith(color: Brand.lime),
          ),
          Text(l.infoSafetyTitle, style: white(context.text.headlineSmall)),
          Text(l.infoSafetyText, style: white(context.text.bodyMedium)),
          for (final (icon, title, text) in [
            (
              Icons.lock_outline_rounded,
              l.infoSafeOrderTitle,
              l.infoSafeOrderText,
            ),
            (Icons.credit_card_rounded, l.infoSafePayTitle, l.infoSafePayText),
            (
              Icons.location_on_outlined,
              l.infoSafeTrackTitle,
              l.infoSafeTrackText,
            ),
            (
              Icons.receipt_long_outlined,
              l.infoSafeInvoiceTitle,
              l.infoSafeInvoiceText,
            ),
          ])
            DecoratedBox(
              decoration: BoxDecoration(
                color: Brand.white.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 12,
                  children: [
                    Icon(icon, color: Brand.lime),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title, style: white(context.text.titleMedium)),
                          Text(text, style: white(context.text.bodyMedium)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The fee and the hours come from the current price list.
class FaqSection extends ConsumerWidget {
  const FaqSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.tr;
    final catalogue = ref.watch(catalogueProvider).value;
    final hours = [
      for (final s in catalogue?.services ?? const <LaundryService>[])
        if (s.turnaroundHours case final h?)
          '${s.name.of(arabic: context.isArabic)}: ${l.turnaround('$h')}',
    ];
    final questions = [
      (l.infoFaqWhenQ, [l.infoFaqWhenA, ...hours].join('\n')),
      if (catalogue != null)
        (
          l.infoFaqFeeQ,
          catalogue.deliveryFee == 0
              ? l.infoFaqFeeFree
              : l.infoFaqFeeA(context.money(catalogue.deliveryFee)),
        ),
      (l.infoFaqPayQ, l.infoFaqPayA),
      (l.infoFaqTrackQ, l.infoFaqTrackA),
      (l.infoFaqBadQ, l.infoFaqBadA),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Text(l.infoFaqTitle, style: context.text.headlineSmall),
        for (final (question, answer) in questions)
          Panel(
            padding: EdgeInsets.zero,
            child: ExpansionTile(
              shape: const Border(),
              collapsedShape: const Border(),
              title: Text(question, style: context.text.titleMedium),
              expandedCrossAxisAlignment: CrossAxisAlignment.start,
              childrenPadding: const EdgeInsetsDirectional.fromSTEB(
                16,
                0,
                16,
                16,
              ),
              children: [Text(answer, style: context.text.bodyMedium)],
            ),
          ),
      ],
    );
  }
}

class ContactSection extends ConsumerWidget {
  const ContactSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.tr;
    return Panel(
      color: Brand.lime,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Text(l.infoCtaTitle, style: context.text.headlineSmall),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Brand.navy),
            onPressed: () => context.go('/basket'),
            child: Text(l.infoCtaBook),
          ),
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              foregroundColor: Brand.navy,
              side: const BorderSide(color: Brand.navy, width: 2),
            ),
            onPressed: () => unawaited(contactUs(context, ref)),
            child: Text(l.infoContact),
          ),
          Text(l.infoContactHours, textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

class FooterSection extends StatelessWidget {
  const FooterSection({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.tr;
    final small = context.text.bodySmall?.copyWith(color: Brand.white);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Brand.navy,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          Pill(l.appName),
          Text(l.infoFooterAbout, style: small),
          Wrap(
            spacing: 4,
            children: [
              for (final (page, name) in [
                ('about', l.infoAboutTitle),
                ('terms', l.infoTermsTitle),
                ('privacy', l.infoPrivacyTitle),
                ('refunds', l.infoLinkRefunds),
              ])
                TextButton(
                  style: TextButton.styleFrom(foregroundColor: Brand.lime),
                  onPressed: () => unawaited(context.push('/info/$page')),
                  child: Text(name),
                ),
            ],
          ),
          Wrap(
            textDirection: TextDirection.ltr,
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final name in const [
                'Visa',
                'mada',
                'Apple Pay',
                'Mastercard',
              ])
                Pill(name, color: Brand.white),
            ],
          ),
          Text(l.infoVat, style: small),
          Text(l.infoRights, style: small),
        ],
      ),
    );
  }
}

/// Who we are and the legal texts, opened from the footer.
class InfoScreen extends StatelessWidget {
  const InfoScreen(this.page, {super.key});
  final String page;

  @override
  Widget build(BuildContext context) {
    final l = context.tr;
    final (title, draft, texts) = switch (page) {
      'terms' => (
        l.infoTermsTitle,
        true,
        [l.infoTerms1, l.infoTerms2, l.infoTerms3, l.infoTerms4],
      ),
      'privacy' => (
        l.infoPrivacyTitle,
        true,
        [l.infoPrivacy1, l.infoPrivacy2, l.infoPrivacy3, l.infoPrivacy4],
      ),
      'refunds' => (
        l.infoRefundTitle,
        true,
        [l.infoRefund1, l.infoRefund2, l.infoRefund3, l.infoRefund4],
      ),
      _ => (l.infoAboutTitle, false, [l.infoAbout1, l.infoAbout2]),
    };
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: PageBody(
        children: [
          if (draft) Panel(color: Brand.soft, child: Text(l.infoDraft)),
          for (final text in texts) Text(text, style: context.text.bodyLarge),
        ],
      ),
    );
  }
}
