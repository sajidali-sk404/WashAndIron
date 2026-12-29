import 'dart:async';

import 'package:core/core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'state.g.dart';

@Riverpod(keepAlive: true)
CustomerRepository customerRepository(Ref ref) =>
    SupabaseCustomerRepository(ref.watch(supabaseProvider));

/// Null until a payment provider is configured. Online payment is then hidden.
@Riverpod(keepAlive: true)
PaymentGateway? paymentGateway(Ref ref) => null;

/// Shown only when the backend has a Google client (GOOGLE_SIGN_IN).
@Riverpod(keepAlive: true)
bool googleSignIn(Ref ref) => false;

enum OrderKind {
  personal(200),
  business(2000);

  const OrderKind(this.maxQuantity);
  final int maxQuantity;
}

/// Whether the app is ordering for the person or for their business.
@Riverpod(keepAlive: true)
class OrderKindNotifier extends _$OrderKindNotifier {
  @override
  OrderKind build() => OrderKind.personal;
  void choose(OrderKind kind) => state = kind;
}

@riverpod
Future<Business?> business(Ref ref) async {
  final user = ref.watch(userIdProvider.select((u) => u.value));
  return user == null ? null : ref.watch(customerRepositoryProvider).business();
}

@Riverpod(keepAlive: true)
class BasketNotifier extends _$BasketNotifier {
  @override
  Basket build() {
    // A business fills its own basket, so the two never mix.
    final key = ref.watch(orderKindProvider) == OrderKind.business
        ? 'business-basket'
        : 'basket';
    final store = ref.watch(localStoreProvider);
    listenSelf((_, next) => unawaited(store.write(key, next.encode())));
    ref.listen(catalogueProvider, (_, next) {
      if (next case AsyncData(:final value)) state = state.fitTo(value);
    });
    final saved = Basket.decode(store.read(key));
    final catalogue = ref.read(catalogueProvider).value;
    return catalogue == null ? saved : saved.fitTo(catalogue);
  }

  void setQuantity(String itemTypeId, int quantity) =>
      state = state.withQuantity(
        itemTypeId,
        quantity,
        max: ref.read(orderKindProvider).maxQuantity,
      );

  void setService(String id) {
    final catalogue = ref.read(catalogueProvider).value;
    final next = state.withService(id);
    state = catalogue == null ? next : next.fitTo(catalogue);
  }

  void replace(Basket basket) => state = basket;
  void clear() => state = Basket(serviceId: state.serviceId);

  /// The same id until the basket changes, so a retry cannot book twice.
  String orderId() {
    final id = state.orderId ?? newId();
    if (state.orderId == null) state = state.withOrderId(id);
    return id;
  }
}

enum BookingStep { address, time, review }

@immutable
class BookingState {
  const BookingState({
    this.step = BookingStep.address,
    this.address,
    this.slot,
    this.method = PaymentMethod.cash,
    this.notes = '',
  });
  final BookingStep step;
  final Address? address;
  final PickupSlot? slot;
  final PaymentMethod method;
  final String notes;

  BookingState copyWith({
    BookingStep? step,
    PaymentMethod? method,
    String? notes,
  }) => BookingState(
    step: step ?? this.step,
    address: address,
    slot: slot,
    method: method ?? this.method,
    notes: notes ?? this.notes,
  );
}

@Riverpod(keepAlive: true)
class BookingNotifier extends _$BookingNotifier {
  @override
  BookingState build() {
    // Another person's address must never stay here.
    ref.watch(userIdProvider.select((u) => u.value));
    return const BookingState();
  }

  void chooseAddress(Address address) => state = BookingState(
    step: BookingStep.time,
    address: address,
    slot: address.zoneId == state.address?.zoneId ? state.slot : null,
    method: state.method,
    notes: state.notes,
  );

  void chooseSlot(PickupSlot slot) => state = BookingState(
    step: BookingStep.review,
    address: state.address,
    slot: slot,
    method: state.method,
    notes: state.notes,
  );

  void setMethod(PaymentMethod method) =>
      state = state.copyWith(method: method);
  void setNotes(String notes) => state = state.copyWith(notes: notes);
  void goTo(BookingStep step) => state = state.copyWith(step: step);

  /// Books and returns the order id. On a refusal it moves to the step that
  /// needs attention and rethrows, so the screen can explain.
  Future<String> submit() async {
    final basket = ref.read(basketProvider);
    final catalogue = ref.read(catalogueProvider).requireValue;
    final (address, slot) = (state.address, state.slot);
    if (basket.isEmpty || address == null || slot == null) {
      throw const AppError('invalid_input');
    }
    final businessId = ref.read(orderKindProvider) == OrderKind.business
        ? (await ref.read(businessProvider.future))?.id ??
              (throw const AppError('business_not_found'))
        : null;
    final orderId = ref.read(basketProvider.notifier).orderId();
    try {
      await ref
          .read(customerRepositoryProvider)
          .book(
            orderId: orderId,
            serviceId: basket.serviceId!,
            quantities: basket.quantities,
            addressId: address.id,
            slot: slot,
            priceListId: catalogue.priceListId,
            method: state.method,
            notes: state.notes,
            businessId: businessId,
          );
    } on AppError catch (error) {
      switch (error.code) {
        case 'price_changed' || 'item_not_offered' || 'service_unavailable':
          // Show the new prices and wait for the customer to press again.
          ref.invalidate(catalogueProvider);
          await ref.read(catalogueProvider.future);
        case 'slot_full' || 'slot_unavailable':
          ref.invalidate(slotsProvider);
          state = BookingState(
            step: BookingStep.time,
            address: address,
            method: state.method,
            notes: state.notes,
          );
        case 'address_not_found' || 'zone_unavailable':
          ref.invalidate(addressesProvider);
          state = BookingState(method: state.method, notes: state.notes);
      }
      rethrow;
    }
    ref.read(basketProvider.notifier).clear();
    ref.invalidate(ordersProvider);
    ref.invalidateSelf();
    return orderId;
  }
}

@riverpod
Future<List<Address>> addresses(Ref ref) {
  ref.watch(userIdProvider.select((u) => u.value));
  return ref.watch(customerRepositoryProvider).addresses();
}

@riverpod
Future<List<PickupSlot>> slots(Ref ref, String zoneId) =>
    ref.watch(customerRepositoryProvider).slots(zoneId);

@riverpod
Future<Profile> profile(Ref ref) {
  ref.watch(userIdProvider.select((u) => u.value));
  return ref.watch(authRepositoryProvider).profile();
}

@Riverpod(keepAlive: true)
Future<List<Order>> orders(Ref ref) async {
  final user = ref.watch(userIdProvider.select((u) => u.value));
  if (user == null) return const [];
  final repository = ref.watch(customerRepositoryProvider);
  refreshOnChanges(ref, repository.changes());
  return repository.orders();
}

@riverpod
Future<OrderDetail> order(Ref ref, String id) {
  ref.watch(userIdProvider.select((u) => u.value));
  final repository = ref.watch(customerRepositoryProvider);
  refreshOnChanges(ref, repository.changes());
  return repository.order(id);
}

/// Delivery codes shown on this phone. Only a hash exists on the server, and
/// asking again replaces the old code, so it is kept while the app is open.
@Riverpod(keepAlive: true)
class DeliveryCodesNotifier extends _$DeliveryCodesNotifier {
  @override
  Map<String, String> build() {
    ref.watch(userIdProvider.select((u) => u.value));
    return const {};
  }

  Future<void> request(String orderId) async {
    final code = await ref
        .read(customerRepositoryProvider)
        .deliveryCode(orderId);
    state = {...state, orderId: code};
  }
}

/// Charges what the server says is due. The result comes from the server too:
/// what the payment page reports is not proof.
Future<void> payOrder(WidgetRefReader read, String orderId) async {
  final gateway = read(paymentGatewayProvider);
  if (gateway == null) throw const AppError('payment_failed');
  final repository = read(customerRepositoryProvider);
  final paymentId = newId();
  final amount = await repository.createPayment(paymentId, orderId);
  final providerId = await gateway.pay(
    paymentId: paymentId,
    amountHalalas: amount,
  );
  if (!await repository.verifyPayment(paymentId, providerId)) {
    throw const AppError('payment_failed');
  }
}

typedef WidgetRefReader = T Function<T>(ProviderListenable<T> provider);
