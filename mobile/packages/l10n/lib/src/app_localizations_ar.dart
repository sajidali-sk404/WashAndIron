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
  String get reviewTitle => 'راجع حجزك';

  @override
  String get howToPay => 'كيف تريد الدفع؟';

  @override
  String get payOnline => 'الدفع الإلكتروني';

  @override
  String get payOnlineHint => 'تدفع بعد موافقتك على القطع وقبل التوصيل.';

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
    return '$amount تدفع إلكترونياً قبل التوصيل';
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
  String get eTooManyOrders =>
      'لديك طلبات كثيرة غير منتهية. أنهِ أو ألغِ أحدها أولاً.';

  @override
  String get eSlotFull => 'هذا الوقت غير متاح. اختر وقتاً آخر.';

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
  String get ePaymentRequired =>
      'الطلب غير مدفوع. يدفع العميل إلكترونياً أولاً.';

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

  @override
  String get dashOrders => 'الطلبات';

  @override
  String get dashDispatch => 'توزيع المهام';

  @override
  String get dashCustomers => 'العملاء';

  @override
  String get dashReports => 'التقارير';

  @override
  String get dashPrices => 'القطع والأسعار';

  @override
  String get dashPlaces => 'الفروع والمواعيد';

  @override
  String get dashStaff => 'الموظفون';

  @override
  String get dashFloor => 'صالة المغسلة';

  @override
  String get dashMenu => 'قائمة الموظفين';

  @override
  String get dashAll => 'الكل';

  @override
  String get dashOpen => 'مفتوحة';

  @override
  String get dashSearch => 'رقم الطلب';

  @override
  String get dashFind => 'بحث';

  @override
  String get dashNone => 'لا توجد طلبات مطابقة.';

  @override
  String get dashNumber => 'الطلب';

  @override
  String get dashCustomer => 'العميل';

  @override
  String get dashState => 'الحالة';

  @override
  String get dashBranch => 'الفرع';

  @override
  String get dashPickup => 'الاستلام';

  @override
  String get dashRider => 'المندوب';

  @override
  String get dashHistory => 'السجل';

  @override
  String get dashNoRider => 'غير معين';

  @override
  String get dashPrev => 'الأحدث';

  @override
  String get dashNextPage => 'الأقدم';

  @override
  String get dashComplaints => 'الشكاوى';

  @override
  String get dashAnswer => 'الرد والإغلاق';

  @override
  String get dashInvoice => 'الفاتورة';

  @override
  String get dashRequestInvoice => 'طلب إصدار فاتورة';

  @override
  String get dashInvoiceRequested => 'مطلوبة';

  @override
  String get dashInvoiceIssued => 'صدرت';

  @override
  String get dashInvoiceFailed => 'لم تصدر';

  @override
  String get dashCreditNote => 'إشعار دائن';

  @override
  String get dashNoDetails => 'تم حذف البيانات';

  @override
  String get dashCancelReason => 'السبب';

  @override
  String get dashSystem => 'النظام';

  @override
  String get dispatchDeliveryJob => 'التوصيل';

  @override
  String get dispatchTitle => 'توزيع المهام';

  @override
  String get dispatchPickups => 'استلامات تحتاج مندوباً';

  @override
  String get dispatchDeliveries => 'جاهزة للتوصيل';

  @override
  String get dispatchRoad => 'مع المندوبين الآن';

  @override
  String get dispatchAssign => 'تعيين';

  @override
  String get dispatchChoose => 'اختر المندوب';

  @override
  String get dispatchSend => 'إخراج للتوصيل';

  @override
  String get dispatchNone => 'لا يوجد شيء حالياً.';

  @override
  String get dispatchNoRiders =>
      'لا يوجد مندوبون نشطون في هذا الفرع. يستطيع المالك إضافة مندوب.';

  @override
  String dispatchJobs(String count) {
    return 'المهام النشطة: $count';
  }

  @override
  String get floorTitle => 'صالة المغسلة';

  @override
  String get floorScan => 'امسح أو اكتب رقم الطلب';

  @override
  String get floorOpen => 'فتح';

  @override
  String get floorNotFound => 'لا يوجد طلب مفتوح بهذا الرقم.';

  @override
  String get floorArriving => 'في الطريق إلينا';

  @override
  String get floorToList => 'أكياس تحتاج تسجيلاً';

  @override
  String get floorWaiting => 'بانتظار العميل';

  @override
  String get floorToClean => 'جاهزة للتنظيف';

  @override
  String get floorCleaning => 'قيد التنظيف';

  @override
  String get floorDone => 'جاهزة';

  @override
  String get floorNone => 'لا يوجد';

  @override
  String floorHolds(String count) {
    return 'متوقفة: $count';
  }

  @override
  String get floorReceive => 'تسجيل الاستلام';

  @override
  String get floorList => 'بدء تسجيل القطع';

  @override
  String get floorClean => 'بدء التنظيف';

  @override
  String get floorReady => 'الطلب جاهز';

  @override
  String get floorBags => 'الأكياس المختومة';

  @override
  String get floorAddItem => 'إضافة قطعة';

  @override
  String get floorType => 'النوع';

  @override
  String get floorCondition => 'الحالة';

  @override
  String get floorNote => 'ملاحظة';

  @override
  String get floorTakePhoto => 'التقط صورة';

  @override
  String get floorRetake => 'إعادة التصوير';

  @override
  String get floorCountOnly => 'عد فقط بدون صورة';

  @override
  String get floorCountHint => 'للملابس الخاصة.';

  @override
  String get floorAddPhoto => 'إضافة مع صورة';

  @override
  String get floorAddCount => 'إضافة بدون صورة';

  @override
  String get floorSubmit => 'إرسال للعميل';

  @override
  String get floorSent => 'تم الإرسال. بانتظار موافقة العميل.';

  @override
  String get floorTakeBack => 'استرجاع للتصحيح';

  @override
  String get floorReport => 'الإبلاغ عن مشكلة';

  @override
  String get floorProblem => 'ما المشكلة؟';

  @override
  String get floorProblemPhoto => 'صورة المشكلة';

  @override
  String get floorSendProblem => 'إيقاف القطعة وسؤال العميل';

  @override
  String get floorFound => 'تم العثور على القطعة';

  @override
  String get floorCompare => 'قارن كل قطعة بصورتها.';

  @override
  String get floorReturned => 'ترجع للعميل بدون تنظيف';

  @override
  String get floorNoPhotoYet => 'بدون صورة';

  @override
  String get floorWaitingRider => 'المندوب ما زال عند العميل.';

  @override
  String get floorCorrection => 'طلب تصحيح';

  @override
  String get staffTitle => 'الموظفون';

  @override
  String get staffText =>
      'لكل موظف حساب خاص ودور واحد. لا يستطيع الموظف التسجيل بنفسه.';

  @override
  String get staffAdd => 'إضافة موظف';

  @override
  String get staffRole => 'الدور';

  @override
  String get staffBranch => 'الفرع';

  @override
  String get staffAllBranches => 'كل الفروع';

  @override
  String get staffCreate => 'إنشاء الحساب';

  @override
  String get staffCreated => 'تم إنشاء الحساب. يسجل الموظف الدخول برقم جواله.';

  @override
  String get staffActive => 'نشط';

  @override
  String get staffInactive => 'موقوف';

  @override
  String get staffSwitchOff => 'إيقاف';

  @override
  String get staffSwitchOn => 'تفعيل';

  @override
  String get staffYou => 'أنت';

  @override
  String get roleOwner => 'المالك';

  @override
  String get roleBranchManager => 'مدير الفرع';

  @override
  String get roleDispatcher => 'منسق التوصيل';

  @override
  String get roleLaundryStaff => 'موظف المغسلة';

  @override
  String get roleRider => 'المندوب';

  @override
  String get placesTitle => 'الفروع والأحياء والمواعيد';

  @override
  String get placesBranches => 'الفروع';

  @override
  String get placesZones => 'الأحياء التي نخدمها';

  @override
  String get placesSlots => 'مواعيد الاستلام الأسبوعية';

  @override
  String get placesNewBranch => 'إضافة فرع';

  @override
  String get placesNewZone => 'إضافة حي';

  @override
  String get placesNewSlot => 'إضافة موعد';

  @override
  String get placesWeekday => 'اليوم';

  @override
  String get placesFrom => 'من';

  @override
  String get placesTo => 'إلى';

  @override
  String get placesCapacity => 'عدد الطلبات';

  @override
  String get placesOn => 'نشط';

  @override
  String get placesOff => 'متوقف';

  @override
  String get placesTurnOn => 'تفعيل';

  @override
  String get placesTurnOff => 'إيقاف';

  @override
  String get placesSetArea => 'حدد على الخريطة';

  @override
  String get placesNoArea => 'غير محدد على الخريطة بعد. يختاره العميل بالاسم.';

  @override
  String placesReach(String km) {
    return 'يصل إلى $km كم من المركز';
  }

  @override
  String get placesRadius => 'المسافة من المركز (كم)';

  @override
  String get settingsTitle => 'القطع والأسعار';

  @override
  String get settingsText =>
      'الأسعار بالريال شاملة الضريبة. اترك السعر فارغاً إذا كانت الخدمة غير متاحة.';

  @override
  String get settingsFeeTitle => 'رسوم التوصيل';

  @override
  String get settingsFeeHint =>
      'تضاف إلى كل طلب جديد. الطلبات المحجوزة تحتفظ برسومها. أدخل 0 للتوصيل المجاني.';

  @override
  String get settingsFeeSave => 'حفظ رسوم التوصيل';

  @override
  String get settingsFeeSaved => 'تم تحديث رسوم التوصيل.';

  @override
  String get settingsPublish => 'نشر الأسعار';

  @override
  String get settingsPublishAsk =>
      'تطبق الأسعار على الحجوزات الجديدة، وتبقى الطلبات السابقة بأسعارها.';

  @override
  String get settingsWhen => 'تبدأ';

  @override
  String get settingsNow => 'الآن';

  @override
  String get settingsLater => 'في تاريخ لاحق';

  @override
  String get settingsDate => 'تاريخ البداية';

  @override
  String get settingsPublished => 'تم نشر الأسعار.';

  @override
  String get settingsScheduled => 'تمت جدولة الأسعار.';

  @override
  String get settingsDiscard => 'تجاهل التغييرات';

  @override
  String get settingsNoChange => 'غير سعراً أولاً.';

  @override
  String get settingsImage => 'تغيير الصورة';

  @override
  String settingsImageOf(String name) {
    return 'تغيير صورة $name';
  }

  @override
  String get settingsUndoImage => 'استخدم الرسم';

  @override
  String get settingsHide => 'إخفاء';

  @override
  String get settingsShow => 'إظهار';

  @override
  String get settingsHidden => 'مخفية';

  @override
  String get settingsNameAr => 'الاسم بالعربية';

  @override
  String get settingsNameEn => 'الاسم بالإنجليزية';

  @override
  String get settingsOrder => 'الترتيب';

  @override
  String get settingsNewItem => 'إضافة قطعة';

  @override
  String get settingsNewItemHint =>
      'تظهر القطعة الجديدة للعملاء بعد نشر سعرها.';

  @override
  String get settingsHistory => 'سجل الأسعار';

  @override
  String settingsBy(String name, String date) {
    return '$name، $date';
  }

  @override
  String get settingsCurrent => 'الحالية';

  @override
  String get settingsUpcoming => 'قادمة';

  @override
  String get settingsFirst => 'أول قائمة أسعار';

  @override
  String settingsChanged(
    String item,
    String service,
    String before,
    String after,
  ) {
    return '$item، $service: $before ← $after';
  }

  @override
  String settingsFeeChanged(String before, String after) {
    return 'رسوم التوصيل: $before ← $after';
  }

  @override
  String get settingsViewOnly => 'عرض فقط. المالك وحده يغير الأسعار والصور.';

  @override
  String get settingsServices => 'الخدمات';

  @override
  String get settingsHours => 'الساعات';

  @override
  String get settingsNothing => 'بدون سعر';

  @override
  String get reportsTitle => 'التقارير';

  @override
  String get reportsFrom => 'من';

  @override
  String get reportsTo => 'إلى';

  @override
  String get reportsShow => 'عرض';

  @override
  String get reportsBooked => 'محجوزة';

  @override
  String get reportsDelivered => 'مسلمة';

  @override
  String get reportsCancelled => 'ملغية';

  @override
  String get reportsSales => 'مبيعات الطلبات المسلمة';

  @override
  String get reportsNone => 'لا توجد طلبات في هذه الفترة.';

  @override
  String get reportsNote =>
      'حسب تاريخ الحجز. المبيعات شاملة الضريبة ورسوم التوصيل.';

  @override
  String get customersTitle => 'العملاء';

  @override
  String get customersSearch => 'الاسم أو رقم الجوال';

  @override
  String get customersNone => 'لا يوجد عملاء مطابقون.';

  @override
  String get customersOrders => 'الطلبات';

  @override
  String get commonSave => 'حفظ';

  @override
  String get commonCancel => 'إلغاء';

  @override
  String get commonAdd => 'إضافة';

  @override
  String get commonEdit => 'تعديل';

  @override
  String get commonClose => 'إغلاق';

  @override
  String get commonRemove => 'حذف';

  @override
  String get commonOptional => 'اختياري';

  @override
  String get bizBadge => 'منشأة';

  @override
  String get bizCr => 'رقم السجل التجاري أو الرقم الموحد';

  @override
  String get bizVat => 'الرقم الضريبي';

  @override
  String get dashAnswerLabel => 'ردنا';

  @override
  String get errInvalidInput => 'راجع البيانات المدخلة.';

  @override
  String get errLastOwner => 'يجب أن يبقى مالك نشط واحد على الأقل.';

  @override
  String get errAlreadyStaff => 'هذا الرقم لديه حساب موظف.';

  @override
  String get errInvalidRider => 'اختر مندوباً نشطاً من هذا الفرع.';

  @override
  String get errRiderRequired => 'عين مندوب توصيل أولاً.';

  @override
  String get errItemOnHold => 'هناك قطعة بانتظار قرار العميل.';

  @override
  String get errNoItems => 'أضف قطعة واحدة على الأقل.';

  @override
  String get errServiceWithoutPrice =>
      'تحتاج كل خدمة إلى قطعة واحدة مسعرة على الأقل.';

  @override
  String get errBadPrice => 'راجع الأسعار. استخدم أرقاماً مثل 9 أو 9.50.';

  @override
  String get errBadArea => 'اختر المركز على الخريطة ومسافة من 0.1 إلى 100 كم.';

  @override
  String get errBadImage => 'اختر صورة JPG أو PNG أو WebP أقل من 5 ميجابايت.';

  @override
  String get errUploadFailed => 'لم ترفع الصورة. حاول مرة أخرى.';

  @override
  String get errPriceListPublished =>
      'لا يمكن تعديل أسعار منشورة. احفظ قائمة جديدة.';

  @override
  String get errConfirmationRequired => 'يجب أن يوافق العميل أولاً.';

  @override
  String get errBadPhone => 'أدخل رقم جوال سعودي مثل 05XXXXXXXX.';

  @override
  String get errBadName => 'أدخل اسمك.';

  @override
  String get navMore => 'المزيد';

  @override
  String get updateApp => 'حدث التطبيق للمتابعة.';

  @override
  String get loadMore => 'عرض المزيد';

  @override
  String get choosePhoto => 'اختر صورة';

  @override
  String get staffChange => 'تغيير الدور أو الفرع';

  @override
  String get pickDate => 'اختر التاريخ';

  @override
  String get pickTime => 'اختر الوقت';

  @override
  String get outsideHours => 'اختر وقتاً ضمن ساعات الاستلام.';

  @override
  String get checkPayment => 'دفعت، تحقق الآن';

  @override
  String get payOnPage => 'تدفع في صفحة ميسر الآمنة ثم تعود إلى هنا.';

  @override
  String get notPaidYet => 'لم يصلنا الدفع بعد.';

  @override
  String openHours(String hours) {
    return 'ساعات الاستلام: $hours';
  }

  @override
  String awaitingPayment(String amount) {
    return 'غير مدفوع: $amount. لا تسلّم الطلب. يدفع العميل من التطبيق.';
  }

  @override
  String get infoSafetyTag => 'أمانك أولاً';

  @override
  String get infoSafetyTitle => 'بياناتك ومدفوعاتك في أمان';

  @override
  String get infoSafetyText =>
      'صممنا الموقع والتطبيق لحماية بياناتك من الأساس، لتطلب وأنت مطمئن.';

  @override
  String get infoSafeOrderTitle => 'طلبك محمي';

  @override
  String get infoSafeOrderText =>
      'لا تظهر تفاصيل طلبك إلا بعد الدخول برقم جوالك. التتبع برقم الطلب يعرض مرحلة الطلب فقط.';

  @override
  String get infoSafePayTitle => 'دفع آمن';

  @override
  String get infoSafePayText =>
      'بمدى أو Apple Pay أو البطاقة. لا نحفظ بيانات بطاقتك.';

  @override
  String get infoSafeTrackTitle => 'تتبع مباشر';

  @override
  String get infoSafeTrackText =>
      'اعرف أين ملابسك في كل خطوة، من الاستلام حتى التوصيل.';

  @override
  String get infoSafeInvoiceTitle => 'فاتورة ضريبية إلكترونية (قريباً)';

  @override
  String get infoSafeInvoiceText =>
      'فاتورة بضريبة القيمة المضافة مع كل طلب عند تفعيل الفوترة الإلكترونية.';

  @override
  String get infoFaqTitle => 'الأسئلة الشائعة';

  @override
  String get infoFaqText => 'لم تجد إجابتك؟ راسلنا من «تواصل معنا».';

  @override
  String get infoFaqAll => 'كل الأسئلة';

  @override
  String get infoFaqWhenQ => 'متى تستلمون ملابسي ومتى تعيدونها؟';

  @override
  String get infoFaqWhenA =>
      'تختار يوم ووقت الاستلام عند الحجز. وتُحسب مدة كل خدمة من لحظة موافقتك على القطع:';

  @override
  String get infoFaqFeeQ => 'كم رسوم التوصيل؟';

  @override
  String infoFaqFeeA(String fee) {
    return '$fee لكل طلب، شاملة ضريبة القيمة المضافة.';
  }

  @override
  String get infoFaqFeeFree => 'التوصيل مجاني.';

  @override
  String get infoFaqPayQ => 'كيف أدفع؟';

  @override
  String get infoFaqPayA =>
      'إلكترونياً بعد موافقتك على القطع والسعر. لا يوجد دفع عند الاستلام.';

  @override
  String get infoFaqTrackQ => 'كيف أعرف أين وصل طلبي؟';

  @override
  String get infoFaqTrackA =>
      'افتح طلبك لترى كل خطوة. ويمكنك أيضاً تتبعه برقم الطلب ورقم جوالك.';

  @override
  String get infoFaqBadQ => 'ماذا لو لم تعجبني النتيجة؟';

  @override
  String get infoFaqBadA => 'افتح الطلب وأرسل لنا شكوى، وسنرد عليك فيه.';

  @override
  String get infoCtaTitle => 'عندك كومة غسيل تنتظر؟ خلّها علينا.';

  @override
  String get infoCtaBook => 'اطلب استلام';

  @override
  String get infoContact => 'تواصل معنا';

  @override
  String get infoContactHours => 'نرد يومياً من 12 ظهراً حتى منتصف الليل.';

  @override
  String get infoContactWhatsapp => 'راسلنا على واتساب';

  @override
  String get infoContactCall => 'اتصل بنا';

  @override
  String get infoContactSoon =>
      'سيُضاف رقم التواصل هنا قريباً. ولطلب قائم، افتحه وأرسل شكوى.';

  @override
  String get infoFooterAbout =>
      'نستلم ملابسك من بابك، نغسلها ونكويها، ونعيدها مرتبة ومغلفة.';

  @override
  String get infoFooterContact => 'كلّمنا';

  @override
  String get infoFooterLegal => 'قانوني';

  @override
  String get infoFooterCompany => 'غسيل وكوي';

  @override
  String get infoFooterServices => 'الخدمات';

  @override
  String get infoAboutTitle => 'من نحن';

  @override
  String get infoAbout1 =>
      'غسيل وكوي مغسلة تأتي إليك: نستلم من بابك، وننظف ونكوي، ثم نعيد كل شيء إليك.';

  @override
  String get infoAbout2 =>
      'نصوّر كل قطعة عند استلامها، ولا ننظف شيئاً قبل موافقتك على القطع وحالتها والسعر.';

  @override
  String get infoLinkTrack => 'تتبع طلبك';

  @override
  String get infoRefundTitle => 'الاسترجاع والتعويض';

  @override
  String get infoRefund1 =>
      'يمكنك الإلغاء مجاناً قبل أن تغادر القطع مع المندوب.';

  @override
  String get infoRefund2 => 'لا تدفع إلا بعد موافقتك على القطع والسعر.';

  @override
  String get infoRefund3 =>
      'إذا أعيدت لك قطعة دون تنظيف تُحذف من المجموع، وتُسترد قيمتها إن كنت دفعت.';

  @override
  String get infoRefund4 =>
      'إذا لم تكن راضياً أو تضررت قطعة، افتح الطلب وأرسل شكوى، وسنرد عليك فيه.';

  @override
  String get infoLinkRefunds => 'الاسترجاع والتعويض';

  @override
  String get infoLinkBashts => 'البشوت والعبايات';

  @override
  String get infoLinkBedding => 'المفارش والبطانيات';

  @override
  String get infoLinkBusiness => 'للشركات والفنادق';

  @override
  String get infoRights => '© 2026 غسيل وكوي. مؤسسة موارد المستمرة للمقاولات';

  @override
  String get infoDraft => 'مسودة. يجب أن يراجعها محامٍ قبل الإطلاق.';

  @override
  String get infoPrivacyTitle => 'الخصوصية';

  @override
  String get infoTermsTitle => 'الشروط';

  @override
  String get infoPrivacy1 =>
      'نجمع اسمك ورقم جوالك وعنوانك وصور قطعك لتنفيذ طلبك.';

  @override
  String get infoTerms1 =>
      'سعر السلة تقديري، والسعر النهائي هو ما توافق عليه بعد عد القطع.';

  @override
  String get infoPrivacy2 =>
      'صور الاستلام خاصة. تراها أنت والموظفون المعنيون بطلبك والمالك فقط، ولا يستطيع أحد تعديلها.';

  @override
  String get infoTerms2 =>
      'لا يبدأ التنظيف قبل موافقتك على القطع وحالتها والسعر.';

  @override
  String get infoPrivacy3 =>
      'يرى المندوب بياناتك أثناء المهمة فقط، ولا يرى موظفو المغسلة رقمك أو عنوانك.';

  @override
  String get infoTerms3 =>
      'إذا ظهرت مشكلة لاحقاً، أنت تقرر ما يحدث لتلك القطعة.';

  @override
  String get infoPrivacy4 => 'يمكنك حذف حسابك من صفحة حسابي.';

  @override
  String get infoTerms4 => 'يمكنك الإلغاء مجاناً قبل خروج القطع مع المندوب.';

  @override
  String get infoVat => 'الأسعار شاملة ضريبة القيمة المضافة 15%.';

  @override
  String get notifications => 'الإشعارات';

  @override
  String get markAllRead => 'تحديد الكل كمقروء';

  @override
  String get noNotifications => 'لا توجد إشعارات بعد';

  @override
  String get unread => 'غير مقروء';

  @override
  String get noticeNewOrder => 'طلب جديد';

  @override
  String get noticeRiderAssigned => 'تم تعيين مندوب لاستلام طلبك';

  @override
  String get noticePickupAssigned => 'مهمة استلام جديدة';

  @override
  String get noticeDeliveryAssigned => 'مهمة توصيل جديدة';

  @override
  String get noticeJobRemoved => 'لم تعد هذه المهمة مسندة إليك';

  @override
  String get noticeBagsCollected => 'أكياس مختومة في الطريق إلى المغسلة';

  @override
  String get noticeApprovalNeeded => 'راجع القطع والسعر ووافق عليها';

  @override
  String get noticeCorrectionRequested => 'طلب العميل تصحيح القائمة';

  @override
  String get noticeOrderApproved => 'وافق العميل على الطلب';

  @override
  String get noticeReceived => 'وصلت ملابسك إلى المغسلة';

  @override
  String get noticeItemsArrived => 'طلب وصل إلى المغسلة';

  @override
  String get noticeCleaningStarted => 'بدأنا تنظيف طلبك';

  @override
  String get noticeReady => 'طلبك جاهز';

  @override
  String get noticeReadyToDeliver => 'طلب جاهز للتوصيل';

  @override
  String get noticeOutForDelivery => 'طلبك في الطريق إليك';

  @override
  String get noticeDelivered => 'تم توصيل طلبك';

  @override
  String get noticeDeliveryDone => 'تم توصيل الطلب';

  @override
  String get noticeCancelled => 'تم إلغاء الطلب';

  @override
  String get noticeIssueFound => 'قطعة في طلبك تحتاج إلى قرارك';

  @override
  String get noticeIssueReported => 'قطعة موقوفة بسبب مشكلة';

  @override
  String get noticeIssueDecided => 'اتخذ قرار بشأن القطعة الموقوفة';

  @override
  String get noticePaymentReceived => 'تم استلام الدفع';

  @override
  String get noticeRefundStarted => 'بدأ استرداد المبلغ';

  @override
  String get noticeComplaintFiled => 'شكوى جديدة';

  @override
  String get noticeComplaintAnswered => 'تم الرد على شكواك';

  @override
  String get noticeOther => 'تحديث على الطلب';
}
