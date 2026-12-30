import 'dart:async';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The phone's own notification, with its sound. This works while the app is
/// running; a closed app needs a push provider, which there is not yet.
abstract interface class Alerts {
  Future<void> requestPermission();
  Future<void> show({
    required String title,
    required String body,
    required String payload,
    required String channelName,
  });
  Future<void> clear();

  /// The payload of each alert the person taps.
  Stream<String> get taps;
}

/// Overridden in `main`. Tests keep this or replace it with a fake.
final alertsProvider = Provider<Alerts>((_) => const NoAlerts());

class NoAlerts implements Alerts {
  const NoAlerts();
  @override
  Future<void> requestPermission() async {}
  @override
  Future<void> show({
    required String title,
    required String body,
    required String payload,
    required String channelName,
  }) async {}
  @override
  Future<void> clear() async {}
  @override
  Stream<String> get taps => const Stream.empty();
}

class LocalAlerts implements Alerts {
  LocalAlerts._(this._plugin);
  final FlutterLocalNotificationsPlugin _plugin;
  final _taps = StreamController<String>.broadcast();

  static Future<Alerts> open() async {
    final plugin = FlutterLocalNotificationsPlugin();
    final alerts = LocalAlerts._(plugin);
    try {
      await plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          // Asked after sign-in, not at first launch.
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
        onDidReceiveNotificationResponse: (response) {
          final payload = response.payload;
          if (payload != null) alerts._taps.add(payload);
        },
      );
    } on Object {
      // The app still works, with the bell alone.
      return const NoAlerts();
    }
    return alerts;
  }

  @override
  Future<void> requestPermission() async {
    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();
    await _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >()
        ?.requestPermissions(alert: true, sound: true);
  }

  @override
  Future<void> show({
    required String title,
    required String body,
    required String payload,
    required String channelName,
  }) => _plugin.show(
    // One place in the tray for each notification.
    id: payload.hashCode & 0x7fffffff,
    title: title,
    body: body,
    payload: payload,
    notificationDetails: NotificationDetails(
      android: AndroidNotificationDetails(
        'orders',
        channelName,
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: const DarwinNotificationDetails(presentSound: true),
    ),
  );

  @override
  Future<void> clear() => _plugin.cancelAll();

  @override
  Stream<String> get taps => _taps.stream;
}
