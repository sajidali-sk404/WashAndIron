import 'package:flutter/widgets.dart';

import 'src/app_localizations.dart';

extension LocalizedContext on BuildContext {
  AppLocalizations get tr => AppLocalizations.of(this);
  bool get isArabic => tr.localeName == 'ar';
}

/// The sentence shown for a stable backend or app error code.
String errorText(AppLocalizations l, String code) => switch (code) {
  'network' => l.eNetwork,
  'not_allowed' => l.eNotAllowed,
  'invalid_status' || 'already_decided' || 'not_found' => l.eInvalidStatus,
  'wrong_otp' => l.eWrongOtp,
  'rate_limited' => l.eRateLimited,
  'slot_full' || 'slot_unavailable' => l.eSlotFull,
  'too_many_orders' => l.eTooManyOrders,
  'zone_unavailable' => l.eZone,
  'item_not_offered' || 'service_unavailable' => l.eItem,
  'price_changed' => l.priceChanged,
  'stale_revision' => l.staleRevision,
  'open_orders' => l.eOpenOrders,
  'session_expired' => l.eSession,
  'photo_missing' => l.ePhotoMissing,
  'storage_full' => l.eStorageFull,
  'nothing_due' => l.eNothingDue,
  'payment_required' => l.ePaymentRequired,
  'wrong_code' => l.eWrongCode,
  'code_not_issued' => l.eCodeNotIssued,
  'too_many_attempts' => l.eTooManyAttempts,
  'payment_failed' || 'payment_mismatch' => l.ePaymentFailed,
  'not_rider' => l.notRider,
  'uploads_waiting' => l.signOutBlocked,
  'outside_area' => l.eOutsideArea,
  'places_unavailable' => l.ePlaces,
  'location_failed' => l.eLocation,
  'phone_taken' => l.ePhoneTaken,
  'order_not_found' => l.eOrderNotFound,
  'too_many_tries' => l.eTries,
  'invalid_input' => l.errInvalidInput,
  'last_owner' => l.errLastOwner,
  'already_staff' => l.errAlreadyStaff,
  'invalid_rider' => l.errInvalidRider,
  'rider_required' => l.errRiderRequired,
  'item_on_hold' => l.errItemOnHold,
  'no_items' => l.errNoItems,
  'service_without_price' => l.errServiceWithoutPrice,
  'bad_price' => l.errBadPrice,
  'bad_area' => l.errBadArea,
  'bad_image' => l.errBadImage,
  'upload_failed' => l.errUploadFailed,
  'price_list_published' => l.errPriceListPublished,
  'confirmation_required' => l.errConfirmationRequired,
  'bad_phone' => l.errBadPhone,
  'bad_name' => l.errBadName,
  _ => l.eGeneric,
};
