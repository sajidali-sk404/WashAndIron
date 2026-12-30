import 'package:core/core.dart';
import 'package:core/testing.dart';
import 'package:design/design.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wash_app/notifications/alerts.dart';
import 'package:wash_app/notifications/notifications.dart';

class _Alerts extends NoAlerts {
  final shown = <String>[];
  @override
  Future<void> show({
    required String title,
    required String body,
    required String payload,
    required String channelName,
  }) async => shown.add('$title|$payload');
}

AppNotification _notice(String id, String kind, {bool read = false}) =>
    AppNotification(
      id: id,
      kind: kind,
      orderId: 'order-$id',
      orderNumber: 'WI-1001',
      at: DateTime.utc(2026, 12, 30, 8),
      read: read,
    );

void main() {
  for (final (language, title) in [('en', 'New order'), ('ar', 'طلب جديد')]) {
    testWidgets(
      'counts unread, sounds only for new ones and opens ($language)',
      (tester) async {
        final repository = FakeNotifications([
          _notice('old', 'ready'),
          _notice('seen', 'delivered', read: true),
        ]);
        final alerts = _Alerts();
        final opened = <String>[];
        void open(BuildContext _, WidgetRef _, String id) => opened.add(id);
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authRepositoryProvider.overrideWithValue(
                FakeAuth(userId: 'user-1'),
              ),
              notificationRepositoryProvider.overrideWithValue(repository),
              alertsProvider.overrideWithValue(alerts),
            ],
            child: BrandApp(
              language: language,
              title: (l) => l.appName,
              home: NotificationWatcher(
                onOpen: open,
                child: Scaffold(
                  appBar: AppBar(actions: [NotificationBell(onOpen: open)]),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('1'), findsOneWidget);
        expect(alerts.shown, isEmpty);

        repository.items = [_notice('new', 'new_order'), ...repository.items];
        repository.events.add(null);
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pumpAndSettle();
        expect(find.text('2'), findsOneWidget);
        expect(alerts.shown, ['$title|new|order-new']);

        // The same list again makes no second sound.
        repository.events.add(null);
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pumpAndSettle();
        expect(alerts.shown, hasLength(1));

        await tester.tap(find.byIcon(Icons.notifications_outlined));
        await tester.pumpAndSettle();
        await tester.tap(find.text(title));
        await tester.pumpAndSettle();
        expect(repository.marked, ['new']);
        expect(opened, ['order-new']);
      },
    );
  }
}
