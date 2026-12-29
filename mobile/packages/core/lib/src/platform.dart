import 'dart:async';

import 'package:uuid/uuid.dart';

import 'errors.dart';

String newId() => const Uuid().v4();

/// The current value, then every change. It listens before it reads, so a change
/// in between is not missed.
Stream<T> currentThen<T>(T Function() current, Stream<T> changes) =>
    Stream.multi((controller) {
      final subscription = changes.listen(
        controller.add,
        onError: controller.addError,
      );
      controller
        ..add(current())
        ..onCancel = subscription.cancel;
    });

/// Small key-value storage on the phone.
abstract interface class LocalStore {
  String? read(String key);
  Future<void> write(String key, String? value);
}

class MemoryStore implements LocalStore {
  MemoryStore([Map<String, String>? values]) : values = values ?? {};
  final Map<String, String> values;
  @override
  String? read(String key) => values[key];
  @override
  Future<void> write(String key, String? value) async =>
      value == null ? values.remove(key) : values[key] = value;
}

/// Push notifications. There is no provider account yet, so nothing is
/// registered. A real implementation saves the device token in
/// `device_tokens` and opens the order when a notification is tapped; it must
/// never confirm anything by itself.
abstract interface class PushService {
  Future<void> register(String userId);
  Future<void> unregister();
}

class NoPushService implements PushService {
  const NoPushService();
  @override
  Future<void> register(String userId) async {}
  @override
  Future<void> unregister() async {}
}

/// Takes the customer through paying and returns the provider's payment id.
/// The backend then asks the provider what was really paid.
abstract interface class PaymentGateway {
  /// True when no real money moves.
  bool get isTest;
  Future<String> pay({required String paymentId, required int amountHalalas});
}

/// Development only. Works with `PAYMENT_PROVIDER=fake` on the backend.
class FakePaymentGateway implements PaymentGateway {
  const FakePaymentGateway({this.succeeds = true});
  final bool succeeds;
  @override
  bool get isTest => true;
  @override
  Future<String> pay({
    required String paymentId,
    required int amountHalalas,
  }) async {
    if (!succeeds) throw const AppError('payment_failed');
    return 'fake_paid_${amountHalalas}_$paymentId';
  }
}
