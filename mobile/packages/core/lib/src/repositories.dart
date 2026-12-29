import 'dart:typed_data';

import 'models.dart';

abstract interface class AuthRepository {
  String? get userId;

  /// The signed-in user's id, starting with the current one.
  Stream<String?> get userChanges;

  /// [adding] confirms a number for the account that is signed in already.
  Future<void> sendCode(String phone, {bool adding = false});
  Future<void> verifyCode(String phone, String code, {bool adding = false});

  /// Opens Google in the browser. [userChanges] reports the result.
  Future<void> signInWithGoogle();

  /// The name Google gave, for the person to confirm.
  String? get suggestedName;
  Future<Profile> profile();
  Future<void> saveName(String name);

  /// Null when the account is not active staff.
  Future<StaffRole?> staffRole();
  Future<void> signOut();
  Future<void> deleteAccount();
}

abstract interface class CatalogueRepository {
  Future<Catalogue> load();
}

abstract interface class CustomerRepository {
  Future<List<Address>> addresses();
  Future<void> addAddress(Address address);
  Future<void> deleteAddress(String id);
  Future<List<PickupSlot>> slots(String zoneId);

  /// Returns the order number. Repeating the same [orderId] is harmless.
  Future<String> book({
    required String orderId,
    required String serviceId,
    required Map<String, int> quantities,
    required String addressId,
    required PickupSlot slot,
    required String priceListId,
    required PaymentMethod method,
    String? notes,
    String? businessId,
  });

  Future<List<Place>> searchPlaces(
    String query,
    GeoPoint near, {
    required bool arabic,
  });
  Future<PinInfo> describePin(GeoPoint point, {required bool arabic});

  /// The business this account orders for, or null.
  Future<Business?> business();
  Future<void> saveBusiness({
    required String name,
    required String crNumber,
    String? vatNumber,
  });

  /// Works without an account.
  Future<TrackedOrder> track(String number, String phone);
  Future<List<Order>> orders();
  Future<OrderDetail> order(String id);

  /// Fires when something about the orders may have changed. Fetch again then:
  /// events can be missed, so also fetch on resume.
  Stream<void> changes();
  Future<void> cancel(String orderId);
  Future<void> confirm(String orderId, int revision);
  Future<void> requestCorrection(String orderId, String note);
  Future<void> decideIssue(String issueId, IssueDecision decision);
  Future<String> deliveryCode(String orderId);
  Future<void> complain(String id, String orderId, String message);

  /// Creates the payment on the server and returns the amount it decided.
  Future<int> createPayment(String paymentId, String orderId);

  /// Asks the server to check the payment with the provider.
  Future<bool> verifyPayment(String paymentId, String providerPaymentId);
}

abstract interface class PhotoRepository {
  /// Short-lived link to a private photo.
  Future<Uri> link(String path, {bool issue = false});
}

abstract interface class RiderRepository {
  Future<List<RiderJob>> jobs();
  Future<OrderDetail> order(String id);
  Stream<void> changes();
  Future<void> startItemizing(String orderId);

  /// [seals] maps a bag id made on the phone to its seal number.
  Future<void> receiveBags(String orderId, Map<String, String> seals);
  Future<int> bagCount(String orderId);
  Future<void> submitItems(String orderId);
  Future<void> reopenItems(String orderId);
  Future<void> setOut(String orderId);

  /// What the customer still owes, in halalas. Zero when already paid.
  Future<int> amountDue(String orderId);

  /// Returns the amount recorded, in halalas.
  Future<int> recordCash(String paymentId, String orderId);

  /// Throws an AppError with the backend's reason when refused.
  Future<void> completeDelivery(String orderId, String code);
}

/// The calls the rider's upload queue makes. All are safe to repeat.
abstract interface class CaptureBackend {
  Future<void> upsertItem({
    required String itemId,
    required String orderId,
    required String itemTypeId,
    required List<ItemCondition> conditions,
    required bool countOnly,
    String? note,
  });
  Future<void> uploadPhoto({
    required String orderId,
    required String itemId,
    required String photoId,
    required DateTime capturedAt,
    required Uint8List bytes,
  });
  Future<void> registerPhoto(String photoId, String itemId);
  Future<void> removeItem(String itemId);
}
