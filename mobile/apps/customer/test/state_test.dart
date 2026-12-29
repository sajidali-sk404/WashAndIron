import 'package:core/core.dart';
import 'package:core/testing.dart';
import 'package:customer/state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FakeAuth auth;
  late FakeCustomer customer;
  late FakeCatalogue catalogue;
  late MemoryStore store;

  ProviderContainer container() {
    final c = ProviderContainer.test(
      retry: (_, _) => null,
      overrides: [
        authRepositoryProvider.overrideWithValue(auth),
        customerRepositoryProvider.overrideWithValue(customer),
        catalogueRepositoryProvider.overrideWithValue(catalogue),
        localStoreProvider.overrideWithValue(store),
        paymentGatewayProvider.overrideWithValue(const FakePaymentGateway()),
      ],
    );
    return c;
  }

  setUp(() {
    auth = FakeAuth(userId: 'user-1', name: 'Test');
    customer = FakeCustomer();
    catalogue = FakeCatalogue();
    store = MemoryStore();
  });

  Future<ProviderContainer> ready() async {
    final c = container();
    await c.read(catalogueProvider.future);
    c.listen(basketProvider, (_, _) {});
    c.listen(bookingProvider, (_, _) {});
    await c.read(userIdProvider.future);
    c.read(basketProvider.notifier)
      ..setService(wash)
      ..setQuantity(thobe, 2);
    c.read(bookingProvider.notifier)
      ..chooseAddress(customer.saved.first)
      ..chooseSlot(customer.freeSlots.first);
    return c;
  }

  test('a guest basket survives a closed app and sign-in', () async {
    auth.userId = null;
    final first = container();
    await first.read(catalogueProvider.future);
    first.read(basketProvider.notifier)
      ..setService(wash)
      ..setQuantity(shirt, 3);
    await Future<void>.delayed(Duration.zero);
    first.dispose();

    final second = container();
    expect(second.read(basketProvider).quantities, {shirt: 3});
    auth.become('user-1');
    await Future<void>.delayed(Duration.zero);
    expect(second.read(basketProvider).quantities, {shirt: 3});
  });

  test('booking clears the basket', () async {
    final c = await ready();
    final id = await c.read(bookingProvider.notifier).submit();
    expect(customer.booked.single.orderId, id);
    expect(customer.booked.single.priceListId, 'list-1');
    expect(c.read(basketProvider).isEmpty, isTrue);
  });

  test('a retry after a lost connection keeps the same order id', () async {
    final c = await ready();
    customer.bookErrors.add(const AppError('network'));
    await expectLater(
      c.read(bookingProvider.notifier).submit(),
      throwsA(isA<AppError>()),
    );
    expect(c.read(basketProvider).count, 2, reason: 'the basket is kept');
    await c.read(bookingProvider.notifier).submit();
    expect(customer.booked[0].orderId, customer.booked[1].orderId);
  });

  test('changed prices are loaded and need another press', () async {
    final c = await ready();
    customer.bookErrors.add(const AppError('price_changed'));
    catalogue.catalogue = catalogueWith(
      prices: {...testCatalogue.prices, (wash, thobe): 1100},
    );
    await expectLater(
      c.read(bookingProvider.notifier).submit(),
      throwsA(isA<AppError>().having((e) => e.code, 'code', 'price_changed')),
    );
    expect(customer.booked, hasLength(1), reason: 'never books by itself');
    final fresh = c.read(catalogueProvider).requireValue;
    expect(c.read(basketProvider).total(fresh), 2 * 1100 + 1200);
    expect(c.read(bookingProvider).step, BookingStep.review);
    await c.read(bookingProvider.notifier).submit();
    expect(customer.booked.last.priceListId, 'list-2');
  });

  test('a full slot goes back to choosing a time', () async {
    final c = await ready();
    customer.bookErrors.add(const AppError('slot_full'));
    await expectLater(
      c.read(bookingProvider.notifier).submit(),
      throwsA(isA<AppError>()),
    );
    expect(c.read(bookingProvider).step, BookingStep.time);
    expect(c.read(bookingProvider).slot, isNull);
    expect(c.read(bookingProvider).address, isNotNull);
  });

  test('another account does not inherit the chosen address', () async {
    final c = await ready();
    auth.become('user-2');
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(c.read(bookingProvider).address, isNull);
  });

  test('payment uses the server amount and the server result', () async {
    final c = container();
    await payOrder(c.read, 'order-1');
    expect(customer.calls.first, 'create');
    expect(customer.calls.last, startsWith('verify:fake_paid_2100_'));
  });
}
