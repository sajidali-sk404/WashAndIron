import 'dart:async';

import 'package:core/core.dart';
import 'package:design/design.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

import 'alerts.dart';

/// Opens an order the way this part of the app shows it.
typedef OpenOrder = void Function(
  BuildContext context,
  WidgetRef ref,
  String orderId,
);

String notificationText(AppLocalizations l, String kind) => switch (kind) {
  'new_order' => l.noticeNewOrder,
  'rider_assigned' => l.noticeRiderAssigned,
  'pickup_assigned' => l.noticePickupAssigned,
  'delivery_assigned' => l.noticeDeliveryAssigned,
  'job_removed' => l.noticeJobRemoved,
  'bags_collected' => l.noticeBagsCollected,
  'approval_needed' => l.noticeApprovalNeeded,
  'correction_requested' => l.noticeCorrectionRequested,
  'order_approved' => l.noticeOrderApproved,
  'received' => l.noticeReceived,
  'items_arrived' => l.noticeItemsArrived,
  'cleaning_started' => l.noticeCleaningStarted,
  'ready' => l.noticeReady,
  'ready_to_deliver' => l.noticeReadyToDeliver,
  'out_for_delivery' => l.noticeOutForDelivery,
  'delivered' => l.noticeDelivered,
  'delivery_done' => l.noticeDeliveryDone,
  'cancelled' => l.noticeCancelled,
  'issue_found' => l.noticeIssueFound,
  'issue_reported' => l.noticeIssueReported,
  'issue_decided' => l.noticeIssueDecided,
  'payment_received' => l.noticePaymentReceived,
  'refund_started' => l.noticeRefundStarted,
  'complaint_filed' => l.noticeComplaintFiled,
  'complaint_answered' => l.noticeComplaintAnswered,
  _ => l.noticeOther,
};

/// Marking as read may fail without signal; the next fetch shows it unread again.
Future<void> _markRead(WidgetRef ref, [String? id]) async {
  try {
    await ref.read(notificationRepositoryProvider).markRead(id);
    ref.invalidate(notificationsProvider);
  } on Object {
    // Nothing to tell the person.
  }
}

/// The bell with the number of unread notifications.
class NotificationBell extends ConsumerWidget {
  const NotificationBell({required this.onOpen, super.key});
  final OpenOrder onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unread = ref.watch(notificationsProvider).value?.unread ?? 0;
    return IconButton(
      tooltip: context.tr.notifications,
      onPressed: () async {
        final orderId = await Navigator.of(context, rootNavigator: true)
            .push<String>(
              MaterialPageRoute(builder: (_) => const NotificationsScreen()),
            );
        if (orderId != null && context.mounted) onOpen(context, ref, orderId);
      },
      icon: Badge(
        isLabelVisible: unread > 0,
        label: Text(unread > 99 ? '99+' : '$unread'),
        child: const Icon(Icons.notifications_outlined),
      ),
    );
  }
}

/// The list. It closes with the id of the order the person picked.
class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.tr;
    final value = ref.watch(notificationsProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(l.notifications),
        actions: [
          if ((value.value?.unread ?? 0) > 0)
            IconButton(
              tooltip: l.markAllRead,
              icon: const Icon(Icons.done_all_rounded),
              onPressed: () => unawaited(_markRead(ref)),
            ),
        ],
      ),
      body: Loaded(
        value: value,
        retry: () => ref.invalidate(notificationsProvider),
        data: (feed) => PageBody(
          onRefresh: () => ref.refresh(notificationsProvider.future),
          children: [
            if (feed.items.isEmpty)
              EmptyState(
                message: l.noNotifications,
                icon: Icons.notifications_none_rounded,
              ),
            for (final n in feed.items)
              Panel(
                onTap: () {
                  if (!n.read) unawaited(_markRead(ref, n.id));
                  Navigator.of(context).pop(n.orderId);
                },
                child: Row(
                  spacing: 12,
                  children: [
                    Icon(
                      Icons.circle,
                      size: 12,
                      color: n.read ? Colors.transparent : Brand.blue,
                      semanticLabel: n.read ? null : l.unread,
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 4,
                        children: [
                          Text(
                            notificationText(l, n.kind),
                            style: n.read
                                ? context.text.bodyLarge
                                : context.text.titleMedium,
                          ),
                          Ltr(n.orderNumber, style: context.text.bodySmall),
                          Text(
                            Fmt.moment(n.at, arabic: context.isArabic),
                            style: context.text.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Sounds an alert when something new arrives. It stays mounted under every
/// screen of its part of the app.
class NotificationWatcher extends ConsumerStatefulWidget {
  const NotificationWatcher({
    required this.onOpen,
    required this.child,
    super.key,
  });
  final OpenOrder onOpen;
  final Widget child;

  @override
  ConsumerState<NotificationWatcher> createState() =>
      _NotificationWatcherState();
}

class _NotificationWatcherState extends ConsumerState<NotificationWatcher> {
  String? _user;
  final _seen = <String>{};
  StreamSubscription<String>? _taps;

  @override
  void initState() {
    super.initState();
    _taps = ref.read(alertsProvider).taps.listen((payload) {
      final [id, orderId] = payload.split('|');
      if (!mounted) return;
      unawaited(_markRead(ref, id));
      widget.onOpen(context, ref, orderId);
    });
    ref.listenManual(
      notificationsProvider,
      (_, next) => _arrived(next),
      fireImmediately: true,
    );
  }

  @override
  void dispose() {
    unawaited(_taps?.cancel());
    super.dispose();
  }

  void _arrived(AsyncValue<NotificationFeed> value) {
    final feed = value.value;
    if (value.isLoading || value.hasError || feed == null) return;
    final alerts = ref.read(alertsProvider);
    if (feed.userId != _user) {
      // What was already there when the person arrived makes no sound.
      _user = feed.userId;
      _seen
        ..clear()
        ..addAll(feed.items.map((n) => n.id));
      unawaited(
        feed.userId == null ? alerts.clear() : alerts.requestPermission(),
      );
      return;
    }
    final fresh = feed.items
        .where((n) => !n.read && !_seen.contains(n.id))
        .toList();
    _seen.addAll(feed.items.map((n) => n.id));
    if (fresh.isEmpty || !mounted) return;
    // One sound, however many arrived together.
    final newest = fresh.first;
    final l = context.tr;
    unawaited(
      alerts.show(
        title: notificationText(l, newest.kind),
        // Kept left-to-right inside Arabic.
        body: '\u2066${newest.orderNumber}\u2069',
        payload: '${newest.id}|${newest.orderId}',
        channelName: l.notifications,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
