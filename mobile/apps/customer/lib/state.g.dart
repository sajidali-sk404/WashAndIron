// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'state.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(customerRepository)
final customerRepositoryProvider = CustomerRepositoryProvider._();

final class CustomerRepositoryProvider
    extends
        $FunctionalProvider<
          CustomerRepository,
          CustomerRepository,
          CustomerRepository
        >
    with $Provider<CustomerRepository> {
  CustomerRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'customerRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$customerRepositoryHash();

  @$internal
  @override
  $ProviderElement<CustomerRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  CustomerRepository create(Ref ref) {
    return customerRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CustomerRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CustomerRepository>(value),
    );
  }
}

String _$customerRepositoryHash() =>
    r'eb706648eb1c38b9a7f8728b5f288cc2b4c44fc4';

/// Null until a payment provider is configured. Online payment is then hidden.

@ProviderFor(paymentGateway)
final paymentGatewayProvider = PaymentGatewayProvider._();

/// Null until a payment provider is configured. Online payment is then hidden.

final class PaymentGatewayProvider
    extends
        $FunctionalProvider<PaymentGateway?, PaymentGateway?, PaymentGateway?>
    with $Provider<PaymentGateway?> {
  /// Null until a payment provider is configured. Online payment is then hidden.
  PaymentGatewayProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'paymentGatewayProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$paymentGatewayHash();

  @$internal
  @override
  $ProviderElement<PaymentGateway?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  PaymentGateway? create(Ref ref) {
    return paymentGateway(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PaymentGateway? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PaymentGateway?>(value),
    );
  }
}

String _$paymentGatewayHash() => r'71a369618c66becbb5376cbc6b2ff1ffdf775770';

/// Shown only when the backend has a Google client (GOOGLE_SIGN_IN).

@ProviderFor(googleSignIn)
final googleSignInProvider = GoogleSignInProvider._();

/// Shown only when the backend has a Google client (GOOGLE_SIGN_IN).

final class GoogleSignInProvider extends $FunctionalProvider<bool, bool, bool>
    with $Provider<bool> {
  /// Shown only when the backend has a Google client (GOOGLE_SIGN_IN).
  GoogleSignInProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'googleSignInProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$googleSignInHash();

  @$internal
  @override
  $ProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  bool create(Ref ref) {
    return googleSignIn(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$googleSignInHash() => r'22a7dfc4bbf3bc50ae05a71504d560bea6055130';

/// Whether the app is ordering for the person or for their business.

@ProviderFor(OrderKindNotifier)
final orderKindProvider = OrderKindNotifierProvider._();

/// Whether the app is ordering for the person or for their business.
final class OrderKindNotifierProvider
    extends $NotifierProvider<OrderKindNotifier, OrderKind> {
  /// Whether the app is ordering for the person or for their business.
  OrderKindNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'orderKindProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$orderKindNotifierHash();

  @$internal
  @override
  OrderKindNotifier create() => OrderKindNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(OrderKind value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<OrderKind>(value),
    );
  }
}

String _$orderKindNotifierHash() => r'cf154ba431ae05d2edd4dba18812931279b2b8f9';

/// Whether the app is ordering for the person or for their business.

abstract class _$OrderKindNotifier extends $Notifier<OrderKind> {
  OrderKind build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<OrderKind, OrderKind>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<OrderKind, OrderKind>,
              OrderKind,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

@ProviderFor(business)
final businessProvider = BusinessProvider._();

final class BusinessProvider
    extends
        $FunctionalProvider<
          AsyncValue<Business?>,
          Business?,
          FutureOr<Business?>
        >
    with $FutureModifier<Business?>, $FutureProvider<Business?> {
  BusinessProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'businessProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$businessHash();

  @$internal
  @override
  $FutureProviderElement<Business?> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<Business?> create(Ref ref) {
    return business(ref);
  }
}

String _$businessHash() => r'8d0a486bcefb4947fd17a59e35bd04f7baec736c';

@ProviderFor(BasketNotifier)
final basketProvider = BasketNotifierProvider._();

final class BasketNotifierProvider
    extends $NotifierProvider<BasketNotifier, Basket> {
  BasketNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'basketProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$basketNotifierHash();

  @$internal
  @override
  BasketNotifier create() => BasketNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Basket value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Basket>(value),
    );
  }
}

String _$basketNotifierHash() => r'829a32be0c1c93336ef244ec59812cf400f308e7';

abstract class _$BasketNotifier extends $Notifier<Basket> {
  Basket build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<Basket, Basket>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<Basket, Basket>,
              Basket,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

@ProviderFor(BookingNotifier)
final bookingProvider = BookingNotifierProvider._();

final class BookingNotifierProvider
    extends $NotifierProvider<BookingNotifier, BookingState> {
  BookingNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'bookingProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$bookingNotifierHash();

  @$internal
  @override
  BookingNotifier create() => BookingNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(BookingState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<BookingState>(value),
    );
  }
}

String _$bookingNotifierHash() => r'ae6767036ad488ae8e7c38a33f18658d284cd4a0';

abstract class _$BookingNotifier extends $Notifier<BookingState> {
  BookingState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<BookingState, BookingState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<BookingState, BookingState>,
              BookingState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

@ProviderFor(addresses)
final addressesProvider = AddressesProvider._();

final class AddressesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Address>>,
          List<Address>,
          FutureOr<List<Address>>
        >
    with $FutureModifier<List<Address>>, $FutureProvider<List<Address>> {
  AddressesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'addressesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$addressesHash();

  @$internal
  @override
  $FutureProviderElement<List<Address>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<Address>> create(Ref ref) {
    return addresses(ref);
  }
}

String _$addressesHash() => r'a6e09dc2715923501ecc6693d04ab8061d704594';

@ProviderFor(slots)
final slotsProvider = SlotsFamily._();

final class SlotsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<PickupSlot>>,
          List<PickupSlot>,
          FutureOr<List<PickupSlot>>
        >
    with $FutureModifier<List<PickupSlot>>, $FutureProvider<List<PickupSlot>> {
  SlotsProvider._({
    required SlotsFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'slotsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$slotsHash();

  @override
  String toString() {
    return r'slotsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<PickupSlot>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<PickupSlot>> create(Ref ref) {
    final argument = this.argument as String;
    return slots(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is SlotsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$slotsHash() => r'e313683b71ed34c3dc2ceced8067f54d789fca34';

final class SlotsFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<PickupSlot>>, String> {
  SlotsFamily._()
    : super(
        retry: null,
        name: r'slotsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  SlotsProvider call(String zoneId) =>
      SlotsProvider._(argument: zoneId, from: this);

  @override
  String toString() => r'slotsProvider';
}

@ProviderFor(profile)
final profileProvider = ProfileProvider._();

final class ProfileProvider
    extends $FunctionalProvider<AsyncValue<Profile>, Profile, FutureOr<Profile>>
    with $FutureModifier<Profile>, $FutureProvider<Profile> {
  ProfileProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'profileProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$profileHash();

  @$internal
  @override
  $FutureProviderElement<Profile> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<Profile> create(Ref ref) {
    return profile(ref);
  }
}

String _$profileHash() => r'28de32e14a0980b263ac67740e0c3d646d6030f1';

@ProviderFor(orders)
final ordersProvider = OrdersProvider._();

final class OrdersProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Order>>,
          List<Order>,
          FutureOr<List<Order>>
        >
    with $FutureModifier<List<Order>>, $FutureProvider<List<Order>> {
  OrdersProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'ordersProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$ordersHash();

  @$internal
  @override
  $FutureProviderElement<List<Order>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<Order>> create(Ref ref) {
    return orders(ref);
  }
}

String _$ordersHash() => r'8bd0200a810106284d9392690b39a2cfa0b83ce8';

@ProviderFor(order)
final orderProvider = OrderFamily._();

final class OrderProvider
    extends
        $FunctionalProvider<
          AsyncValue<OrderDetail>,
          OrderDetail,
          FutureOr<OrderDetail>
        >
    with $FutureModifier<OrderDetail>, $FutureProvider<OrderDetail> {
  OrderProvider._({
    required OrderFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'orderProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$orderHash();

  @override
  String toString() {
    return r'orderProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<OrderDetail> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<OrderDetail> create(Ref ref) {
    final argument = this.argument as String;
    return order(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is OrderProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$orderHash() => r'e1c95ec472ddce864f845649c5902c12ddd6d5e9';

final class OrderFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<OrderDetail>, String> {
  OrderFamily._()
    : super(
        retry: null,
        name: r'orderProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  OrderProvider call(String id) => OrderProvider._(argument: id, from: this);

  @override
  String toString() => r'orderProvider';
}

/// Delivery codes shown on this phone. Only a hash exists on the server, and
/// asking again replaces the old code, so it is kept while the app is open.

@ProviderFor(DeliveryCodesNotifier)
final deliveryCodesProvider = DeliveryCodesNotifierProvider._();

/// Delivery codes shown on this phone. Only a hash exists on the server, and
/// asking again replaces the old code, so it is kept while the app is open.
final class DeliveryCodesNotifierProvider
    extends $NotifierProvider<DeliveryCodesNotifier, Map<String, String>> {
  /// Delivery codes shown on this phone. Only a hash exists on the server, and
  /// asking again replaces the old code, so it is kept while the app is open.
  DeliveryCodesNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'deliveryCodesProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$deliveryCodesNotifierHash();

  @$internal
  @override
  DeliveryCodesNotifier create() => DeliveryCodesNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Map<String, String> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Map<String, String>>(value),
    );
  }
}

String _$deliveryCodesNotifierHash() =>
    r'1418629627e595d8d45e67311e0c5f980f0e6924';

/// Delivery codes shown on this phone. Only a hash exists on the server, and
/// asking again replaces the old code, so it is kept while the app is open.

abstract class _$DeliveryCodesNotifier extends $Notifier<Map<String, String>> {
  Map<String, String> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<Map<String, String>, Map<String, String>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<Map<String, String>, Map<String, String>>,
              Map<String, String>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
