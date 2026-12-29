// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Wash and Iron';

  @override
  String get riderAppName => 'Wash and Iron Rider';

  @override
  String get tabHome => 'Home';

  @override
  String get tabBasket => 'Basket';

  @override
  String get tabOrders => 'Orders';

  @override
  String get tabAccount => 'Account';

  @override
  String get heroTitle => 'We wash and iron while you relax';

  @override
  String get heroPhoto => 'A photo of every item before cleaning';

  @override
  String get heroApprove => 'You approve the list and the price';

  @override
  String get heroNoClean => 'Nothing is cleaned until you approve';

  @override
  String get startOrder => 'Order a pickup';

  @override
  String get services => 'Our services';

  @override
  String get popularItems => 'Items and prices';

  @override
  String pricesNote(String fee) {
    return 'Prices include VAT. Pickup and delivery: $fee';
  }

  @override
  String turnaround(String hours) {
    return 'Ready in $hours hours';
  }

  @override
  String fromPrice(String price) {
    return 'from $price';
  }

  @override
  String get openOrder => 'Open my order';

  @override
  String get orderInProgress => 'Order in progress';

  @override
  String get needsApproval => 'Review and approve your items';

  @override
  String get needsDecision => 'An item needs your decision';

  @override
  String get chooseService => 'Choose your service';

  @override
  String get addItems => 'Add your items';

  @override
  String get estimateNote =>
      'This is an estimate. You pay only for what you approve after pickup.';

  @override
  String get notOffered => 'Not offered';

  @override
  String get subtotal => 'Items';

  @override
  String get deliveryFee => 'Pickup and delivery';

  @override
  String get total => 'Total';

  @override
  String get estimatedTotal => 'Estimated total';

  @override
  String get includesVat => 'Includes 15% VAT';

  @override
  String get bookOrder => 'Book order';

  @override
  String get basketEmpty => 'Your basket is empty. Add at least one item.';

  @override
  String increase(String item) {
    return 'Add one $item';
  }

  @override
  String decrease(String item) {
    return 'Remove one $item';
  }

  @override
  String get signInTitle => 'Sign in or register';

  @override
  String get signInHint =>
      'Enter your mobile number. We send a code, so there is no password.';

  @override
  String get mobileNumber => 'Mobile number';

  @override
  String get sendCode => 'Send code';

  @override
  String get invalidPhone => 'Enter a Saudi mobile number starting with 05.';

  @override
  String get enterCode => 'Enter the code';

  @override
  String get codeSentTo => 'Sent to';

  @override
  String get codeLabel => '6-digit code';

  @override
  String get continueAction => 'Continue';

  @override
  String get changeNumber => 'Change number';

  @override
  String get resendCode => 'Send a new code';

  @override
  String get nameTitle => 'Welcome. What is your name?';

  @override
  String get nameHint =>
      'Only the first time, so the rider knows who to ask for.';

  @override
  String get name => 'Name';

  @override
  String get nameRequired => 'Enter your name.';

  @override
  String get createAccount => 'Create account';

  @override
  String get notNow => 'Not now';

  @override
  String get basketKept => 'Your basket is saved';

  @override
  String get whereTitle => 'Where should we pick up?';

  @override
  String get noAddresses => 'Add your first address to continue.';

  @override
  String get addAddress => 'Add an address';

  @override
  String get area => 'Area';

  @override
  String get label => 'Label, such as Home';

  @override
  String get district => 'District';

  @override
  String get street => 'Street';

  @override
  String get building => 'Building';

  @override
  String get addressNotes => 'Directions (optional)';

  @override
  String get requiredField => 'This field is required.';

  @override
  String get saveAddress => 'Save address';

  @override
  String get deleteAddress => 'Delete address';

  @override
  String get whenTitle => 'When should the rider come?';

  @override
  String get noSlots =>
      'No free pickup times this week. Please try again later.';

  @override
  String get fewPlaces => 'Few places left';

  @override
  String get reviewTitle => 'Review your booking';

  @override
  String get howToPay => 'How would you like to pay?';

  @override
  String get payCash => 'Cash on delivery';

  @override
  String get payCashHint => 'Pay the rider when your clothes come back.';

  @override
  String get payOnline => 'Pay online';

  @override
  String get payOnlineHint => 'Pay after you approve your items.';

  @override
  String get noteForRider => 'Note for the rider (optional)';

  @override
  String get confirmBooking => 'Confirm booking';

  @override
  String get back => 'Back';

  @override
  String get change => 'Change';

  @override
  String get service => 'Service';

  @override
  String get address => 'Address';

  @override
  String get pickupTime => 'Pickup time';

  @override
  String get bookedTitle => 'Your pickup is booked';

  @override
  String get priceChanged =>
      'Prices were updated. Please check the new total before booking.';

  @override
  String get pickAnotherTime =>
      'That time was just taken. Please choose another.';

  @override
  String get ordersEmpty => 'You have no orders yet.';

  @override
  String get ordersGuest => 'Sign in to follow your orders.';

  @override
  String get accountGuest =>
      'You can see prices and fill your basket without an account. Sign in to book, follow orders and save addresses.';

  @override
  String get orderNumber => 'Order';

  @override
  String get progress => 'Progress';

  @override
  String get yourItems => 'Your items';

  @override
  String get orderAgain => 'Order again';

  @override
  String get cancelOrder => 'Cancel order';

  @override
  String get cancelQuestion => 'Cancel this order?';

  @override
  String get keepOrder => 'Keep order';

  @override
  String get approveTitle => 'Is this everything?';

  @override
  String get approveHint =>
      'Check each photo, its condition and the price. Cleaning starts only after you confirm.';

  @override
  String get youEstimated => 'You estimated';

  @override
  String get weCounted => 'We counted';

  @override
  String get confirmAll => 'Confirm all items';

  @override
  String get somethingWrong => 'Something is wrong';

  @override
  String get correctionHint =>
      'Tell us what to fix, such as a missing or wrong item.';

  @override
  String get sendCorrection => 'Ask for a correction';

  @override
  String get staleRevision =>
      'The list changed while you were looking. Please check it again.';

  @override
  String get approvedThanks => 'Approved. Thank you.';

  @override
  String get countedNoPhoto => 'Counted, no photo';

  @override
  String get photoUnavailable => 'Photo could not be loaded';

  @override
  String openPhoto(String item) {
    return 'Open photo of $item';
  }

  @override
  String get close => 'Close';

  @override
  String get condGood => 'Good condition';

  @override
  String get condStain => 'Stain';

  @override
  String get condTear => 'Tear';

  @override
  String get condMissingButton => 'Missing button';

  @override
  String get condFaded => 'Faded';

  @override
  String get condWorn => 'Worn';

  @override
  String get issueTitle => 'We need your decision';

  @override
  String get issueStain => 'We found a new stain';

  @override
  String get issueTear => 'We found a tear';

  @override
  String get issueDamage => 'We found damage';

  @override
  String get issueMissing => 'We cannot find this item';

  @override
  String get issueOther => 'We found a problem';

  @override
  String get issueRest => 'The rest of your order carries on.';

  @override
  String get cleanAnyway => 'Clean it anyway';

  @override
  String get continueWithout => 'Continue';

  @override
  String get returnItem => 'Return it uncleaned';

  @override
  String get removeFromBill => 'Take it off the bill';

  @override
  String get returned => 'Returned';

  @override
  String get onHold => 'On hold';

  @override
  String get payTitle => 'Payment';

  @override
  String payNow(String amount) {
    return 'Pay $amount';
  }

  @override
  String get paid => 'Paid';

  @override
  String dueOnDelivery(String amount) {
    return 'Pay $amount to the rider on delivery';
  }

  @override
  String refundPending(String amount) {
    return 'Refund on its way: $amount';
  }

  @override
  String refunded(String amount) {
    return 'Refunded: $amount';
  }

  @override
  String get testPayment => 'Test payment. No money is taken.';

  @override
  String get codeTitle => 'Delivery code';

  @override
  String get codeHint =>
      'Give this code to the rider only when you have your clothes.';

  @override
  String get showCode => 'Show delivery code';

  @override
  String get newCode => 'Get a new code';

  @override
  String get reportProblem => 'Report a problem';

  @override
  String get complaintHint =>
      'What happened? Your report is linked to the item photos.';

  @override
  String get send => 'Send';

  @override
  String get complaintSent => 'We received your report and will contact you.';

  @override
  String get complaintReply => 'Reply from the laundry';

  @override
  String get language => 'Language';

  @override
  String get otherLanguage => 'العربية';

  @override
  String get savedAddresses => 'Saved addresses';

  @override
  String get signOut => 'Sign out';

  @override
  String get deleteAccount => 'Delete account';

  @override
  String get deleteAccountQuestion => 'Delete your account?';

  @override
  String get deleteAccountHint =>
      'Your name, number and addresses are erased. Order and invoice records stay without them. This cannot be undone.';

  @override
  String get accountDeleted => 'Your account was deleted.';

  @override
  String get retry => 'Try again';

  @override
  String get loading => 'Loading';

  @override
  String get sBooked => 'Booked';

  @override
  String get sRiderAssigned => 'Rider assigned';

  @override
  String get sItemizing => 'Photographing items';

  @override
  String get sAwaiting => 'Waiting for your approval';

  @override
  String get sConfirmed => 'Approved';

  @override
  String get sReceived => 'At the laundry';

  @override
  String get sProcessing => 'Cleaning and ironing';

  @override
  String get sReady => 'Ready';

  @override
  String get sOut => 'On the way';

  @override
  String get sDelivered => 'Delivered';

  @override
  String get sCancelled => 'Cancelled';

  @override
  String get sUnknown => 'Updated. Please update the app.';

  @override
  String get eNetwork => 'No connection. Check your internet and try again.';

  @override
  String get eGeneric => 'Something went wrong. Please try again.';

  @override
  String get eNotAllowed => 'You do not have permission to do this.';

  @override
  String get eInvalidStatus =>
      'This order has moved on. We refreshed it for you.';

  @override
  String get eWrongOtp => 'That code is not correct or has expired.';

  @override
  String get eRateLimited => 'Too many tries. Please wait a minute.';

  @override
  String get eSlotFull => 'That time is full. Please choose another.';

  @override
  String get eZone => 'We do not serve this area yet.';

  @override
  String get eItem => 'One of the items is not offered for this service.';

  @override
  String get eOpenOrders =>
      'You can delete your account after your open orders are finished.';

  @override
  String get eSession => 'Please sign in again.';

  @override
  String get ePhotoMissing => 'Every item needs a photo.';

  @override
  String get eStorageFull =>
      'The phone is full, so the photo was not saved. Free some space and take it again.';

  @override
  String get eNothingDue => 'Nothing is left to pay.';

  @override
  String get ePaymentRequired => 'Collect the payment first.';

  @override
  String get eWrongCode =>
      'That code does not match. Ask the customer to read it again.';

  @override
  String get eCodeNotIssued =>
      'Ask the customer to open the delivery code in the app.';

  @override
  String get eTooManyAttempts =>
      'Too many wrong codes. Ask the customer for a new code.';

  @override
  String get ePaymentFailed =>
      'The payment did not go through. No order details changed.';

  @override
  String get riderSignInTitle => 'Rider sign-in';

  @override
  String get riderSignInHint => 'Use the number your manager registered.';

  @override
  String get notRider =>
      'This account is not a rider account. Ask your manager.';

  @override
  String get myJobs => 'My jobs';

  @override
  String get noJobs => 'No jobs right now. Pull down to refresh.';

  @override
  String get pickup => 'Pickup';

  @override
  String get delivery => 'Delivery';

  @override
  String get call => 'Call';

  @override
  String get map => 'Map';

  @override
  String get cannotOpen => 'No app on this phone can open it.';

  @override
  String get estimateLabel => 'Customer estimate';

  @override
  String get atDoorTitle => 'How will you collect it?';

  @override
  String get photographNow => 'Photograph items now';

  @override
  String get sealedBags => 'Large order: seal the bags';

  @override
  String get sealHint =>
      'Enter the number on each seal. The laundry photographs the items, and the customer approves before cleaning.';

  @override
  String get sealNumber => 'Seal number';

  @override
  String get addSeal => 'Add seal';

  @override
  String get receiveBags => 'Receive the bags';

  @override
  String get bagsReceived => 'Bags recorded. Take them to the laundry.';

  @override
  String get takePhoto => 'Take photo';

  @override
  String get addItem => 'Add an item';

  @override
  String get countNoPhoto => 'Count, no photo';

  @override
  String get countHint => 'For private clothing';

  @override
  String get itemType => 'Item';

  @override
  String get condition => 'Condition';

  @override
  String get conditionNote => 'Note (optional)';

  @override
  String get saveItem => 'Save item';

  @override
  String get retake => 'Retake';

  @override
  String get remove => 'Remove';

  @override
  String get edit => 'Edit';

  @override
  String get usePhoto => 'Use this photo';

  @override
  String get cameraDenied =>
      'Allow camera access in the phone settings to photograph items.';

  @override
  String get cameraUnavailable => 'The camera is not available.';

  @override
  String get waitingUpload => 'Waiting to upload';

  @override
  String get uploaded => 'Uploaded';

  @override
  String get uploadProblem => 'Upload problem';

  @override
  String get sendToCustomer => 'Send to customer';

  @override
  String get waitingCustomer => 'Waiting for the customer to approve';

  @override
  String get waitingCustomerHint =>
      'Stay at the door if you can. This screen updates by itself.';

  @override
  String get fixList => 'Reopen the list';

  @override
  String get customerAsked => 'The customer asked for a fix';

  @override
  String get fixDone => 'I have fixed it';

  @override
  String get customerApproved =>
      'Approved. Seal the bag and take it to the laundry.';

  @override
  String get startDelivery => 'Start delivery';

  @override
  String get notReadyYet => 'The laundry is still working on this order.';

  @override
  String collectCash(String amount) {
    return 'Collect $amount in cash';
  }

  @override
  String get cashReceived => 'I received the cash';

  @override
  String get nothingToCollect => 'Already paid. Do not collect money.';

  @override
  String get customerCode => 'Delivery code from the customer';

  @override
  String get completeDelivery => 'Complete delivery';

  @override
  String get deliveryDone => 'Delivered. Well done.';

  @override
  String get signOutBlocked =>
      'Wait until all photos are uploaded before signing out.';

  @override
  String get discardQuestion => 'Remove this item?';

  @override
  String get photoSaved => 'Saved on the phone';

  @override
  String get seeAll => 'See all';

  @override
  String get configMissing =>
      'The app is not configured. Start it with the env file.';

  @override
  String get more => 'More';

  @override
  String get invalidFields => 'Check the marked fields.';

  @override
  String itemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
      zero: 'No items',
    );
    return '$_temp0';
  }

  @override
  String photosWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items waiting to upload',
      one: '1 item waiting to upload',
      zero: 'Everything is uploaded',
    );
    return '$_temp0';
  }

  @override
  String get quantity => 'Quantity';

  @override
  String get done => 'Done';

  @override
  String typeQuantity(String item) {
    return 'Type how many $item';
  }

  @override
  String get addPhoneTitle => 'Add your mobile number';

  @override
  String get addPhoneHint =>
      'The rider calls this number. We send a code to confirm it.';

  @override
  String get continueGoogle => 'Continue with Google';

  @override
  String get signInAnother => 'Sign in another way';

  @override
  String get mapTitle => 'Set the pickup place';

  @override
  String get mapSearch => 'Search a district, street or landmark';

  @override
  String get search => 'Search';

  @override
  String get mapNothing => 'No place found. Try another name, or move the map.';

  @override
  String get mapDrag => 'Move the map until the pin is on your door.';

  @override
  String get myLocation => 'Use my location';

  @override
  String get confirmPlace => 'Confirm this place';

  @override
  String get placeSet => 'Place on the map';

  @override
  String get mapLabel => 'Map for choosing the place';

  @override
  String get trackTitle => 'Track your order';

  @override
  String get trackHint =>
      'Enter your order number and the mobile number used to book.';

  @override
  String get trackNumber => 'Order number';

  @override
  String get trackShow => 'Show my order';

  @override
  String get trackApprove =>
      'Your items are ready for approval. Sign in to see the photos.';

  @override
  String get forBusiness => 'For business';

  @override
  String get businessShort => 'Large orders in your company’s name';

  @override
  String get businessTitle =>
      'Laundry for hotels, clinics, restaurants and offices';

  @override
  String get businessB1 => 'Up to 2,000 of each item';

  @override
  String get businessB2 => 'Sealed bags for large pickups';

  @override
  String get businessB3 => 'Every piece counted and approved by you';

  @override
  String get businessStart => 'Start a business order';

  @override
  String get businessOrder => 'Business order';

  @override
  String get backToPersonal => 'Back to my personal order';

  @override
  String get businessDetails => 'Business details';

  @override
  String get businessDetailsHint =>
      'Needed once. We copy them onto each order.';

  @override
  String get businessName => 'Business name';

  @override
  String get businessCr => 'Commercial registration or unified number';

  @override
  String get businessVat => 'VAT number (optional)';

  @override
  String get saveBusiness => 'Save business details';

  @override
  String get businessSaved => 'Business details saved.';

  @override
  String get eBusinessName => 'Enter the business name.';

  @override
  String get eCr => 'The registration number has 10 digits.';

  @override
  String get eVat =>
      'The VAT number has 15 digits, and starts and ends with 3.';

  @override
  String get eOutsideArea =>
      'We do not collect from this place yet. Choose a place inside a marked area.';

  @override
  String get ePlaces =>
      'Search is not available now. Move the map to your place instead.';

  @override
  String get eLocation =>
      'We could not find your location. Allow it, or move the map.';

  @override
  String get ePhoneTaken =>
      'This number already has an account. Choose “Sign in another way” and use the number.';

  @override
  String get eOrderNotFound => 'No order matches this number and mobile.';

  @override
  String get eTries => 'Too many attempts. Try again in an hour, or sign in.';
}
