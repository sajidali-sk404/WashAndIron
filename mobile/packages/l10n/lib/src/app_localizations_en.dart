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
  String get reviewTitle => 'Review your booking';

  @override
  String get howToPay => 'How would you like to pay?';

  @override
  String get payOnline => 'Pay online';

  @override
  String get payOnlineHint =>
      'Pay after you approve your items, before delivery.';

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
    return '$amount to pay online before delivery';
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
  String get eTooManyOrders =>
      'You have too many unfinished orders. Finish or cancel one first.';

  @override
  String get eSlotFull => 'That time is not available. Choose another.';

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
  String get ePaymentRequired =>
      'The order is not paid yet. The customer pays online first.';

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

  @override
  String get dashOrders => 'Orders';

  @override
  String get dashDispatch => 'Dispatch';

  @override
  String get dashCustomers => 'Customers';

  @override
  String get dashReports => 'Reports';

  @override
  String get dashPrices => 'Items and prices';

  @override
  String get dashPlaces => 'Branches and times';

  @override
  String get dashStaff => 'Staff';

  @override
  String get dashFloor => 'Laundry floor';

  @override
  String get dashMenu => 'Staff menu';

  @override
  String get dashAll => 'All';

  @override
  String get dashOpen => 'Open';

  @override
  String get dashSearch => 'Order number';

  @override
  String get dashFind => 'Search';

  @override
  String get dashNone => 'No orders match.';

  @override
  String get dashNumber => 'Order';

  @override
  String get dashCustomer => 'Customer';

  @override
  String get dashState => 'Status';

  @override
  String get dashBranch => 'Branch';

  @override
  String get dashPickup => 'Pickup';

  @override
  String get dashRider => 'Rider';

  @override
  String get dashHistory => 'History';

  @override
  String get dashNoRider => 'Not assigned';

  @override
  String get dashPrev => 'Newer';

  @override
  String get dashNextPage => 'Older';

  @override
  String get dashComplaints => 'Complaints';

  @override
  String get dashAnswer => 'Answer and close';

  @override
  String get dashInvoice => 'Invoice';

  @override
  String get dashRequestInvoice => 'Request invoice';

  @override
  String get dashInvoiceRequested => 'Requested';

  @override
  String get dashInvoiceIssued => 'Issued';

  @override
  String get dashInvoiceFailed => 'Failed';

  @override
  String get dashCreditNote => 'Credit note';

  @override
  String get dashNoDetails => 'Details removed';

  @override
  String get dashCancelReason => 'Reason';

  @override
  String get dashSystem => 'System';

  @override
  String get dispatchDeliveryJob => 'Delivery';

  @override
  String get dispatchTitle => 'Dispatch';

  @override
  String get dispatchPickups => 'Pickups to assign';

  @override
  String get dispatchDeliveries => 'Ready to deliver';

  @override
  String get dispatchRoad => 'With riders now';

  @override
  String get dispatchAssign => 'Assign';

  @override
  String get dispatchChoose => 'Choose a rider';

  @override
  String get dispatchSend => 'Send out';

  @override
  String get dispatchNone => 'Nothing here right now.';

  @override
  String get dispatchNoRiders =>
      'This branch has no active riders. The owner can add one.';

  @override
  String dispatchJobs(String count) {
    return '$count active jobs';
  }

  @override
  String get floorTitle => 'Laundry floor';

  @override
  String get floorScan => 'Scan or type an order number';

  @override
  String get floorOpen => 'Open';

  @override
  String get floorNotFound => 'No open order has this number.';

  @override
  String get floorArriving => 'Arriving';

  @override
  String get floorToList => 'Bags to list';

  @override
  String get floorWaiting => 'Waiting for customer';

  @override
  String get floorToClean => 'Ready to clean';

  @override
  String get floorCleaning => 'Cleaning';

  @override
  String get floorDone => 'Ready';

  @override
  String get floorNone => 'Empty';

  @override
  String floorHolds(String count) {
    return '$count on hold';
  }

  @override
  String get floorReceive => 'Mark as received';

  @override
  String get floorList => 'Start listing items';

  @override
  String get floorClean => 'Start cleaning';

  @override
  String get floorReady => 'Mark as ready';

  @override
  String get floorBags => 'Sealed bags';

  @override
  String get floorAddItem => 'Add an item';

  @override
  String get floorType => 'Type';

  @override
  String get floorCondition => 'Condition';

  @override
  String get floorNote => 'Note';

  @override
  String get floorTakePhoto => 'Take photo';

  @override
  String get floorRetake => 'Retake';

  @override
  String get floorCountOnly => 'Count only, no photo';

  @override
  String get floorCountHint => 'For private clothing.';

  @override
  String get floorAddPhoto => 'Add with photo';

  @override
  String get floorAddCount => 'Add without photo';

  @override
  String get floorSubmit => 'Send to customer';

  @override
  String get floorSent => 'Sent. Waiting for the customer to approve.';

  @override
  String get floorTakeBack => 'Take back to correct';

  @override
  String get floorReport => 'Report a problem';

  @override
  String get floorProblem => 'What is wrong?';

  @override
  String get floorProblemPhoto => 'Photo of the problem';

  @override
  String get floorSendProblem => 'Hold item and ask customer';

  @override
  String get floorFound => 'Item found';

  @override
  String get floorCompare => 'Compare each item with its photo.';

  @override
  String get floorReturned => 'Return to customer uncleaned';

  @override
  String get floorNoPhotoYet => 'Photo missing';

  @override
  String get floorWaitingRider => 'The rider is still with the customer.';

  @override
  String get floorCorrection => 'Correction requested';

  @override
  String get staffTitle => 'Staff';

  @override
  String get staffText =>
      'Each person has their own account and one role. Staff cannot register themselves.';

  @override
  String get staffAdd => 'Add a staff member';

  @override
  String get staffRole => 'Role';

  @override
  String get staffBranch => 'Branch';

  @override
  String get staffAllBranches => 'All branches';

  @override
  String get staffCreate => 'Create account';

  @override
  String get staffCreated =>
      'Account created. They sign in with their mobile number.';

  @override
  String get staffActive => 'Active';

  @override
  String get staffInactive => 'Switched off';

  @override
  String get staffSwitchOff => 'Switch off';

  @override
  String get staffSwitchOn => 'Switch on';

  @override
  String get staffYou => 'You';

  @override
  String get roleOwner => 'Owner';

  @override
  String get roleBranchManager => 'Branch manager';

  @override
  String get roleDispatcher => 'Dispatcher';

  @override
  String get roleLaundryStaff => 'Laundry staff';

  @override
  String get roleRider => 'Rider';

  @override
  String get placesTitle => 'Branches, areas and times';

  @override
  String get placesBranches => 'Branches';

  @override
  String get placesZones => 'Areas we serve';

  @override
  String get placesSlots => 'Weekly pickup times';

  @override
  String get placesNewBranch => 'Add a branch';

  @override
  String get placesNewZone => 'Add an area';

  @override
  String get placesNewSlot => 'Add a time';

  @override
  String get placesWeekday => 'Day';

  @override
  String get placesFrom => 'From';

  @override
  String get placesTo => 'To';

  @override
  String get placesCapacity => 'Orders';

  @override
  String get placesOn => 'Active';

  @override
  String get placesOff => 'Off';

  @override
  String get placesTurnOn => 'Turn on';

  @override
  String get placesTurnOff => 'Turn off';

  @override
  String get placesSetArea => 'Set on map';

  @override
  String get placesNoArea => 'Not on the map yet. Customers choose it by name.';

  @override
  String placesReach(String km) {
    return 'Reaches $km km from the middle';
  }

  @override
  String get placesRadius => 'Distance from the middle (km)';

  @override
  String get settingsTitle => 'Items and prices';

  @override
  String get settingsText =>
      'Prices in SAR, VAT included. Leave a price empty if it is not offered.';

  @override
  String get settingsFeeTitle => 'Delivery charge';

  @override
  String get settingsFeeHint =>
      'Added to every new order. Orders already booked keep theirs. Enter 0 for free delivery.';

  @override
  String get settingsFeeSave => 'Save delivery charge';

  @override
  String get settingsFeeSaved => 'Delivery charge updated.';

  @override
  String get settingsPublish => 'Publish prices';

  @override
  String get settingsPublishAsk =>
      'New bookings will use these prices. Orders already booked keep theirs.';

  @override
  String get settingsWhen => 'Start';

  @override
  String get settingsNow => 'Now';

  @override
  String get settingsLater => 'On a later date';

  @override
  String get settingsDate => 'Start date';

  @override
  String get settingsPublished => 'Prices published.';

  @override
  String get settingsScheduled => 'Prices scheduled.';

  @override
  String get settingsDiscard => 'Discard changes';

  @override
  String get settingsNoChange => 'Change a price first.';

  @override
  String get settingsImage => 'Change image';

  @override
  String settingsImageOf(String name) {
    return 'Change the image of $name';
  }

  @override
  String get settingsUndoImage => 'Use the drawing';

  @override
  String get settingsHide => 'Hide';

  @override
  String get settingsShow => 'Show';

  @override
  String get settingsHidden => 'Hidden';

  @override
  String get settingsNameAr => 'Arabic name';

  @override
  String get settingsNameEn => 'English name';

  @override
  String get settingsOrder => 'Position';

  @override
  String get settingsNewItem => 'Add an item';

  @override
  String get settingsNewItemHint =>
      'New items appear to customers once you publish a price for them.';

  @override
  String get settingsHistory => 'Price history';

  @override
  String settingsBy(String name, String date) {
    return '$name, $date';
  }

  @override
  String get settingsCurrent => 'Current';

  @override
  String get settingsUpcoming => 'Upcoming';

  @override
  String get settingsFirst => 'First price list';

  @override
  String settingsChanged(
    String item,
    String service,
    String before,
    String after,
  ) {
    return '$item, $service: $before → $after';
  }

  @override
  String settingsFeeChanged(String before, String after) {
    return 'Delivery fee: $before → $after';
  }

  @override
  String get settingsViewOnly =>
      'View only. Only the owner changes prices and images.';

  @override
  String get settingsServices => 'Services';

  @override
  String get settingsHours => 'Hours';

  @override
  String get settingsNothing => 'No price';

  @override
  String get reportsTitle => 'Reports';

  @override
  String get reportsFrom => 'From';

  @override
  String get reportsTo => 'To';

  @override
  String get reportsShow => 'Show';

  @override
  String get reportsBooked => 'Booked';

  @override
  String get reportsDelivered => 'Delivered';

  @override
  String get reportsCancelled => 'Cancelled';

  @override
  String get reportsSales => 'Delivered sales';

  @override
  String get reportsNone => 'No orders in this period.';

  @override
  String get reportsNote =>
      'By booking date. Sales include VAT and the delivery fee.';

  @override
  String get customersTitle => 'Customers';

  @override
  String get customersSearch => 'Name or mobile number';

  @override
  String get customersNone => 'No customers match.';

  @override
  String get customersOrders => 'Orders';

  @override
  String get commonSave => 'Save';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonAdd => 'Add';

  @override
  String get commonEdit => 'Edit';

  @override
  String get commonClose => 'Close';

  @override
  String get commonRemove => 'Remove';

  @override
  String get commonOptional => 'optional';

  @override
  String get bizBadge => 'Business';

  @override
  String get bizCr => 'Commercial registration or unified number';

  @override
  String get bizVat => 'VAT number';

  @override
  String get dashAnswerLabel => 'Our answer';

  @override
  String get errInvalidInput => 'Check the highlighted information.';

  @override
  String get errLastOwner => 'There must be at least one active owner.';

  @override
  String get errAlreadyStaff => 'This number already has a staff account.';

  @override
  String get errInvalidRider => 'Choose an active rider from this branch.';

  @override
  String get errRiderRequired => 'Assign a delivery rider first.';

  @override
  String get errItemOnHold => 'An item is waiting for the customer’s decision.';

  @override
  String get errNoItems => 'Add at least one item.';

  @override
  String get errServiceWithoutPrice =>
      'Each service needs at least one item with a price.';

  @override
  String get errBadPrice => 'Check the prices. Use numbers such as 9 or 9.50.';

  @override
  String get errBadArea =>
      'Choose the middle on the map and a distance from 0.1 to 100 km.';

  @override
  String get errBadImage => 'Choose a JPG, PNG or WebP image under 5 MB.';

  @override
  String get errUploadFailed => 'The image was not uploaded. Try again.';

  @override
  String get errPriceListPublished =>
      'Published prices cannot be edited. Save a new list.';

  @override
  String get errConfirmationRequired => 'The customer must approve first.';

  @override
  String get errBadPhone => 'Enter a Saudi mobile number, such as 05XXXXXXXX.';

  @override
  String get errBadName => 'Enter your name.';

  @override
  String get navMore => 'More';

  @override
  String get updateApp => 'Update the app to continue.';

  @override
  String get loadMore => 'Show more';

  @override
  String get choosePhoto => 'Choose a picture';

  @override
  String get staffChange => 'Change role or branch';

  @override
  String get pickDate => 'Choose the date';

  @override
  String get pickTime => 'Choose the time';

  @override
  String get outsideHours => 'Choose a time inside the pickup hours.';

  @override
  String get checkPayment => 'I have paid, check now';

  @override
  String get payOnPage =>
      'You pay on the secure Moyasar page, then come back here.';

  @override
  String get notPaidYet => 'We have not received the payment yet.';

  @override
  String openHours(String hours) {
    return 'Pickup hours: $hours';
  }

  @override
  String awaitingPayment(String amount) {
    return 'Not paid: $amount. Do not hand over. The customer pays in the app.';
  }

  @override
  String get infoSafetyTag => 'Your safety comes first';

  @override
  String get infoSafetyTitle => 'Your data and payments are safe';

  @override
  String get infoSafetyText =>
      'We built the website and app to protect your data from the start, so you can order with peace of mind.';

  @override
  String get infoSafeOrderTitle => 'Your order is protected';

  @override
  String get infoSafeOrderText =>
      'Your order details open only after you sign in with your mobile number. Tracking by order number shows progress only.';

  @override
  String get infoSafePayTitle => 'Secure payment';

  @override
  String get infoSafePayText =>
      'With mada, Apple Pay or card. We never store your card details.';

  @override
  String get infoSafeTrackTitle => 'Real-time tracking';

  @override
  String get infoSafeTrackText =>
      'Know where your clothes are at every step, from pickup to delivery.';

  @override
  String get infoSafeInvoiceTitle => 'Electronic tax invoice (coming soon)';

  @override
  String get infoSafeInvoiceText =>
      'A VAT invoice with every order, once electronic invoicing is switched on.';

  @override
  String get infoFaqTitle => 'Frequently asked questions';

  @override
  String get infoFaqText =>
      'Did not find your answer? Write to us from Contact us.';

  @override
  String get infoFaqAll => 'All questions';

  @override
  String get infoFaqWhenQ => 'When do you collect and return my clothes?';

  @override
  String get infoFaqWhenA =>
      'You choose the pickup date and time when you book. Each service is counted from the moment you approve the items:';

  @override
  String get infoFaqFeeQ => 'How much is the delivery fee?';

  @override
  String infoFaqFeeA(String fee) {
    return '$fee for each order, VAT included.';
  }

  @override
  String get infoFaqFeeFree => 'Delivery is free.';

  @override
  String get infoFaqPayQ => 'How do I pay?';

  @override
  String get infoFaqPayA =>
      'Online, after you approve the items and the price. There is no cash on delivery.';

  @override
  String get infoFaqTrackQ => 'How do I know where my order is?';

  @override
  String get infoFaqTrackA =>
      'Open your order to see every step. You can also track it with the order number and your mobile number.';

  @override
  String get infoFaqBadQ => 'What if I am not happy with the result?';

  @override
  String get infoFaqBadA =>
      'Open the order and send us a complaint. We answer you there.';

  @override
  String get infoCtaTitle =>
      'Is a pile of laundry waiting for you? Leave it to us.';

  @override
  String get infoCtaBook => 'Request pickup';

  @override
  String get infoContact => 'Contact us';

  @override
  String get infoContactHours => 'We reply daily from 12 noon to midnight.';

  @override
  String get infoContactWhatsapp => 'Message us on WhatsApp';

  @override
  String get infoContactCall => 'Call us';

  @override
  String get infoContactSoon =>
      'Our contact number will be added here soon. For an order you already have, open it and send a complaint.';

  @override
  String get infoFooterAbout =>
      'We pick up your clothes from your door, wash and iron them, and return them neatly wrapped.';

  @override
  String get infoFooterContact => 'Talk to us';

  @override
  String get infoFooterLegal => 'Legal';

  @override
  String get infoFooterCompany => 'Washing and ironing';

  @override
  String get infoFooterServices => 'Services';

  @override
  String get infoAboutTitle => 'Who we are';

  @override
  String get infoAbout1 =>
      'Wash and Iron is a laundry that comes to you: we collect from your door, clean and iron, and bring everything back.';

  @override
  String get infoAbout2 =>
      'Every item is photographed when we take it, and nothing is cleaned until you approve the items, their condition and the price.';

  @override
  String get infoLinkTrack => 'Track your order';

  @override
  String get infoRefundTitle => 'Refunds and compensation';

  @override
  String get infoRefund1 =>
      'You can cancel free of charge until the items leave with the rider.';

  @override
  String get infoRefund2 =>
      'You pay only after you approve the items and the price.';

  @override
  String get infoRefund3 =>
      'If an item is returned to you without cleaning, it is taken off the total, and refunded if you have paid.';

  @override
  String get infoRefund4 =>
      'If you are not happy or something was damaged, open the order and send a complaint. We answer you there.';

  @override
  String get infoLinkRefunds => 'Refunds and compensation';

  @override
  String get infoLinkBashts => 'Bishts and abayas';

  @override
  String get infoLinkBedding => 'Bedding and blankets';

  @override
  String get infoLinkBusiness => 'For companies and hotels';

  @override
  String get infoRights =>
      '© 2026 Wash and Iron. Mawarid Continuous Contracting Est.';

  @override
  String get infoDraft =>
      'Draft. A lawyer must review this text before launch.';

  @override
  String get infoPrivacyTitle => 'Privacy';

  @override
  String get infoTermsTitle => 'Terms';

  @override
  String get infoPrivacy1 =>
      'We collect your name, mobile number, address and photos of your items to run your order.';

  @override
  String get infoTerms1 =>
      'The basket price is an estimate. The final price is the one you approve after the items are counted.';

  @override
  String get infoPrivacy2 =>
      'Pickup photos are private. Only you, the staff handling your order and the owner can see them, and nobody can edit them.';

  @override
  String get infoTerms2 =>
      'Nothing is cleaned before you approve the items, their condition and the price.';

  @override
  String get infoPrivacy3 =>
      'Riders see your details only while your job is active. Laundry staff do not see your number or address.';

  @override
  String get infoTerms3 =>
      'If a problem appears later, you decide what happens to that item.';

  @override
  String get infoPrivacy4 =>
      'You can delete your account from the account page.';

  @override
  String get infoTerms4 =>
      'You can cancel free of charge until the items leave with the rider.';

  @override
  String get infoVat => 'Prices include 15% VAT.';

  @override
  String get notifications => 'Notifications';

  @override
  String get markAllRead => 'Mark all as read';

  @override
  String get noNotifications => 'No notifications yet';

  @override
  String get unread => 'Unread';

  @override
  String get noticeNewOrder => 'New order';

  @override
  String get noticeRiderAssigned => 'A rider will collect your order';

  @override
  String get noticePickupAssigned => 'New pickup job';

  @override
  String get noticeDeliveryAssigned => 'New delivery job';

  @override
  String get noticeJobRemoved => 'This job is no longer yours';

  @override
  String get noticeBagsCollected => 'Sealed bags are on the way to the laundry';

  @override
  String get noticeApprovalNeeded => 'Check your items and price, then approve';

  @override
  String get noticeCorrectionRequested => 'The customer asked for a correction';

  @override
  String get noticeOrderApproved => 'The customer approved the order';

  @override
  String get noticeReceived => 'Your laundry reached us';

  @override
  String get noticeItemsArrived => 'An order arrived at the laundry';

  @override
  String get noticeCleaningStarted => 'We started cleaning your order';

  @override
  String get noticeReady => 'Your order is ready';

  @override
  String get noticeReadyToDeliver => 'An order is ready for delivery';

  @override
  String get noticeOutForDelivery => 'Your order is out for delivery';

  @override
  String get noticeDelivered => 'Your order was delivered';

  @override
  String get noticeDeliveryDone => 'Order delivered';

  @override
  String get noticeCancelled => 'Order cancelled';

  @override
  String get noticeIssueFound => 'An item in your order needs your decision';

  @override
  String get noticeIssueReported => 'An item is on hold';

  @override
  String get noticeIssueDecided => 'A decision was made on the held item';

  @override
  String get noticePaymentReceived => 'Payment received';

  @override
  String get noticeRefundStarted => 'A refund was started';

  @override
  String get noticeComplaintFiled => 'New complaint';

  @override
  String get noticeComplaintAnswered => 'Your complaint was answered';

  @override
  String get noticeOther => 'Order update';
}
