import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'api_client.dart';
import 'errors.dart';
import 'models.dart';
import 'providers.dart';

/// Something that happened to an order. [kind] is the backend's name for it; the
/// app words it in the reader's language, and may meet one it does not know.
class AppNotification {
  const AppNotification({
    required this.id,
    required this.kind,
    required this.orderId,
    required this.orderNumber,
    required this.at,
    this.read = false,
  });
  final String id;
  final String kind;
  final String orderId;
  final String orderNumber;
  final DateTime at;
  final bool read;
}

class NotificationFeed {
  const NotificationFeed({this.userId, this.items = const [], this.unread = 0});

  /// Whose these are, or null for a guest.
  final String? userId;

  /// The newest first.
  final List<AppNotification> items;

  /// Counts older ones than [items] holds, too.
  final int unread;
}

abstract interface class NotificationRepository {
  Future<NotificationFeed> load();

  /// One, or all of them when [id] is left out.
  Future<void> markRead([String? id]);
  Stream<void> changes();
}

class ApiNotificationRepository implements NotificationRepository {
  ApiNotificationRepository(this._api);
  final ApiClient _api;

  @override
  Future<NotificationFeed> load() => guard(() async {
    final userId = _api.userId;
    final data = await _api.rpc<Json>('my_notifications');
    return NotificationFeed(
      userId: userId,
      unread: data['unread'] as int,
      items: [
        for (final n in (data['items'] as List).cast<Json>())
          AppNotification(
            id: n['id'] as String,
            kind: n['kind'] as String,
            orderId: n['order_id'] as String,
            orderNumber: n['order_number'] as String,
            at: DateTime.parse(n['created_at'] as String),
            read: n['read_at'] != null,
          ),
      ],
    );
  });

  @override
  Future<void> markRead([String? id]) =>
      guard(() => _api.rpc<Object?>('mark_notifications_read', {'p_id': id}));

  @override
  Stream<void> changes() => _api.changes();
}

final notificationRepositoryProvider = Provider<NotificationRepository>(
  (ref) => ApiNotificationRepository(ref.watch(apiProvider)),
);

/// Fetched again on every live event, on resume and once a minute.
final notificationsProvider = FutureProvider<NotificationFeed>((ref) {
  if (ref.watch(userIdProvider.select((u) => u.value)) == null) {
    return const NotificationFeed();
  }
  final repository = ref.watch(notificationRepositoryProvider);
  refreshOnChanges(ref, repository.changes());
  return repository.load();
}, retry: (_, _) => null);
