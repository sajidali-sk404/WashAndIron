// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appName => 'غسيل وكوي';

  @override
  String get riderAppName => 'غسيل وكوي للمندوب';

  @override
  String get tabHome => 'الرئيسية';

  @override
  String get tabBasket => 'السلة';

  @override
  String get tabOrders => 'طلباتي';

  @override
  String get tabAccount => 'حسابي';

  @override
  String get heroTitle => 'نغسل ونكوي وأنت مرتاح';

  @override
  String get heroPhoto => 'صورة لكل قطعة قبل التنظيف';

  @override
  String get heroApprove => 'أنت توافق على القائمة والسعر';

  @override
  String get heroNoClean => 'لا ننظف شيئا قبل موافقتك';

  @override
  String get startOrder => 'اطلب استلام الحين';

  @override
  String get services => 'خدماتنا';

  @override
  String get popularItems => 'القطع والأسعار';

  @override
  String pricesNote(String fee) {
    return 'الأسعار تشمل الضريبة. الاستلام والتسليم: $fee';
  }

  @override
  String turnaround(String hours) {
    return 'جاهز خلال $hours ساعة';
  }

  @override
  String fromPrice(String price) {
    return 'من $price';
  }

  @override
  String get openOrder => 'افتح طلبي';

  @override
  String get orderInProgress => 'طلبك قيد التنفيذ';

  @override
  String get needsApproval => 'راجع قطعك ووافق عليها';

  @override
  String get needsDecision => 'قطعة تحتاج قرارك';

  @override
  String get chooseService => 'اختر الخدمة';

  @override
  String get addItems => 'أضف قطعك';

  @override
  String get estimateNote =>
      'هذا تقدير. تدفع فقط مقابل ما توافق عليه بعد الاستلام.';

  @override
  String get notOffered => 'غير متاح';

  @override
  String get subtotal => 'القطع';

  @override
  String get deliveryFee => 'الاستلام والتسليم';

  @override
  String get total => 'الإجمالي';

  @override
  String get estimatedTotal => 'الإجمالي التقديري';

  @override
  String get includesVat => 'يشمل ضريبة القيمة المضافة 15%';

  @override
  String get bookOrder => 'احجز الطلب';

  @override
  String get basketEmpty => 'سلتك فارغة. أضف قطعة واحدة على الأقل.';

  @override
  String increase(String item) {
    return 'إضافة $item';
  }

  @override
  String decrease(String item) {
    return 'إنقاص $item';
  }

  @override
  String get signInTitle => 'سجل الدخول أو أنشئ حسابا';

  @override
  String get signInHint => 'أدخل رقم جوالك. نرسل لك رمزا، ولا تحتاج كلمة مرور.';

  @override
  String get mobileNumber => 'رقم الجوال';

  @override
  String get sendCode => 'أرسل الرمز';

  @override
  String get invalidPhone => 'أدخل رقم جوال سعودي يبدأ بـ 05.';

  @override
  String get enterCode => 'أدخل الرمز';

  @override
  String get codeSentTo => 'أرسل إلى';

  @override
  String get codeLabel => 'الرمز من 6 أرقام';

  @override
  String get continueAction => 'متابعة';

  @override
  String get changeNumber => 'تغيير الرقم';

  @override
  String get resendCode => 'أرسل رمزا جديدا';

  @override
  String get nameTitle => 'أهلا بك. ما اسمك؟';

  @override
  String get nameHint => 'مرة واحدة فقط، ليعرف المندوب اسم صاحب الطلب.';

  @override
  String get name => 'الاسم';

  @override
  String get nameRequired => 'أدخل اسمك.';

  @override
  String get createAccount => 'إنشاء الحساب';

  @override
  String get notNow => 'ليس الآن';

  @override
  String get basketKept => 'سلتك محفوظة';

  @override
  String get whereTitle => 'من أين نستلم الملابس؟';

  @override
  String get noAddresses => 'أضف عنوانك الأول للمتابعة.';

  @override
  String get addAddress => 'إضافة عنوان';

  @override
  String get area => 'المنطقة';

  @override
  String get label => 'اسم العنوان، مثل المنزل';

  @override
  String get district => 'الحي';

  @override
  String get street => 'الشارع';

  @override
  String get building => 'المبنى';

  @override
  String get addressNotes => 'وصف الموقع (اختياري)';

  @override
  String get requiredField => 'هذا الحقل مطلوب.';

  @override
  String get saveAddress => 'حفظ العنوان';

  @override
  String get deleteAddress => 'حذف العنوان';

  @override
  String get whenTitle => 'متى يصل المندوب؟';

  @override
  String get noSlots => 'لا توجد أوقات متاحة هذا الأسبوع. حاول لاحقا.';

  @override
  String get fewPlaces => 'بقيت أماكن قليلة';

  @override
  String get reviewTitle => 'راجع حجزك';

  @override
  String get howToPay => 'كيف تريد الدفع؟';

  @override
  String get payCash => 'نقدا عند التسليم';

  @override
  String get payCashHint => 'ادفع للمندوب عند استلام ملابسك.';

  @override
  String get payOnline => 'الدفع الإلكتروني';

  @override
  String get payOnlineHint => 'ادفع بعد الموافقة على القطع.';

  @override
  String get noteForRider => 'ملاحظة للمندوب (اختياري)';

  @override
  String get confirmBooking => 'تأكيد الحجز';

  @override
  String get back => 'رجوع';

  @override
  String get change => 'تغيير';

  @override
  String get service => 'الخدمة';

  @override
  String get address => 'العنوان';

  @override
  String get pickupTime => 'وقت الاستلام';

  @override
  String get bookedTitle => 'تم حجز الاستلام';

  @override
  String get priceChanged =>
      'تم تحديث الأسعار. راجع الإجمالي الجديد قبل الحجز.';

  @override
  String get pickAnotherTime => 'حجز هذا الوقت للتو. اختر وقتا آخر.';

  @override
  String get ordersEmpty => 'لا توجد لديك طلبات بعد.';

  @override
  String get ordersGuest => 'سجل الدخول لمتابعة طلباتك.';

  @override
  String get accountGuest =>
      'يمكنك رؤية الأسعار وتجهيز سلتك بدون حساب. سجل الدخول للحجز ومتابعة الطلبات وحفظ العناوين.';

  @override
  String get orderNumber => 'طلب';

  @override
  String get progress => 'مراحل الطلب';

  @override
  String get yourItems => 'قطعك';

  @override
  String get orderAgain => 'اطلب مرة أخرى';

  @override
  String get cancelOrder => 'إلغاء الطلب';

  @override
  String get cancelQuestion => 'هل تريد إلغاء هذا الطلب؟';

  @override
  String get keepOrder => 'إبقاء الطلب';

  @override
  String get approveTitle => 'هل هذه كل القطع؟';

  @override
  String get approveHint =>
      'راجع كل صورة وحالتها وسعرها. لا يبدأ التنظيف إلا بعد تأكيدك.';

  @override
  String get youEstimated => 'تقديرك';

  @override
  String get weCounted => 'عددنا';

  @override
  String get confirmAll => 'تأكيد كل القطع';

  @override
  String get somethingWrong => 'يوجد خطأ';

  @override
  String get correctionHint =>
      'أخبرنا بما يجب تصحيحه، مثل قطعة ناقصة أو خاطئة.';

  @override
  String get sendCorrection => 'اطلب التصحيح';

  @override
  String get staleRevision => 'تغيرت القائمة أثناء المراجعة. راجعها مرة أخرى.';

  @override
  String get approvedThanks => 'تمت الموافقة. شكرا لك.';

  @override
  String get countedNoPhoto => 'عد بدون صورة';

  @override
  String get photoUnavailable => 'تعذر تحميل الصورة';

  @override
  String openPhoto(String item) {
    return 'فتح صورة $item';
  }

  @override
  String get close => 'إغلاق';

  @override
  String get condGood => 'حالة جيدة';

  @override
  String get condStain => 'بقعة';

  @override
  String get condTear => 'تمزق';

  @override
  String get condMissingButton => 'زر ناقص';

  @override
  String get condFaded => 'لون باهت';

  @override
  String get condWorn => 'مستهلك';

  @override
  String get issueTitle => 'نحتاج قرارك';

  @override
  String get issueStain => 'وجدنا بقعة جديدة';

  @override
  String get issueTear => 'وجدنا تمزقا';

  @override
  String get issueDamage => 'وجدنا ضررا';

  @override
  String get issueMissing => 'لم نجد هذه القطعة';

  @override
  String get issueOther => 'وجدنا مشكلة';

  @override
  String get issueRest => 'يستمر العمل على بقية الطلب.';

  @override
  String get cleanAnyway => 'نظفوها على أي حال';

  @override
  String get continueWithout => 'تابعوا الطلب';

  @override
  String get returnItem => 'أعيدوها دون تنظيف';

  @override
  String get removeFromBill => 'احذفوها من الفاتورة';

  @override
  String get returned => 'مرتجعة';

  @override
  String get onHold => 'موقوفة';

  @override
  String get payTitle => 'الدفع';

  @override
  String payNow(String amount) {
    return 'ادفع $amount';
  }

  @override
  String get paid => 'تم الدفع';

  @override
  String dueOnDelivery(String amount) {
    return 'ادفع $amount للمندوب عند التسليم';
  }

  @override
  String refundPending(String amount) {
    return 'مبلغ مسترد قيد التحويل: $amount';
  }

  @override
  String refunded(String amount) {
    return 'تم رد المبلغ: $amount';
  }

  @override
  String get testPayment => 'دفع تجريبي. لا يخصم أي مبلغ.';

  @override
  String get codeTitle => 'رمز التسليم';

  @override
  String get codeHint => 'أعط الرمز للمندوب بعد استلام ملابسك فقط.';

  @override
  String get showCode => 'اعرض رمز التسليم';

  @override
  String get newCode => 'احصل على رمز جديد';

  @override
  String get reportProblem => 'الإبلاغ عن مشكلة';

  @override
  String get complaintHint => 'ماذا حدث؟ بلاغك مرتبط بصور القطع.';

  @override
  String get send => 'إرسال';

  @override
  String get complaintSent => 'وصلنا بلاغك وسنتواصل معك.';

  @override
  String get complaintReply => 'رد المغسلة';

  @override
  String get language => 'اللغة';

  @override
  String get otherLanguage => 'English';

  @override
  String get savedAddresses => 'العناوين المحفوظة';

  @override
  String get signOut => 'تسجيل الخروج';

  @override
  String get deleteAccount => 'حذف الحساب';

  @override
  String get deleteAccountQuestion => 'هل تريد حذف حسابك؟';

  @override
  String get deleteAccountHint =>
      'يمسح اسمك ورقمك وعناوينك، وتبقى سجلات الطلبات والفواتير بدونها. لا يمكن التراجع.';

  @override
  String get accountDeleted => 'تم حذف حسابك.';

  @override
  String get retry => 'حاول مرة أخرى';

  @override
  String get loading => 'جاري التحميل';

  @override
  String get sBooked => 'تم الحجز';

  @override
  String get sRiderAssigned => 'تم تعيين المندوب';

  @override
  String get sItemizing => 'تصوير القطع';

  @override
  String get sAwaiting => 'بانتظار موافقتك';

  @override
  String get sConfirmed => 'تمت الموافقة';

  @override
  String get sReceived => 'في المغسلة';

  @override
  String get sProcessing => 'التنظيف والكي';

  @override
  String get sReady => 'جاهز';

  @override
  String get sOut => 'في الطريق';

  @override
  String get sDelivered => 'تم التسليم';

  @override
  String get sCancelled => 'ملغي';

  @override
  String get sUnknown => 'تم التحديث. يرجى تحديث التطبيق.';

  @override
  String get eNetwork => 'لا يوجد اتصال. تحقق من الإنترنت وحاول مرة أخرى.';

  @override
  String get eGeneric => 'حدث خطأ. حاول مرة أخرى.';

  @override
  String get eNotAllowed => 'ليست لديك صلاحية لهذا الإجراء.';

  @override
  String get eInvalidStatus => 'انتقل هذا الطلب إلى مرحلة أخرى. تم تحديثه.';

  @override
  String get eWrongOtp => 'الرمز غير صحيح أو انتهت صلاحيته.';

  @override
  String get eRateLimited => 'محاولات كثيرة. انتظر دقيقة.';

  @override
  String get eSlotFull => 'هذا الوقت ممتلئ. اختر وقتا آخر.';

  @override
  String get eZone => 'لا نخدم هذه المنطقة حاليا.';

  @override
  String get eItem => 'إحدى القطع غير متاحة لهذه الخدمة.';

  @override
  String get eOpenOrders => 'يمكنك حذف حسابك بعد انتهاء طلباتك المفتوحة.';

  @override
  String get eSession => 'سجل الدخول مرة أخرى.';

  @override
  String get ePhotoMissing => 'كل قطعة تحتاج صورة.';

  @override
  String get eStorageFull =>
      'ذاكرة الجوال ممتلئة ولم تحفظ الصورة. وفر مساحة ثم صورها مرة أخرى.';

  @override
  String get eNothingDue => 'لا يوجد مبلغ مستحق.';

  @override
  String get ePaymentRequired => 'استلم المبلغ أولا.';

  @override
  String get eWrongCode => 'الرمز غير مطابق. اطلب من العميل قراءته مرة أخرى.';

  @override
  String get eCodeNotIssued => 'اطلب من العميل فتح رمز التسليم في التطبيق.';

  @override
  String get eTooManyAttempts => 'رموز خاطئة كثيرة. اطلب من العميل رمزا جديدا.';

  @override
  String get ePaymentFailed => 'لم تتم عملية الدفع. لم يتغير طلبك.';

  @override
  String get riderSignInTitle => 'دخول المندوب';

  @override
  String get riderSignInHint => 'استخدم الرقم الذي سجله المدير.';

  @override
  String get notRider => 'هذا الحساب ليس حساب مندوب. راجع المدير.';

  @override
  String get myJobs => 'مهامي';

  @override
  String get noJobs => 'لا توجد مهام الآن. اسحب للتحديث.';

  @override
  String get pickup => 'استلام';

  @override
  String get delivery => 'توصيل';

  @override
  String get call => 'اتصال';

  @override
  String get map => 'الخريطة';

  @override
  String get cannotOpen => 'لا يوجد تطبيق يفتح ذلك.';

  @override
  String get estimateLabel => 'تقدير العميل';

  @override
  String get atDoorTitle => 'كيف ستستلم الطلب؟';

  @override
  String get photographNow => 'صور القطع الآن';

  @override
  String get sealedBags => 'طلب كبير: اختم الأكياس';

  @override
  String get sealHint =>
      'أدخل رقم كل ختم. تصور المغسلة القطع ويوافق العميل قبل التنظيف.';

  @override
  String get sealNumber => 'رقم الختم';

  @override
  String get addSeal => 'إضافة ختم';

  @override
  String get receiveBags => 'استلام الأكياس';

  @override
  String get bagsReceived => 'تم تسجيل الأكياس. أوصلها إلى المغسلة.';

  @override
  String get takePhoto => 'التقط صورة';

  @override
  String get addItem => 'إضافة قطعة';

  @override
  String get countNoPhoto => 'عد بدون صورة';

  @override
  String get countHint => 'للملابس الخاصة';

  @override
  String get itemType => 'القطعة';

  @override
  String get condition => 'الحالة';

  @override
  String get conditionNote => 'ملاحظة (اختياري)';

  @override
  String get saveItem => 'حفظ القطعة';

  @override
  String get retake => 'إعادة التصوير';

  @override
  String get remove => 'حذف';

  @override
  String get edit => 'تعديل';

  @override
  String get usePhoto => 'استخدم الصورة';

  @override
  String get cameraDenied =>
      'اسمح باستخدام الكاميرا من إعدادات الجوال لتصوير القطع.';

  @override
  String get cameraUnavailable => 'الكاميرا غير متاحة.';

  @override
  String get waitingUpload => 'بانتظار الرفع';

  @override
  String get uploaded => 'تم الرفع';

  @override
  String get uploadProblem => 'مشكلة في الرفع';

  @override
  String get sendToCustomer => 'أرسل للعميل';

  @override
  String get waitingCustomer => 'بانتظار موافقة العميل';

  @override
  String get waitingCustomerHint =>
      'ابق عند الباب إن أمكن. تتحدث هذه الشاشة تلقائيا.';

  @override
  String get fixList => 'تعديل القائمة';

  @override
  String get customerAsked => 'طلب العميل تصحيحا';

  @override
  String get fixDone => 'تم التصحيح';

  @override
  String get customerApproved => 'تمت الموافقة. اختم الكيس وأوصله إلى المغسلة.';

  @override
  String get startDelivery => 'ابدأ التوصيل';

  @override
  String get notReadyYet => 'ما زالت المغسلة تعمل على هذا الطلب.';

  @override
  String collectCash(String amount) {
    return 'استلم $amount نقدا';
  }

  @override
  String get cashReceived => 'استلمت المبلغ';

  @override
  String get nothingToCollect => 'تم الدفع. لا تستلم أي مبلغ.';

  @override
  String get customerCode => 'رمز التسليم من العميل';

  @override
  String get completeDelivery => 'إتمام التسليم';

  @override
  String get deliveryDone => 'تم التسليم. أحسنت.';

  @override
  String get signOutBlocked => 'انتظر حتى ترفع كل الصور قبل تسجيل الخروج.';

  @override
  String get discardQuestion => 'هل تريد حذف هذه القطعة؟';

  @override
  String get photoSaved => 'تم الحفظ في الجوال';

  @override
  String get seeAll => 'عرض الكل';

  @override
  String get configMissing => 'التطبيق غير مهيأ. شغله مع ملف الإعدادات.';

  @override
  String get more => 'المزيد';

  @override
  String get invalidFields => 'راجع الحقول المحددة.';

  @override
  String itemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count قطعة',
      many: '$count قطعة',
      few: '$count قطع',
      two: 'قطعتان',
      one: 'قطعة واحدة',
      zero: 'لا توجد قطع',
    );
    return '$_temp0';
  }

  @override
  String photosWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count قطعة بانتظار الرفع',
      many: '$count قطعة بانتظار الرفع',
      few: '$count قطع بانتظار الرفع',
      two: 'قطعتان بانتظار الرفع',
      one: 'قطعة واحدة بانتظار الرفع',
      zero: 'تم رفع كل شيء',
    );
    return '$_temp0';
  }

  @override
  String get quantity => 'العدد';

  @override
  String get done => 'تم';

  @override
  String typeQuantity(String item) {
    return 'اكتب عدد $item';
  }

  @override
  String get addPhoneTitle => 'أضف رقم جوالك';

  @override
  String get addPhoneHint => 'يتصل المندوب بهذا الرقم. نرسل لك رمزاً لتأكيده.';

  @override
  String get continueGoogle => 'المتابعة باستخدام Google';

  @override
  String get signInAnother => 'سجل الدخول بطريقة أخرى';

  @override
  String get mapTitle => 'حدد موقع الاستلام';

  @override
  String get mapSearch => 'ابحث عن حي أو شارع أو معلم';

  @override
  String get search => 'بحث';

  @override
  String get mapNothing => 'لم نجد الموقع. جرب اسماً آخر أو حرك الخريطة.';

  @override
  String get mapDrag => 'حرك الخريطة حتى يصبح الدبوس على باب موقعك.';

  @override
  String get myLocation => 'استخدم موقعي';

  @override
  String get confirmPlace => 'تأكيد الموقع';

  @override
  String get placeSet => 'الموقع على الخريطة';

  @override
  String get mapLabel => 'خريطة لتحديد الموقع';

  @override
  String get trackTitle => 'تتبع طلبك';

  @override
  String get trackHint => 'أدخل رقم الطلب ورقم الجوال المستخدم في الحجز.';

  @override
  String get trackNumber => 'رقم الطلب';

  @override
  String get trackShow => 'اعرض الطلب';

  @override
  String get trackApprove => 'قطعك جاهزة للموافقة. سجل الدخول لرؤية الصور.';

  @override
  String get forBusiness => 'للشركات';

  @override
  String get businessShort => 'طلبات كبيرة باسم منشأتك';

  @override
  String get businessTitle => 'خدمة غسيل للفنادق والعيادات والمطاعم والمكاتب';

  @override
  String get businessB1 => 'حتى 2000 قطعة من كل صنف';

  @override
  String get businessB2 => 'أكياس مختومة للكميات الكبيرة';

  @override
  String get businessB3 => 'نعد كل قطعة وتوافق عليها قبل التنظيف';

  @override
  String get businessStart => 'ابدأ طلب منشأة';

  @override
  String get businessOrder => 'طلب منشأة';

  @override
  String get backToPersonal => 'العودة إلى الطلب الشخصي';

  @override
  String get businessDetails => 'بيانات المنشأة';

  @override
  String get businessDetailsHint => 'نحتاجها مرة واحدة، وننسخها على كل طلب.';

  @override
  String get businessName => 'اسم المنشأة';

  @override
  String get businessCr => 'رقم السجل التجاري أو الرقم الموحد';

  @override
  String get businessVat => 'الرقم الضريبي (اختياري)';

  @override
  String get saveBusiness => 'حفظ بيانات المنشأة';

  @override
  String get businessSaved => 'حفظنا بيانات المنشأة.';

  @override
  String get eBusinessName => 'أدخل اسم المنشأة.';

  @override
  String get eCr => 'رقم السجل من 10 أرقام.';

  @override
  String get eVat => 'الرقم الضريبي من 15 رقماً، يبدأ وينتهي بالرقم 3.';

  @override
  String get eOutsideArea =>
      'لا نستلم من هذا الموقع حالياً. اختر موقعاً داخل منطقة محددة.';

  @override
  String get ePlaces => 'البحث غير متاح الآن. حرك الخريطة إلى موقعك.';

  @override
  String get eLocation =>
      'لم نتمكن من تحديد موقعك. اسمح بالموقع أو حرك الخريطة.';

  @override
  String get ePhoneTaken =>
      'هذا الرقم مرتبط بحساب آخر. اختر «سجل الدخول بطريقة أخرى» واستخدم الرقم.';

  @override
  String get eOrderNotFound => 'لا يوجد طلب بهذا الرقم والجوال.';

  @override
  String get eTries => 'محاولات كثيرة. حاول بعد ساعة أو سجل الدخول.';
}
