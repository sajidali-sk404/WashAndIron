// Drives the real repositories and upload queue against the LOCAL backend
// (`npm run dev` in cloudflare/):
//   flutter test --tags backend --run-skipped
@Tags(['backend'])
library;

import 'dart:io';

import 'package:core/core.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:wash_app/rider/features/capture/database.dart';
import 'package:wash_app/rider/features/capture/photo_processor.dart';
import 'package:wash_app/rider/features/capture/upload_queue.dart';

import 'support/queue_fakes.dart';

// Needs PAYMENT_PROVIDER=fake; point API_URL at a second backend if yours takes
// real test payments.
const _url = String.fromEnvironment(
  'API_URL',
  defaultValue: 'http://127.0.0.1:8787',
);

void main() {
  // Invented data; does nothing when it is already there.
  setUpAll(() => ApiClient(_url).post('/dev/seed'));

  Future<ApiClient> signIn(String phone) async {
    final client = ApiClient(_url);
    final auth = ApiAuthRepository(client);
    await auth.sendCode(parseSaudiMobile(phone)!);
    await auth.verifyCode(parseSaudiMobile(phone)!, '١٢٣٤٥٦');
    return client;
  }

  Matcher fails(String code) =>
      throwsA(isA<AppError>().having((e) => e.code, 'code', code));

  test('a full order with the code the apps ship', () async {
    // Guest.
    final guest = ApiClient(_url);
    final menu = await ApiCatalogueRepository(guest).load();
    expect(menu.services, isNotEmpty);
    expect(menu.services.first.turnaroundHours, isNotNull);
    final service = menu.services.first;
    final offered = menu.offered(service.id);
    final basket = Basket(serviceId: service.id)
        .withQuantity(offered[0].id, 1)
        .withQuantity(offered[1].id, 1);

    // Customer: a wrong code, then in.
    final wrong = ApiClient(_url);
    await ApiAuthRepository(wrong).sendCode('+966500000103');
    await expectLater(
      ApiAuthRepository(wrong).verifyCode('+966500000103', '000000'),
      fails('wrong_otp'),
    );
    final customerClient = await signIn('0500000103');
    final auth = ApiAuthRepository(customerClient);
    final customer = ApiCustomerRepository(customerClient);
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
      time: slot.startsAt.substring(0, 5),
      priceListId: priceList,
      notes: '',
    );
    await expectLater(book(newId()), fails('price_changed'));
    final number = await book(menu.priceListId);
    expect(await book(menu.priceListId), number, reason: 'repeat is harmless');
    final events = <int>[];
    final live = customer.changes().listen((_) => events.add(1));
    addTearDown(live.cancel);
    // A guest needs both values, and sees the progress only.
    final guestClient = ApiCustomerRepository(guest);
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
    final riderAuth = ApiAuthRepository(riderClient);
    expect(await riderAuth.staffRole(), StaffRole.rider);
    Future<void> assign(String kind) => dispatcher.rpc<Object?>(
      'assign_rider',
      {'p_order_id': orderId, 'p_rider_id': riderAuth.userId, 'p_kind': kind},
    );
    await assign('pickup');

    // Rider.
    final rider = ApiRiderRepository(riderClient);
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
    final link = await ApiPhotoRepository(customerClient)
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
        laundry.rpc<Object?>(name, {'p_order_id': orderId});
    await floor('mark_received');
    await floor('start_processing');
    await laundry.rpc<Object?>('report_issue', {
      'p_issue_id': newId(),
      'p_item_id': second,
      'p_kind': 'tear',
    });
    order = await customer.order(orderId);
    expect(order.openIssues, 1);
    await customer.decideIssue(
      order.issues.single.id,
      IssueDecision.returnItem,
    );
    await floor('mark_ready');

    // Delivery: paid online first.
    await assign('delivery');
    await expectLater(rider.setOut(orderId), fails('payment_required'));
    await customer.startPayment(orderId);
    expect(await customer.checkPayment(orderId), isTrue);
    expect(await rider.amountDue(orderId), 0);
    await rider.setOut(orderId);
    final code = await customer.deliveryCode(orderId);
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
    final auth = ApiAuthRepository(client);
    await auth.saveName('Test New Customer');
    final customer = ApiCustomerRepository(client);
    final menu = await ApiCatalogueRepository(client).load();
    final zone = menu.zones.firstWhere((z) => z.name.en == 'Olaya');
    final address = Address(
      id: newId(),
      zoneId: zone.id,
      district: 'Olaya',
      street: 'Invented Street 4',
    );
    await customer.addAddress(address);
    final orderId = newId();
    final slot = (await customer.slots(zone.id)).last;
    final type = menu.offered(menu.services.first.id).first;
    await customer.book(
      orderId: orderId,
      serviceId: menu.services.first.id,
      quantities: {type.id: 1},
      addressId: address.id,
      slot: slot,
      time: slot.startsAt.substring(0, 5),
      priceListId: menu.priceListId,
    );
    await expectLater(auth.deleteAccount(), fails('open_orders'));

    final dispatcher = await signIn('0500000003');
    final riderClient = await signIn('0500000005');
    final rider = ApiRiderRepository(riderClient);
    await dispatcher.rpc<Object?>('assign_rider', {
      'p_order_id': orderId,
      'p_rider_id': riderClient.userId,
      'p_kind': 'pickup',
    });
    await rider.receiveBags(orderId, {newId(): 'S-١'});
    expect(await rider.bagCount(orderId), 1);

    final laundry = await signIn('0500000004');
    final floor = ApiRiderRepository(laundry);
    Future<void> step(String name) =>
        laundry.rpc<Object?>(name, {'p_order_id': orderId});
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

    final page = await customer.startPayment(orderId);
    expect(await customer.startPayment(orderId), page, reason: 'one page');
    expect(await customer.checkPayment(orderId), isTrue);
    expect((await customer.order(orderId)).due, 0);
  });
}
