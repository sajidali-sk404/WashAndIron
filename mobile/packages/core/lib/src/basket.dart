import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'models.dart';

/// A guest's basket. It holds no prices and no personal data, and never leaves
/// the phone until the customer books.
@immutable
class Basket {
  const Basket({this.serviceId, this.quantities = const {}, this.orderId});

  factory Basket.decode(String? source) {
    if (source == null) return const Basket();
    try {
      final j = jsonDecode(source) as Json;
      return Basket(
        serviceId: j['service'] as String?,
        orderId: j['order'] as String?,
        quantities: {
          for (final e in (j['items'] as Json).entries)
            if (e.value is int && (e.value as int) > 0) e.key: e.value as int,
        },
      );
    } on Object {
      return const Basket();
    }
  }

  final String? serviceId;
  final Map<String, int> quantities;

  /// Kept across retries, so booking twice makes one order.
  final String? orderId;

  int get count => quantities.values.fold(0, (a, b) => a + b);
  bool get isEmpty => quantities.isEmpty;

  String encode() =>
      jsonEncode({'service': serviceId, 'items': quantities, 'order': orderId});

  /// Any change to the basket is a new booking, so it gets a new order id.
  Basket withQuantity(String itemTypeId, int quantity, {int max = 200}) =>
      Basket(
        serviceId: serviceId,
        quantities: {...quantities, itemTypeId: quantity.clamp(0, max)}
          ..removeWhere((_, q) => q <= 0),
      );
  Basket withService(String id) =>
      id == serviceId ? this : Basket(serviceId: id, quantities: quantities);
  Basket withOrderId(String id) =>
      Basket(serviceId: serviceId, quantities: quantities, orderId: id);

  /// Drops items that are hidden or not offered for the chosen service.
  Basket fitTo(Catalogue c) {
    final service = c.service(serviceId ?? '') ?? c.services.firstOrNull;
    if (service == null) return this;
    final kept = {
      for (final e in quantities.entries)
        if (c.price(service.id, e.key) != null) e.key: e.value,
    };
    if (service.id == serviceId && mapEquals(kept, quantities)) return this;
    return Basket(serviceId: service.id, quantities: kept);
  }

  int subtotal(Catalogue c) => quantities.entries.fold(
    0,
    (sum, e) => sum + (c.price(serviceId ?? '', e.key) ?? 0) * e.value,
  );
  int total(Catalogue c) => subtotal(c) + c.deliveryFee;
}
