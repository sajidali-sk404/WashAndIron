import 'dart:async';
import 'dart:io';

import 'package:core/core.dart';
import 'package:core/testing.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  group('money', () {
    test('whole halalas become riyals without floating point', () {
      expect(Fmt.money(900, arabic: false), '9 SAR');
      expect(Fmt.money(950, arabic: false), '9.50 SAR');
      expect(Fmt.money(905, arabic: true), '9.05 ريال');
      expect(Fmt.money(-700, arabic: false), '-7 SAR');
      expect(Fmt.money(0, arabic: false), '0 SAR');
    });
    test('VAT is the 15% inside the price, as the backend counts it', () {
      expect(Fmt.vatInside(2900), 378);
    });
  });

  group('digits and phones', () {
    test('Arabic and Persian digits are accepted', () {
      expect(normaliseDigits('١٢٣۴۵6'), '123456');
      expect(digitsOnly('رمز ٢٠-٤٨'), '2048');
    });
    test('Saudi mobile numbers in every usual form', () {
      for (final input in [
        '0500000103',
        '500000103',
        '+966 50 000 0103',
        '00966500000103',
        '٠٥٠٠٠٠٠١٠٣',
      ]) {
        expect(parseSaudiMobile(input), '+966500000103', reason: input);
      }
      for (final input in ['', '0400000000', '05000001', '+971500000103']) {
        expect(parseSaudiMobile(input), isNull, reason: input);
      }
    });
  });

  test('times are shown in Riyadh, with Western digits', () {
    expect(
      Fmt.moment(DateTime.utc(2026, 12, 31, 22, 5), arabic: false),
      '1 January, 1:05 AM',
    );
    expect(Fmt.slot('17:00:00', '00:30:00', arabic: true), '5 م - 12:30 ص');
    expect(
      Fmt.date(DateTime(2026, 12, 31), arabic: false),
      'Thursday, 31 December',
    );
  });

  test('names a newer backend may send do not crash an older app', () {
    expect(OrderStatus.parse('teleported'), OrderStatus.unknown);
    expect(OrderStatus.parse(null), OrderStatus.unknown);
    expect(StaffRole.parse('drone'), StaffRole.unknown);
    expect(IssueKind.parse('shrunk'), IssueKind.unknown);
    expect(CaptureRoute.parse(null), isNull);
    expect(ItemCondition.parseAll(['stain', 'melted']), [ItemCondition.stain]);
    for (final s in OrderStatus.values.where((s) => s != OrderStatus.unknown)) {
      expect(OrderStatus.parse(s.wire), s);
    }
  });

  group('basket', () {
    test('survives storage and ignores damaged data', () {
      final basket = const Basket(serviceId: wash)
          .withQuantity(thobe, 2)
          .withOrderId('o1');
      final again = Basket.decode(basket.encode());
      expect(again.quantities, {thobe: 2});
      expect(again.orderId, 'o1');
      expect(again.encode(), isNot(contains('900')), reason: 'no prices');
      expect(Basket.decode('{broken').isEmpty, isTrue);
      expect(Basket.decode(null).isEmpty, isTrue);
    });
    test('a change is a new booking, so the order id is dropped', () {
      final basket = const Basket(
        serviceId: wash,
        quantities: {thobe: 1},
        orderId: 'o1',
      );
      expect(basket.withQuantity(thobe, 2).orderId, isNull);
      expect(basket.withService(express).orderId, isNull);
      expect(basket.withService(wash).orderId, 'o1');
    });
    test('drops items the service does not offer', () {
      final basket = const Basket(
        serviceId: express,
        quantities: {thobe: 1, blanket: 2},
      ).fitTo(testCatalogue);
      expect(basket.quantities, {thobe: 1});
      expect(basket.total(testCatalogue), 1300 + 1200);
      expect(
        const Basket(serviceId: 'gone').fitTo(testCatalogue).serviceId,
        wash,
      );
    });
  });

  test('the newest version of the main photo is shown', () {
    final item = OrderItem.fromJson({
      'id': 'i',
      'item_type_id': thobe,
      'unit_price_halalas': 900,
      'item_photos': [
        {'view_no': 2, 'version': 9, 'storage_path': 'side'},
        {'view_no': 1, 'version': 1, 'storage_path': 'old'},
        {'view_no': 1, 'version': 2, 'storage_path': 'new'},
      ],
    });
    expect(item.photoPath, 'new');
    expect(item.countOnly, isFalse);
  });

  test('money still due counts refunds', () {
    final detail = OrderDetail(
      order: testOrder(subtotal: 900),
      paid: 2900,
      refundPending: 800,
    );
    expect(detail.due, 0);
  });

  group('errors', () {
    String code(Object e) => toAppError(e).code;
    test('backend codes pass through', () {
      expect(
        code(const PostgrestException(message: 'slot_full', code: 'P0001')),
        'slot_full',
      );
      expect(
        code(const PostgrestException(message: 'whatever', code: '42501')),
        'not_allowed',
      );
      expect(
        code(
          const PostgrestException(message: 'JWT expired', code: 'PGRST301'),
        ),
        'session_expired',
      );
      expect(
        code(
          const FunctionException(
            status: 409,
            details: {'code': 'nothing_due'},
          ),
        ),
        'nothing_due',
      );
    });
    test('connection problems are recognised', () {
      expect(code(const SocketException('x')), 'network');
      expect(code(TimeoutException('x')), 'network');
      expect(code(const StorageException('x', statusCode: '503')), 'network');
    });
    test('an upload that already arrived is recognised', () {
      expect(
        code(
          const StorageException(
            'The resource already exists',
            statusCode: '409',
          ),
        ),
        'already_exists',
      );
    });
    test('unknown failures never leak their text', () {
      expect(code(StateError('secret +966500000103')), 'unknown');
      expect(
        '${toAppError(StateError('secret +966500000103'))}',
        isNot(contains('9665')),
      );
    });
  });
}
