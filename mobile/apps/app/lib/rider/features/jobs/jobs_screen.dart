import 'dart:async';

import 'package:core/core.dart';
import 'package:design/design.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

import '../../../notifications/notifications.dart';
import '../../app.dart';
import '../../state.dart';

class JobsScreen extends ConsumerWidget {
  const JobsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.tr;
    return Scaffold(
      appBar: AppBar(
        title: Text(l.myJobs),
        actions: [
          const NotificationBell(onOpen: openJob),
          const LanguageButton(),
          IconButton(
            tooltip: l.signOut,
            icon: const Icon(Icons.logout_rounded),
            onPressed: () async {
              try {
                await signOutSafely(ref.read);
              } on Object catch (error) {
                if (context.mounted) {
                  showMessage(context, errorText(l, errorCode(error)));
                }
              }
            },
          ),
        ],
      ),
      body: Loaded(
        value: ref.watch(jobsProvider),
        retry: () => ref.invalidate(jobsProvider),
        data: (jobs) => PageBody(
          onRefresh: () => ref.refresh(jobsProvider.future),
          children: [
            const WaitingBanner(),
            if (jobs.isEmpty)
              EmptyState(message: l.noJobs, icon: Icons.two_wheeler_rounded),
            for (final job in jobs) JobCard(job, link: true),
          ],
        ),
      ),
    );
  }
}

/// Who, where and when, with call and map buttons.
class JobCard extends ConsumerWidget {
  const JobCard(this.job, {this.link = false, super.key});
  final RiderJob job;
  final bool link;

  Uri get _map {
    final a = job.order.address;
    final (lat, lng) = (a['latitude'], a['longitude']);
    return Uri.https('www.google.com', '/maps/search/', {
      'api': '1',
      'query': lat != null && lng != null
          ? '$lat,$lng'
          : [a['street'], a['district']].whereType<String>().join(', '),
    });
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.tr;
    final ar = context.isArabic;
    final o = job.order;
    final pickup = job.kind == JobKind.pickup;
    Future<void> open(Uri uri) async {
      if (!await ref.read(openerProvider)(uri) && context.mounted) {
        showMessage(context, l.cannotOpen);
      }
    }

    final notes = [
      o.notes,
      o.address['notes'],
    ].whereType<String>().where((s) => s.isNotEmpty);
    return Panel(
      onTap: link
          ? () => unawaited(
              context.push('/${pickup ? 'pickup' : 'delivery'}/${o.id}'),
            )
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Pill(
                pickup ? l.pickup : l.delivery,
                color: pickup ? Brand.lime : Brand.navy,
                textColor: pickup ? Brand.navy : Brand.white,
              ),
              Ltr(o.number, style: context.text.titleMedium),
              Pill(statusName(l, o.status), color: Brand.soft),
            ],
          ),
          if (o.businessName != null)
            Text(o.businessName!, style: context.text.titleLarge),
          Text(
            job.customerName ?? '',
            style: o.businessName == null
                ? context.text.titleLarge
                : context.text.bodyLarge,
          ),
          Text(o.addressLine, style: context.text.bodyLarge),
          if (pickup && o.slotFrom != null)
            Text(
              '${Fmt.date(DateTime.parse(o.pickupDate), arabic: ar)}، '
              '${Fmt.slot(o.slotFrom!, o.slotTo!, arabic: ar)}',
              style: context.text.bodyLarge,
            ),
          for (final n in notes) Text(n, style: context.text.bodySmall),
          Row(
            spacing: 10,
            children: [
              if (job.customerPhone != null)
                Expanded(
                  child: ActionButton(
                    label: l.call,
                    icon: Icons.call_rounded,
                    outlined: true,
                    onPressed: () =>
                        open(Uri(scheme: 'tel', path: job.customerPhone)),
                  ),
                ),
              Expanded(
                child: ActionButton(
                  label: l.map,
                  icon: Icons.place_outlined,
                  outlined: true,
                  onPressed: () => open(_map),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
