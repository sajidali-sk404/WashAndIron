// Drives the real repositories and upload queue against the LOCAL backend:
//   flutter test --tags backend --run-skipped
@Tags(['backend'])
library;

import 'dart:io';

import 'package:core/core.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:rider/features/capture/database.dart';
import 'package:rider/features/capture/photo_processor.dart';
import 'package:rider/features/capture/upload_queue.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'support/queue_fakes.dart';

const _url = 'http://127.0.0.1:54321';

String _publishableKey() {
  final given = Platform.environment['SUPABASE_PUBLISHABLE_KEY'];
  if (given != null) return given;
  final env = File('../../../supabase/local/.env').readAsLinesSync();
  return env
      .firstWhere((l) => l.startsWith('SUPABASE_PUBLISHABLE_KEY='))
      .split('=')
      .last
      .replaceAll('"', '');
}

void main() {
  late final String key;
  final clients = <SupabaseClient>[];
  setUpAll(() => key = _publishableKey());
  tearDownAll(() async {
    for (final c in clients) {
      await c.dispose();
    }
  });

  Future<SupabaseClient> signIn(String phone) async {
    final client = SupabaseClient(
      _url,
      key,
      authOptions: const AuthClientOptions(
        autoRefreshToken: false,
        authFlowType: AuthFlowType.implicit,
      ),
    );
    clients.add(client);
    final auth = SupabaseAuthRepository(client);
    await auth.sendCode(parseSaudiMobile(phone)!);
    await auth.verifyCode(parseSaudiMobile(phone)!, '١٢٣٤٥٦');
    return client;
  }

  Matcher fails(String code) =>
      throwsA(isA<AppError>().having((e) => e.code, 'code', code));

  test('a full order with the code the apps ship', () async {
    // Guest.
    final guest = SupabaseClient(_url, key);
    clients.add(guest);
    final menu = await SupabaseCatalogueRepository(guest).load();
    expect(menu.services, isNotEmpty);
    expect(menu.services.first.turnaroundHours, isNotNull);
    final service = menu.services.first;
    final offered = menu.offered(service.id);
    final basket = Basket(serviceId: service.id)
        .withQuantity(offered[0].id, 1)
        .withQuantity(offered[1].id, 1);

    // Customer: a wrong code, then in.
    final wrong = SupabaseClient(
      _url,
      key,
      authOptions: const AuthClientOptions(authFlowType: AuthFlowType.implicit),
    );
    clients.add(wrong);
    await expectLater(
      SupabaseAuthRepository(wrong).verifyCode('+966500000103', '000000'),
      fails('wrong_otp'),
    );
    final customerClient = await signIn('0500000103');
    final auth = SupabaseAuthRepository(customerClient);
    final customer = SupabaseCustomerRepository(customerClient);
    await auth.saveName('Test New Customer');
    expect((await auth.profile()).fullName, 'Test New Customer');
    expect(await auth.staffRole(), isNull);

    final zone = menu.zones.firstWhere((z) => z.name.en == 'Olaya');
    final address = Address(
      id: newId(),
      zoneId: zone.id,
      district: 'Olaya',
      street: 'Invented Street 3',
      point: const GeoPoint(24.69, 46.685),
    );
    await customer.addAddress(address);
    await customer.addAddress(address);
    expect(
      (await customer.addresses()).where((a) => a.id == address.id),
      hasLength(1),
    );
    final slot = (await customer.slots(zone.id)).last;

    final orderId = newId();
    Future<String> book(String priceList) => customer.book(
      orderId: orderId,
      serviceId: service.id,
      quantities: basket.quantities,
      addressId: address.id,
      slot: slot,
      priceListId: priceList,
      method: PaymentMethod.cash,
      notes: '',
    );
    await expectLater(book(newId()), fails('price_changed'));
    final number = await book(menu.priceListId);
    expect(await book(menu.priceListId), number, reason: 'repeat is harmless');
    final events = <int>[];
    final live = customer.changes().listen((_) => events.add(1));
    addTearDown(live.cancel);
    // A guest needs both values, and sees the progress only.
    final guestClient = SupabaseCustomerRepository(guest);
    final tracked = await guestClient.track(number, '+966500000103');
    expect((tracked.number, tracked.status), (number, OrderStatus.booked));
    await expectLater(
      guestClient.track(number, '+966500000101'),
      fails('order_not_found'),
    );
    final pin = await customer.describePin(
      const GeoPoint(24.69, 46.685),
      arabic: true,
    );
    expect(pin.zoneId, zone.id);
    await customer.saveBusiness(name: 'Test Hotel', crNumber: '1010000001');
    expect((await customer.business())?.name, 'Test Hotel');

    var order = await customer.order(orderId);
    expect(order.order.estimatedTotal, basket.total(menu));
    expect(order.order.slotFrom, isNotNull);

    // Dispatch, through a plain client: that part is the web dashboard's.
    final dispatcher = await signIn('0500000003');
    final riderClient = await signIn('0500000005');
    final riderAuth = SupabaseAuthRepository(riderClient);
    expect(await riderAuth.staffRole(), StaffRole.rider);
    Future<void> assign(String kind) => dispatcher.rpc<void>(
      'assign_rider',
      params: {
        'p_order_id': orderId,
        'p_rider_id': riderAuth.userId,
        'p_kind': kind,
      },
    );
    await assign('pickup');

    // Rider.
    final rider = SupabaseRiderRepository(riderClient);
    final job = (await rider.jobs()).firstWhere((j) => j.order.id == orderId);
    expect(job.kind, JobKind.pickup);
    expect(job.customerPhone, '+966500000103');
    await rider.startItemizing(orderId);

    final db = RiderDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final queue = UploadQueue(
      db: db,
      files: FakeFiles(),
      backend: rider,
      userId: () => riderAuth.userId,
    );
    addTearDown(queue.close);
    final photo = processPhoto(
      img.encodeJpg(img.Image(width: 1800, height: 900)),
    );
    final first = await queue.capture(
      orderId,
      ItemDraft(itemTypeId: offered[0].id),
      photo: photo,
    );
    await queue.run();
    final second = await queue.capture(
      orderId,
      ItemDraft(
        itemTypeId: offered[1].id,
        conditions: const [ItemCondition.missingButton],
        note: 'cuff',
      ),
      photo: photo,
    );
    await queue.run();
    final extra = await queue.capture(
      orderId,
      ItemDraft(itemTypeId: offered[1].id, countOnly: true),
    );
    await queue.run();
    expect(await queue.waiting(), 0, reason: 'everything reached the backend');

    // The same photo again, as after a lost answer.
    final path = (await rider.order(orderId)).items.first.photoPath!;
    final photoId = path.split('/').last.replaceAll('.jpg', '');
    await expectLater(
      rider.uploadPhoto(
        orderId: orderId,
        itemId: first,
        photoId: photoId,
        capturedAt: DateTime.now(),
        bytes: photo,
      ),
      fails('already_exists'),
    );
    await rider.registerPhoto(photoId, first);
    await queue.remove(orderId, extra, ItemDraft(itemTypeId: offered[1].id));
    await queue.run();
    expect(await queue.waiting(), 0);
    await rider.submitItems(orderId);

    // Customer: a correction, a stale answer, then approval.
    order = await customer.order(orderId);
    final seen = order.order.revision;
    expect(order.items.map((i) => i.id), {first, second});
    expect(order.items.last.conditions, [ItemCondition.missingButton]);
    final link = await SupabasePhotoRepository(customerClient)
        .link(order.items.first.photoPath!);
    final response = await (await HttpClient().getUrl(link)).close();
    expect(response.statusCode, 200);
    await customer.requestCorrection(orderId, 'Retake the first photo');
    expect(
      (await rider.order(orderId)).correctionNote,
      'Retake the first photo',
    );
    await queue.edit(
      orderId,
      first,
      ItemDraft(itemTypeId: offered[0].id),
      photo: photo,
    );
    await queue.run();
    expect(await queue.waiting(), 0);
    await rider.submitItems(orderId);
    await expectLater(customer.confirm(orderId, seen), fails('stale_revision'));
    order = await customer.order(orderId);
    expect(order.items.first.photoPath, isNot(path), reason: 'the new version');
    await customer.confirm(orderId, order.order.revision);

    // Laundry: one item has a tear, the customer takes it back.
    final laundry = await signIn('0500000004');
    Future<void> floor(String name) =>
        laundry.rpc<void>(name, params: {'p_order_id': orderId});
    await floor('mark_received');
    await floor('start_processing');
    await laundry.rpc<void>(
      'report_issue',
      params: {'p_issue_id': newId(), 'p_item_id': second, 'p_kind': 'tear'},
    );
    order = await customer.order(orderId);
    expect(order.openIssues, 1);
    await customer.decideIssue(
      order.issues.single.id,
      IssueDecision.returnItem,
    );
    await floor('mark_ready');

    // Delivery.
    await assign('delivery');
    await rider.setOut(orderId);
    final code = await customer.deliveryCode(orderId);
    await expectLater(
      rider.completeDelivery(orderId, code),
      fails('payment_required'),
    );
    final due = (await customer.order(orderId)).due;
    final paymentId = newId();
    expect(await rider.amountDue(orderId), due);
    expect(await rider.recordCash(paymentId, orderId), due);
    expect(await rider.recordCash(paymentId, orderId), due);
    expect(await rider.amountDue(orderId), 0);
    await expectLater(rider.recordCash(newId(), orderId), fails('nothing_due'));
    await expectLater(
      rider.completeDelivery(orderId, code == '000000' ? '000001' : '000000'),
      fails('wrong_code'),
    );
    await rider.completeDelivery(orderId, code);
    order = await customer.order(orderId);
    expect(order.order.status, OrderStatus.delivered);
    expect(order.due, 0);
    expect((await rider.jobs()).where((j) => j.order.id == orderId), isEmpty);
    await expectLater(rider.order(orderId), fails('not_found'));

    final complaint = newId();
    await customer.complain(complaint, orderId, 'Test complaint');
    expect((await customer.order(orderId)).complaints.single.id, complaint);
    expect(events.length, greaterThan(1), reason: 'live updates arrived');
    await customer.deleteAddress(address.id);
    expect(
      (await customer.addresses()).where((a) => a.id == address.id),
      isEmpty,
    );
  });

  test('sealed bags, online payment and an open-order account', () async {
    final client = await signIn('0500000103');
    final auth = SupabaseAuthRepository(client);
    await auth.saveName('Test New Customer');
    final customer = SupabaseCustomerRepository(client);
    final menu = await SupabaseCatalogueRepository(client).load();
    final zone = menu.zones.firstWhere((z) => z.name.en == 'Olaya');
    final address = Address(
      id: newId(),
      zoneId: zone.id,
      district: 'Olaya',
      street: 'Invented Street 4',
    );
    await customer.addAddress(address);
    final orderId = newId();
    final type = menu.offered(menu.services.first.id).first;
    await customer.book(
      orderId: orderId,
      serviceId: menu.services.first.id,
      quantities: {type.id: 1},
      addressId: address.id,
      slot: (await customer.slots(zone.id)).last,
      priceListId: menu.priceListId,
      method: PaymentMethod.online,
    );
    await expectLater(auth.deleteAccount(), fails('open_orders'));

    final dispatcher = await signIn('0500000003');
    final riderClient = await signIn('0500000005');
    final rider = SupabaseRiderRepository(riderClient);
    await dispatcher.rpc<void>(
      'assign_rider',
      params: {
        'p_order_id': orderId,
        'p_rider_id': riderClient.auth.currentUser!.id,
        'p_kind': 'pickup',
      },
    );
    await rider.receiveBags(orderId, {newId(): 'S-١'});
    expect(await rider.bagCount(orderId), 1);

    final laundry = await signIn('0500000004');
    final floor = SupabaseRiderRepository(laundry);
    Future<void> step(String name) =>
        laundry.rpc<void>(name, params: {'p_order_id': orderId});
    await step('mark_received');
    await step('start_itemizing');
    await floor.upsertItem(
      itemId: newId(),
      orderId: orderId,
      itemTypeId: type.id,
      conditions: const [],
      countOnly: true,
    );
    await step('submit_items');
    final order = await customer.order(orderId);
    await customer.confirm(orderId, order.order.revision);

    final paymentId = newId();
    final amount = await customer.createPayment(paymentId, orderId);
    expect(amount, order.order.total);
    final provider = await const FakePaymentGateway().pay(
      paymentId: paymentId,
      amountHalalas: amount,
    );
    expect(await customer.verifyPayment(paymentId, provider), isTrue);
    expect((await customer.order(orderId)).due, 0);
  });
}
