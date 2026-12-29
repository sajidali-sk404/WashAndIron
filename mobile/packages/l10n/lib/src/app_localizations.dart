import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'src/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
  ];

  /// No description provided for @appName.
  ///
  /// In ar, this message translates to:
  /// **'غسيل وكوي'**
  String get appName;

  /// No description provided for @riderAppName.
  ///
  /// In ar, this message translates to:
  /// **'غسيل وكوي للمندوب'**
  String get riderAppName;

  /// No description provided for @tabHome.
  ///
  /// In ar, this message translates to:
  /// **'الرئيسية'**
  String get tabHome;

  /// No description provided for @tabBasket.
  ///
  /// In ar, this message translates to:
  /// **'السلة'**
  String get tabBasket;

  /// No description provided for @tabOrders.
  ///
  /// In ar, this message translates to:
  /// **'طلباتي'**
  String get tabOrders;

  /// No description provided for @tabAccount.
  ///
  /// In ar, this message translates to:
  /// **'حسابي'**
  String get tabAccount;

  /// No description provided for @heroTitle.
  ///
  /// In ar, this message translates to:
  /// **'نغسل ونكوي وأنت مرتاح'**
  String get heroTitle;

  /// No description provided for @heroPhoto.
  ///
  /// In ar, this message translates to:
  /// **'صورة لكل قطعة قبل التنظيف'**
  String get heroPhoto;

  /// No description provided for @heroApprove.
  ///
  /// In ar, this message translates to:
  /// **'أنت توافق على القائمة والسعر'**
  String get heroApprove;

  /// No description provided for @heroNoClean.
  ///
  /// In ar, this message translates to:
  /// **'لا ننظف شيئا قبل موافقتك'**
  String get heroNoClean;

  /// No description provided for @startOrder.
  ///
  /// In ar, this message translates to:
  /// **'اطلب استلام الحين'**
  String get startOrder;

  /// No description provided for @services.
  ///
  /// In ar, this message translates to:
  /// **'خدماتنا'**
  String get services;

  /// No description provided for @popularItems.
  ///
  /// In ar, this message translates to:
  /// **'القطع والأسعار'**
  String get popularItems;

  /// No description provided for @pricesNote.
  ///
  /// In ar, this message translates to:
  /// **'الأسعار تشمل الضريبة. الاستلام والتسليم: {fee}'**
  String pricesNote(String fee);

  /// No description provided for @turnaround.
  ///
  /// In ar, this message translates to:
  /// **'جاهز خلال {hours} ساعة'**
  String turnaround(String hours);

  /// No description provided for @fromPrice.
  ///
  /// In ar, this message translates to:
  /// **'من {price}'**
  String fromPrice(String price);

  /// No description provided for @openOrder.
  ///
  /// In ar, this message translates to:
  /// **'افتح طلبي'**
  String get openOrder;

  /// No description provided for @orderInProgress.
  ///
  /// In ar, this message translates to:
  /// **'طلبك قيد التنفيذ'**
  String get orderInProgress;

  /// No description provided for @needsApproval.
  ///
  /// In ar, this message translates to:
  /// **'راجع قطعك ووافق عليها'**
  String get needsApproval;

  /// No description provided for @needsDecision.
  ///
  /// In ar, this message translates to:
  /// **'قطعة تحتاج قرارك'**
  String get needsDecision;

  /// No description provided for @chooseService.
  ///
  /// In ar, this message translates to:
  /// **'اختر الخدمة'**
  String get chooseService;

  /// No description provided for @addItems.
  ///
  /// In ar, this message translates to:
  /// **'أضف قطعك'**
  String get addItems;

  /// No description provided for @estimateNote.
  ///
  /// In ar, this message translates to:
  /// **'هذا تقدير. تدفع فقط مقابل ما توافق عليه بعد الاستلام.'**
  String get estimateNote;

  /// No description provided for @notOffered.
  ///
  /// In ar, this message translates to:
  /// **'غير متاح'**
  String get notOffered;

  /// No description provided for @subtotal.
  ///
  /// In ar, this message translates to:
  /// **'القطع'**
  String get subtotal;

  /// No description provided for @deliveryFee.
  ///
  /// In ar, this message translates to:
  /// **'الاستلام والتسليم'**
  String get deliveryFee;

  /// No description provided for @total.
  ///
  /// In ar, this message translates to:
  /// **'الإجمالي'**
  String get total;

  /// No description provided for @estimatedTotal.
  ///
  /// In ar, this message translates to:
  /// **'الإجمالي التقديري'**
  String get estimatedTotal;

  /// No description provided for @includesVat.
  ///
  /// In ar, this message translates to:
  /// **'يشمل ضريبة القيمة المضافة 15%'**
  String get includesVat;

  /// No description provided for @bookOrder.
  ///
  /// In ar, this message translates to:
  /// **'احجز الطلب'**
  String get bookOrder;

  /// No description provided for @basketEmpty.
  ///
  /// In ar, this message translates to:
  /// **'سلتك فارغة. أضف قطعة واحدة على الأقل.'**
  String get basketEmpty;

  /// No description provided for @increase.
  ///
  /// In ar, this message translates to:
  /// **'إضافة {item}'**
  String increase(String item);

  /// No description provided for @decrease.
  ///
  /// In ar, this message translates to:
  /// **'إنقاص {item}'**
  String decrease(String item);

  /// No description provided for @signInTitle.
  ///
  /// In ar, this message translates to:
  /// **'سجل الدخول أو أنشئ حسابا'**
  String get signInTitle;

  /// No description provided for @signInHint.
  ///
  /// In ar, this message translates to:
  /// **'أدخل رقم جوالك. نرسل لك رمزا، ولا تحتاج كلمة مرور.'**
  String get signInHint;

  /// No description provided for @mobileNumber.
  ///
  /// In ar, this message translates to:
  /// **'رقم الجوال'**
  String get mobileNumber;

  /// No description provided for @sendCode.
  ///
  /// In ar, this message translates to:
  /// **'أرسل الرمز'**
  String get sendCode;

  /// No description provided for @invalidPhone.
  ///
  /// In ar, this message translates to:
  /// **'أدخل رقم جوال سعودي يبدأ بـ 05.'**
  String get invalidPhone;

  /// No description provided for @enterCode.
  ///
  /// In ar, this message translates to:
  /// **'أدخل الرمز'**
  String get enterCode;

  /// No description provided for @codeSentTo.
  ///
  /// In ar, this message translates to:
  /// **'أرسل إلى'**
  String get codeSentTo;

  /// No description provided for @codeLabel.
  ///
  /// In ar, this message translates to:
  /// **'الرمز من 6 أرقام'**
  String get codeLabel;

  /// No description provided for @continueAction.
  ///
  /// In ar, this message translates to:
  /// **'متابعة'**
  String get continueAction;

  /// No description provided for @changeNumber.
  ///
  /// In ar, this message translates to:
  /// **'تغيير الرقم'**
  String get changeNumber;

  /// No description provided for @resendCode.
  ///
  /// In ar, this message translates to:
  /// **'أرسل رمزا جديدا'**
  String get resendCode;

  /// No description provided for @nameTitle.
  ///
  /// In ar, this message translates to:
  /// **'أهلا بك. ما اسمك؟'**
  String get nameTitle;

  /// No description provided for @nameHint.
  ///
  /// In ar, this message translates to:
  /// **'مرة واحدة فقط، ليعرف المندوب اسم صاحب الطلب.'**
  String get nameHint;

  /// No description provided for @name.
  ///
  /// In ar, this message translates to:
  /// **'الاسم'**
  String get name;

  /// No description provided for @nameRequired.
  ///
  /// In ar, this message translates to:
  /// **'أدخل اسمك.'**
  String get nameRequired;

  /// No description provided for @createAccount.
  ///
  /// In ar, this message translates to:
  /// **'إنشاء الحساب'**
  String get createAccount;

  /// No description provided for @notNow.
  ///
  /// In ar, this message translates to:
  /// **'ليس الآن'**
  String get notNow;

  /// No description provided for @basketKept.
  ///
  /// In ar, this message translates to:
  /// **'سلتك محفوظة'**
  String get basketKept;

  /// No description provided for @whereTitle.
  ///
  /// In ar, this message translates to:
  /// **'من أين نستلم الملابس؟'**
  String get whereTitle;

  /// No description provided for @noAddresses.
  ///
  /// In ar, this message translates to:
  /// **'أضف عنوانك الأول للمتابعة.'**
  String get noAddresses;

  /// No description provided for @addAddress.
  ///
  /// In ar, this message translates to:
  /// **'إضافة عنوان'**
  String get addAddress;

  /// No description provided for @area.
  ///
  /// In ar, this message translates to:
  /// **'المنطقة'**
  String get area;

  /// No description provided for @label.
  ///
  /// In ar, this message translates to:
  /// **'اسم العنوان، مثل المنزل'**
  String get label;

  /// No description provided for @district.
  ///
  /// In ar, this message translates to:
  /// **'الحي'**
  String get district;

  /// No description provided for @street.
  ///
  /// In ar, this message translates to:
  /// **'الشارع'**
  String get street;

  /// No description provided for @building.
  ///
  /// In ar, this message translates to:
  /// **'المبنى'**
  String get building;

  /// No description provided for @addressNotes.
  ///
  /// In ar, this message translates to:
  /// **'وصف الموقع (اختياري)'**
  String get addressNotes;

  /// No description provided for @requiredField.
  ///
  /// In ar, this message translates to:
  /// **'هذا الحقل مطلوب.'**
  String get requiredField;

  /// No description provided for @saveAddress.
  ///
  /// In ar, this message translates to:
  /// **'حفظ العنوان'**
  String get saveAddress;

  /// No description provided for @deleteAddress.
  ///
  /// In ar, this message translates to:
  /// **'حذف العنوان'**
  String get deleteAddress;

  /// No description provided for @whenTitle.
  ///
  /// In ar, this message translates to:
  /// **'متى يصل المندوب؟'**
  String get whenTitle;

  /// No description provided for @noSlots.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد أوقات متاحة هذا الأسبوع. حاول لاحقا.'**
  String get noSlots;

  /// No description provided for @fewPlaces.
  ///
  /// In ar, this message translates to:
  /// **'بقيت أماكن قليلة'**
  String get fewPlaces;

  /// No description provided for @reviewTitle.
  ///
  /// In ar, this message translates to:
  /// **'راجع حجزك'**
  String get reviewTitle;

  /// No description provided for @howToPay.
  ///
  /// In ar, this message translates to:
  /// **'كيف تريد الدفع؟'**
  String get howToPay;

  /// No description provided for @payCash.
  ///
  /// In ar, this message translates to:
  /// **'نقدا عند التسليم'**
  String get payCash;

  /// No description provided for @payCashHint.
  ///
  /// In ar, this message translates to:
  /// **'ادفع للمندوب عند استلام ملابسك.'**
  String get payCashHint;

  /// No description provided for @payOnline.
  ///
  /// In ar, this message translates to:
  /// **'الدفع الإلكتروني'**
  String get payOnline;

  /// No description provided for @payOnlineHint.
  ///
  /// In ar, this message translates to:
  /// **'ادفع بعد الموافقة على القطع.'**
  String get payOnlineHint;

  /// No description provided for @noteForRider.
  ///
  /// In ar, this message translates to:
  /// **'ملاحظة للمندوب (اختياري)'**
  String get noteForRider;

  /// No description provided for @confirmBooking.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد الحجز'**
  String get confirmBooking;

  /// No description provided for @back.
  ///
  /// In ar, this message translates to:
  /// **'رجوع'**
  String get back;

  /// No description provided for @change.
  ///
  /// In ar, this message translates to:
  /// **'تغيير'**
  String get change;

  /// No description provided for @service.
  ///
  /// In ar, this message translates to:
  /// **'الخدمة'**
  String get service;

  /// No description provided for @address.
  ///
  /// In ar, this message translates to:
  /// **'العنوان'**
  String get address;

  /// No description provided for @pickupTime.
  ///
  /// In ar, this message translates to:
  /// **'وقت الاستلام'**
  String get pickupTime;

  /// No description provided for @bookedTitle.
  ///
  /// In ar, this message translates to:
  /// **'تم حجز الاستلام'**
  String get bookedTitle;

  /// No description provided for @priceChanged.
  ///
  /// In ar, this message translates to:
  /// **'تم تحديث الأسعار. راجع الإجمالي الجديد قبل الحجز.'**
  String get priceChanged;

  /// No description provided for @pickAnotherTime.
  ///
  /// In ar, this message translates to:
  /// **'حجز هذا الوقت للتو. اختر وقتا آخر.'**
  String get pickAnotherTime;

  /// No description provided for @ordersEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد لديك طلبات بعد.'**
  String get ordersEmpty;

  /// No description provided for @ordersGuest.
  ///
  /// In ar, this message translates to:
  /// **'سجل الدخول لمتابعة طلباتك.'**
  String get ordersGuest;

  /// No description provided for @accountGuest.
  ///
  /// In ar, this message translates to:
  /// **'يمكنك رؤية الأسعار وتجهيز سلتك بدون حساب. سجل الدخول للحجز ومتابعة الطلبات وحفظ العناوين.'**
  String get accountGuest;

  /// No description provided for @orderNumber.
  ///
  /// In ar, this message translates to:
  /// **'طلب'**
  String get orderNumber;

  /// No description provided for @progress.
  ///
  /// In ar, this message translates to:
  /// **'مراحل الطلب'**
  String get progress;

  /// No description provided for @yourItems.
  ///
  /// In ar, this message translates to:
  /// **'قطعك'**
  String get yourItems;

  /// No description provided for @orderAgain.
  ///
  /// In ar, this message translates to:
  /// **'اطلب مرة أخرى'**
  String get orderAgain;

  /// No description provided for @cancelOrder.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء الطلب'**
  String get cancelOrder;

  /// No description provided for @cancelQuestion.
  ///
  /// In ar, this message translates to:
  /// **'هل تريد إلغاء هذا الطلب؟'**
  String get cancelQuestion;

  /// No description provided for @keepOrder.
  ///
  /// In ar, this message translates to:
  /// **'إبقاء الطلب'**
  String get keepOrder;

  /// No description provided for @approveTitle.
  ///
  /// In ar, this message translates to:
  /// **'هل هذه كل القطع؟'**
  String get approveTitle;

  /// No description provided for @approveHint.
  ///
  /// In ar, this message translates to:
  /// **'راجع كل صورة وحالتها وسعرها. لا يبدأ التنظيف إلا بعد تأكيدك.'**
  String get approveHint;

  /// No description provided for @youEstimated.
  ///
  /// In ar, this message translates to:
  /// **'تقديرك'**
  String get youEstimated;

  /// No description provided for @weCounted.
  ///
  /// In ar, this message translates to:
  /// **'عددنا'**
  String get weCounted;

  /// No description provided for @confirmAll.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد كل القطع'**
  String get confirmAll;

  /// No description provided for @somethingWrong.
  ///
  /// In ar, this message translates to:
  /// **'يوجد خطأ'**
  String get somethingWrong;

  /// No description provided for @correctionHint.
  ///
  /// In ar, this message translates to:
  /// **'أخبرنا بما يجب تصحيحه، مثل قطعة ناقصة أو خاطئة.'**
  String get correctionHint;

  /// No description provided for @sendCorrection.
  ///
  /// In ar, this message translates to:
  /// **'اطلب التصحيح'**
  String get sendCorrection;

  /// No description provided for @staleRevision.
  ///
  /// In ar, this message translates to:
  /// **'تغيرت القائمة أثناء المراجعة. راجعها مرة أخرى.'**
  String get staleRevision;

  /// No description provided for @approvedThanks.
  ///
  /// In ar, this message translates to:
  /// **'تمت الموافقة. شكرا لك.'**
  String get approvedThanks;

  /// No description provided for @countedNoPhoto.
  ///
  /// In ar, this message translates to:
  /// **'عد بدون صورة'**
  String get countedNoPhoto;

  /// No description provided for @photoUnavailable.
  ///
  /// In ar, this message translates to:
  /// **'تعذر تحميل الصورة'**
  String get photoUnavailable;

  /// No description provided for @openPhoto.
  ///
  /// In ar, this message translates to:
  /// **'فتح صورة {item}'**
  String openPhoto(String item);

  /// No description provided for @close.
  ///
  /// In ar, this message translates to:
  /// **'إغلاق'**
  String get close;

  /// No description provided for @condGood.
  ///
  /// In ar, this message translates to:
  /// **'حالة جيدة'**
  String get condGood;

  /// No description provided for @condStain.
  ///
  /// In ar, this message translates to:
  /// **'بقعة'**
  String get condStain;

  /// No description provided for @condTear.
  ///
  /// In ar, this message translates to:
  /// **'تمزق'**
  String get condTear;

  /// No description provided for @condMissingButton.
  ///
  /// In ar, this message translates to:
  /// **'زر ناقص'**
  String get condMissingButton;

  /// No description provided for @condFaded.
  ///
  /// In ar, this message translates to:
  /// **'لون باهت'**
  String get condFaded;

  /// No description provided for @condWorn.
  ///
  /// In ar, this message translates to:
  /// **'مستهلك'**
  String get condWorn;

  /// No description provided for @issueTitle.
  ///
  /// In ar, this message translates to:
  /// **'نحتاج قرارك'**
  String get issueTitle;

  /// No description provided for @issueStain.
  ///
  /// In ar, this message translates to:
  /// **'وجدنا بقعة جديدة'**
  String get issueStain;

  /// No description provided for @issueTear.
  ///
  /// In ar, this message translates to:
  /// **'وجدنا تمزقا'**
  String get issueTear;

  /// No description provided for @issueDamage.
  ///
  /// In ar, this message translates to:
  /// **'وجدنا ضررا'**
  String get issueDamage;

  /// No description provided for @issueMissing.
  ///
  /// In ar, this message translates to:
  /// **'لم نجد هذه القطعة'**
  String get issueMissing;

  /// No description provided for @issueOther.
  ///
  /// In ar, this message translates to:
  /// **'وجدنا مشكلة'**
  String get issueOther;

  /// No description provided for @issueRest.
  ///
  /// In ar, this message translates to:
  /// **'يستمر العمل على بقية الطلب.'**
  String get issueRest;

  /// No description provided for @cleanAnyway.
  ///
  /// In ar, this message translates to:
  /// **'نظفوها على أي حال'**
  String get cleanAnyway;

  /// No description provided for @continueWithout.
  ///
  /// In ar, this message translates to:
  /// **'تابعوا الطلب'**
  String get continueWithout;

  /// No description provided for @returnItem.
  ///
  /// In ar, this message translates to:
  /// **'أعيدوها دون تنظيف'**
  String get returnItem;

  /// No description provided for @removeFromBill.
  ///
  /// In ar, this message translates to:
  /// **'احذفوها من الفاتورة'**
  String get removeFromBill;

  /// No description provided for @returned.
  ///
  /// In ar, this message translates to:
  /// **'مرتجعة'**
  String get returned;

  /// No description provided for @onHold.
  ///
  /// In ar, this message translates to:
  /// **'موقوفة'**
  String get onHold;

  /// No description provided for @payTitle.
  ///
  /// In ar, this message translates to:
  /// **'الدفع'**
  String get payTitle;

  /// No description provided for @payNow.
  ///
  /// In ar, this message translates to:
  /// **'ادفع {amount}'**
  String payNow(String amount);

  /// No description provided for @paid.
  ///
  /// In ar, this message translates to:
  /// **'تم الدفع'**
  String get paid;

  /// No description provided for @dueOnDelivery.
  ///
  /// In ar, this message translates to:
  /// **'ادفع {amount} للمندوب عند التسليم'**
  String dueOnDelivery(String amount);

  /// No description provided for @refundPending.
  ///
  /// In ar, this message translates to:
  /// **'مبلغ مسترد قيد التحويل: {amount}'**
  String refundPending(String amount);

  /// No description provided for @refunded.
  ///
  /// In ar, this message translates to:
  /// **'تم رد المبلغ: {amount}'**
  String refunded(String amount);

  /// No description provided for @testPayment.
  ///
  /// In ar, this message translates to:
  /// **'دفع تجريبي. لا يخصم أي مبلغ.'**
  String get testPayment;

  /// No description provided for @codeTitle.
  ///
  /// In ar, this message translates to:
  /// **'رمز التسليم'**
  String get codeTitle;

  /// No description provided for @codeHint.
  ///
  /// In ar, this message translates to:
  /// **'أعط الرمز للمندوب بعد استلام ملابسك فقط.'**
  String get codeHint;

  /// No description provided for @showCode.
  ///
  /// In ar, this message translates to:
  /// **'اعرض رمز التسليم'**
  String get showCode;

  /// No description provided for @newCode.
  ///
  /// In ar, this message translates to:
  /// **'احصل على رمز جديد'**
  String get newCode;

  /// No description provided for @reportProblem.
  ///
  /// In ar, this message translates to:
  /// **'الإبلاغ عن مشكلة'**
  String get reportProblem;

  /// No description provided for @complaintHint.
  ///
  /// In ar, this message translates to:
  /// **'ماذا حدث؟ بلاغك مرتبط بصور القطع.'**
  String get complaintHint;

  /// No description provided for @send.
  ///
  /// In ar, this message translates to:
  /// **'إرسال'**
  String get send;

  /// No description provided for @complaintSent.
  ///
  /// In ar, this message translates to:
  /// **'وصلنا بلاغك وسنتواصل معك.'**
  String get complaintSent;

  /// No description provided for @complaintReply.
  ///
  /// In ar, this message translates to:
  /// **'رد المغسلة'**
  String get complaintReply;

  /// No description provided for @language.
  ///
  /// In ar, this message translates to:
  /// **'اللغة'**
  String get language;

  /// No description provided for @otherLanguage.
  ///
  /// In ar, this message translates to:
  /// **'English'**
  String get otherLanguage;

  /// No description provided for @savedAddresses.
  ///
  /// In ar, this message translates to:
  /// **'العناوين المحفوظة'**
  String get savedAddresses;

  /// No description provided for @signOut.
  ///
  /// In ar, this message translates to:
  /// **'تسجيل الخروج'**
  String get signOut;

  /// No description provided for @deleteAccount.
  ///
  /// In ar, this message translates to:
  /// **'حذف الحساب'**
  String get deleteAccount;

  /// No description provided for @deleteAccountQuestion.
  ///
  /// In ar, this message translates to:
  /// **'هل تريد حذف حسابك؟'**
  String get deleteAccountQuestion;

  /// No description provided for @deleteAccountHint.
  ///
  /// In ar, this message translates to:
  /// **'يمسح اسمك ورقمك وعناوينك، وتبقى سجلات الطلبات والفواتير بدونها. لا يمكن التراجع.'**
  String get deleteAccountHint;

  /// No description provided for @accountDeleted.
  ///
  /// In ar, this message translates to:
  /// **'تم حذف حسابك.'**
  String get accountDeleted;

  /// No description provided for @retry.
  ///
  /// In ar, this message translates to:
  /// **'حاول مرة أخرى'**
  String get retry;

  /// No description provided for @loading.
  ///
  /// In ar, this message translates to:
  /// **'جاري التحميل'**
  String get loading;

  /// No description provided for @sBooked.
  ///
  /// In ar, this message translates to:
  /// **'تم الحجز'**
  String get sBooked;

  /// No description provided for @sRiderAssigned.
  ///
  /// In ar, this message translates to:
  /// **'تم تعيين المندوب'**
  String get sRiderAssigned;

  /// No description provided for @sItemizing.
  ///
  /// In ar, this message translates to:
  /// **'تصوير القطع'**
  String get sItemizing;

  /// No description provided for @sAwaiting.
  ///
  /// In ar, this message translates to:
  /// **'بانتظار موافقتك'**
  String get sAwaiting;

  /// No description provided for @sConfirmed.
  ///
  /// In ar, this message translates to:
  /// **'تمت الموافقة'**
  String get sConfirmed;

  /// No description provided for @sReceived.
  ///
  /// In ar, this message translates to:
  /// **'في المغسلة'**
  String get sReceived;

  /// No description provided for @sProcessing.
  ///
  /// In ar, this message translates to:
  /// **'التنظيف والكي'**
  String get sProcessing;

  /// No description provided for @sReady.
  ///
  /// In ar, this message translates to:
  /// **'جاهز'**
  String get sReady;

  /// No description provided for @sOut.
  ///
  /// In ar, this message translates to:
  /// **'في الطريق'**
  String get sOut;

  /// No description provided for @sDelivered.
  ///
  /// In ar, this message translates to:
  /// **'تم التسليم'**
  String get sDelivered;

  /// No description provided for @sCancelled.
  ///
  /// In ar, this message translates to:
  /// **'ملغي'**
  String get sCancelled;

  /// No description provided for @sUnknown.
  ///
  /// In ar, this message translates to:
  /// **'تم التحديث. يرجى تحديث التطبيق.'**
  String get sUnknown;

  /// No description provided for @eNetwork.
  ///
  /// In ar, this message translates to:
  /// **'لا يوجد اتصال. تحقق من الإنترنت وحاول مرة أخرى.'**
  String get eNetwork;

  /// No description provided for @eGeneric.
  ///
  /// In ar, this message translates to:
  /// **'حدث خطأ. حاول مرة أخرى.'**
  String get eGeneric;

  /// No description provided for @eNotAllowed.
  ///
  /// In ar, this message translates to:
  /// **'ليست لديك صلاحية لهذا الإجراء.'**
  String get eNotAllowed;

  /// No description provided for @eInvalidStatus.
  ///
  /// In ar, this message translates to:
  /// **'انتقل هذا الطلب إلى مرحلة أخرى. تم تحديثه.'**
  String get eInvalidStatus;

  /// No description provided for @eWrongOtp.
  ///
  /// In ar, this message translates to:
  /// **'الرمز غير صحيح أو انتهت صلاحيته.'**
  String get eWrongOtp;

  /// No description provided for @eRateLimited.
  ///
  /// In ar, this message translates to:
  /// **'محاولات كثيرة. انتظر دقيقة.'**
  String get eRateLimited;

  /// No description provided for @eSlotFull.
  ///
  /// In ar, this message translates to:
  /// **'هذا الوقت ممتلئ. اختر وقتا آخر.'**
  String get eSlotFull;

  /// No description provided for @eZone.
  ///
  /// In ar, this message translates to:
  /// **'لا نخدم هذه المنطقة حاليا.'**
  String get eZone;

  /// No description provided for @eItem.
  ///
  /// In ar, this message translates to:
  /// **'إحدى القطع غير متاحة لهذه الخدمة.'**
  String get eItem;

  /// No description provided for @eOpenOrders.
  ///
  /// In ar, this message translates to:
  /// **'يمكنك حذف حسابك بعد انتهاء طلباتك المفتوحة.'**
  String get eOpenOrders;

  /// No description provided for @eSession.
  ///
  /// In ar, this message translates to:
  /// **'سجل الدخول مرة أخرى.'**
  String get eSession;

  /// No description provided for @ePhotoMissing.
  ///
  /// In ar, this message translates to:
  /// **'كل قطعة تحتاج صورة.'**
  String get ePhotoMissing;

  /// No description provided for @eStorageFull.
  ///
  /// In ar, this message translates to:
  /// **'ذاكرة الجوال ممتلئة ولم تحفظ الصورة. وفر مساحة ثم صورها مرة أخرى.'**
  String get eStorageFull;

  /// No description provided for @eNothingDue.
  ///
  /// In ar, this message translates to:
  /// **'لا يوجد مبلغ مستحق.'**
  String get eNothingDue;

  /// No description provided for @ePaymentRequired.
  ///
  /// In ar, this message translates to:
  /// **'استلم المبلغ أولا.'**
  String get ePaymentRequired;

  /// No description provided for @eWrongCode.
  ///
  /// In ar, this message translates to:
  /// **'الرمز غير مطابق. اطلب من العميل قراءته مرة أخرى.'**
  String get eWrongCode;

  /// No description provided for @eCodeNotIssued.
  ///
  /// In ar, this message translates to:
  /// **'اطلب من العميل فتح رمز التسليم في التطبيق.'**
  String get eCodeNotIssued;

  /// No description provided for @eTooManyAttempts.
  ///
  /// In ar, this message translates to:
  /// **'رموز خاطئة كثيرة. اطلب من العميل رمزا جديدا.'**
  String get eTooManyAttempts;

  /// No description provided for @ePaymentFailed.
  ///
  /// In ar, this message translates to:
  /// **'لم تتم عملية الدفع. لم يتغير طلبك.'**
  String get ePaymentFailed;

  /// No description provided for @riderSignInTitle.
  ///
  /// In ar, this message translates to:
  /// **'دخول المندوب'**
  String get riderSignInTitle;

  /// No description provided for @riderSignInHint.
  ///
  /// In ar, this message translates to:
  /// **'استخدم الرقم الذي سجله المدير.'**
  String get riderSignInHint;

  /// No description provided for @notRider.
  ///
  /// In ar, this message translates to:
  /// **'هذا الحساب ليس حساب مندوب. راجع المدير.'**
  String get notRider;

  /// No description provided for @myJobs.
  ///
  /// In ar, this message translates to:
  /// **'مهامي'**
  String get myJobs;

  /// No description provided for @noJobs.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد مهام الآن. اسحب للتحديث.'**
  String get noJobs;

  /// No description provided for @pickup.
  ///
  /// In ar, this message translates to:
  /// **'استلام'**
  String get pickup;

  /// No description provided for @delivery.
  ///
  /// In ar, this message translates to:
  /// **'توصيل'**
  String get delivery;

  /// No description provided for @call.
  ///
  /// In ar, this message translates to:
  /// **'اتصال'**
  String get call;

  /// No description provided for @map.
  ///
  /// In ar, this message translates to:
  /// **'الخريطة'**
  String get map;

  /// No description provided for @cannotOpen.
  ///
  /// In ar, this message translates to:
  /// **'لا يوجد تطبيق يفتح ذلك.'**
  String get cannotOpen;

  /// No description provided for @estimateLabel.
  ///
  /// In ar, this message translates to:
  /// **'تقدير العميل'**
  String get estimateLabel;

  /// No description provided for @atDoorTitle.
  ///
  /// In ar, this message translates to:
  /// **'كيف ستستلم الطلب؟'**
  String get atDoorTitle;

  /// No description provided for @photographNow.
  ///
  /// In ar, this message translates to:
  /// **'صور القطع الآن'**
  String get photographNow;

  /// No description provided for @sealedBags.
  ///
  /// In ar, this message translates to:
  /// **'طلب كبير: اختم الأكياس'**
  String get sealedBags;

  /// No description provided for @sealHint.
  ///
  /// In ar, this message translates to:
  /// **'أدخل رقم كل ختم. تصور المغسلة القطع ويوافق العميل قبل التنظيف.'**
  String get sealHint;

  /// No description provided for @sealNumber.
  ///
  /// In ar, this message translates to:
  /// **'رقم الختم'**
  String get sealNumber;

  /// No description provided for @addSeal.
  ///
  /// In ar, this message translates to:
  /// **'إضافة ختم'**
  String get addSeal;

  /// No description provided for @receiveBags.
  ///
  /// In ar, this message translates to:
  /// **'استلام الأكياس'**
  String get receiveBags;

  /// No description provided for @bagsReceived.
  ///
  /// In ar, this message translates to:
  /// **'تم تسجيل الأكياس. أوصلها إلى المغسلة.'**
  String get bagsReceived;

  /// No description provided for @takePhoto.
  ///
  /// In ar, this message translates to:
  /// **'التقط صورة'**
  String get takePhoto;

  /// No description provided for @addItem.
  ///
  /// In ar, this message translates to:
  /// **'إضافة قطعة'**
  String get addItem;

  /// No description provided for @countNoPhoto.
  ///
  /// In ar, this message translates to:
  /// **'عد بدون صورة'**
  String get countNoPhoto;

  /// No description provided for @countHint.
  ///
  /// In ar, this message translates to:
  /// **'للملابس الخاصة'**
  String get countHint;

  /// No description provided for @itemType.
  ///
  /// In ar, this message translates to:
  /// **'القطعة'**
  String get itemType;

  /// No description provided for @condition.
  ///
  /// In ar, this message translates to:
  /// **'الحالة'**
  String get condition;

  /// No description provided for @conditionNote.
  ///
  /// In ar, this message translates to:
  /// **'ملاحظة (اختياري)'**
  String get conditionNote;

  /// No description provided for @saveItem.
  ///
  /// In ar, this message translates to:
  /// **'حفظ القطعة'**
  String get saveItem;

  /// No description provided for @retake.
  ///
  /// In ar, this message translates to:
  /// **'إعادة التصوير'**
  String get retake;

  /// No description provided for @remove.
  ///
  /// In ar, this message translates to:
  /// **'حذف'**
  String get remove;

  /// No description provided for @edit.
  ///
  /// In ar, this message translates to:
  /// **'تعديل'**
  String get edit;

  /// No description provided for @usePhoto.
  ///
  /// In ar, this message translates to:
  /// **'استخدم الصورة'**
  String get usePhoto;

  /// No description provided for @cameraDenied.
  ///
  /// In ar, this message translates to:
  /// **'اسمح باستخدام الكاميرا من إعدادات الجوال لتصوير القطع.'**
  String get cameraDenied;

  /// No description provided for @cameraUnavailable.
  ///
  /// In ar, this message translates to:
  /// **'الكاميرا غير متاحة.'**
  String get cameraUnavailable;

  /// No description provided for @waitingUpload.
  ///
  /// In ar, this message translates to:
  /// **'بانتظار الرفع'**
  String get waitingUpload;

  /// No description provided for @uploaded.
  ///
  /// In ar, this message translates to:
  /// **'تم الرفع'**
  String get uploaded;

  /// No description provided for @uploadProblem.
  ///
  /// In ar, this message translates to:
  /// **'مشكلة في الرفع'**
  String get uploadProblem;

  /// No description provided for @sendToCustomer.
  ///
  /// In ar, this message translates to:
  /// **'أرسل للعميل'**
  String get sendToCustomer;

  /// No description provided for @waitingCustomer.
  ///
  /// In ar, this message translates to:
  /// **'بانتظار موافقة العميل'**
  String get waitingCustomer;

  /// No description provided for @waitingCustomerHint.
  ///
  /// In ar, this message translates to:
  /// **'ابق عند الباب إن أمكن. تتحدث هذه الشاشة تلقائيا.'**
  String get waitingCustomerHint;

  /// No description provided for @fixList.
  ///
  /// In ar, this message translates to:
  /// **'تعديل القائمة'**
  String get fixList;

  /// No description provided for @customerAsked.
  ///
  /// In ar, this message translates to:
  /// **'طلب العميل تصحيحا'**
  String get customerAsked;

  /// No description provided for @fixDone.
  ///
  /// In ar, this message translates to:
  /// **'تم التصحيح'**
  String get fixDone;

  /// No description provided for @customerApproved.
  ///
  /// In ar, this message translates to:
  /// **'تمت الموافقة. اختم الكيس وأوصله إلى المغسلة.'**
  String get customerApproved;

  /// No description provided for @startDelivery.
  ///
  /// In ar, this message translates to:
  /// **'ابدأ التوصيل'**
  String get startDelivery;

  /// No description provided for @notReadyYet.
  ///
  /// In ar, this message translates to:
  /// **'ما زالت المغسلة تعمل على هذا الطلب.'**
  String get notReadyYet;

  /// No description provided for @collectCash.
  ///
  /// In ar, this message translates to:
  /// **'استلم {amount} نقدا'**
  String collectCash(String amount);

  /// No description provided for @cashReceived.
  ///
  /// In ar, this message translates to:
  /// **'استلمت المبلغ'**
  String get cashReceived;

  /// No description provided for @nothingToCollect.
  ///
  /// In ar, this message translates to:
  /// **'تم الدفع. لا تستلم أي مبلغ.'**
  String get nothingToCollect;

  /// No description provided for @customerCode.
  ///
  /// In ar, this message translates to:
  /// **'رمز التسليم من العميل'**
  String get customerCode;

  /// No description provided for @completeDelivery.
  ///
  /// In ar, this message translates to:
  /// **'إتمام التسليم'**
  String get completeDelivery;

  /// No description provided for @deliveryDone.
  ///
  /// In ar, this message translates to:
  /// **'تم التسليم. أحسنت.'**
  String get deliveryDone;

  /// No description provided for @signOutBlocked.
  ///
  /// In ar, this message translates to:
  /// **'انتظر حتى ترفع كل الصور قبل تسجيل الخروج.'**
  String get signOutBlocked;

  /// No description provided for @discardQuestion.
  ///
  /// In ar, this message translates to:
  /// **'هل تريد حذف هذه القطعة؟'**
  String get discardQuestion;

  /// No description provided for @photoSaved.
  ///
  /// In ar, this message translates to:
  /// **'تم الحفظ في الجوال'**
  String get photoSaved;

  /// No description provided for @seeAll.
  ///
  /// In ar, this message translates to:
  /// **'عرض الكل'**
  String get seeAll;

  /// No description provided for @configMissing.
  ///
  /// In ar, this message translates to:
  /// **'التطبيق غير مهيأ. شغله مع ملف الإعدادات.'**
  String get configMissing;

  /// No description provided for @more.
  ///
  /// In ar, this message translates to:
  /// **'المزيد'**
  String get more;

  /// No description provided for @invalidFields.
  ///
  /// In ar, this message translates to:
  /// **'راجع الحقول المحددة.'**
  String get invalidFields;

  /// No description provided for @itemCount.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =0{لا توجد قطع} =1{قطعة واحدة} =2{قطعتان} few{{count} قطع} many{{count} قطعة} other{{count} قطعة}}'**
  String itemCount(int count);

  /// No description provided for @photosWaiting.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =0{تم رفع كل شيء} =1{قطعة واحدة بانتظار الرفع} =2{قطعتان بانتظار الرفع} few{{count} قطع بانتظار الرفع} many{{count} قطعة بانتظار الرفع} other{{count} قطعة بانتظار الرفع}}'**
  String photosWaiting(int count);

  /// No description provided for @quantity.
  ///
  /// In ar, this message translates to:
  /// **'العدد'**
  String get quantity;

  /// No description provided for @done.
  ///
  /// In ar, this message translates to:
  /// **'تم'**
  String get done;

  /// No description provided for @typeQuantity.
  ///
  /// In ar, this message translates to:
  /// **'اكتب عدد {item}'**
  String typeQuantity(String item);

  /// No description provided for @addPhoneTitle.
  ///
  /// In ar, this message translates to:
  /// **'أضف رقم جوالك'**
  String get addPhoneTitle;

  /// No description provided for @addPhoneHint.
  ///
  /// In ar, this message translates to:
  /// **'يتصل المندوب بهذا الرقم. نرسل لك رمزاً لتأكيده.'**
  String get addPhoneHint;

  /// No description provided for @continueGoogle.
  ///
  /// In ar, this message translates to:
  /// **'المتابعة باستخدام Google'**
  String get continueGoogle;

  /// No description provided for @signInAnother.
  ///
  /// In ar, this message translates to:
  /// **'سجل الدخول بطريقة أخرى'**
  String get signInAnother;

  /// No description provided for @mapTitle.
  ///
  /// In ar, this message translates to:
  /// **'حدد موقع الاستلام'**
  String get mapTitle;

  /// No description provided for @mapSearch.
  ///
  /// In ar, this message translates to:
  /// **'ابحث عن حي أو شارع أو معلم'**
  String get mapSearch;

  /// No description provided for @search.
  ///
  /// In ar, this message translates to:
  /// **'بحث'**
  String get search;

  /// No description provided for @mapNothing.
  ///
  /// In ar, this message translates to:
  /// **'لم نجد الموقع. جرب اسماً آخر أو حرك الخريطة.'**
  String get mapNothing;

  /// No description provided for @mapDrag.
  ///
  /// In ar, this message translates to:
  /// **'حرك الخريطة حتى يصبح الدبوس على باب موقعك.'**
  String get mapDrag;

  /// No description provided for @myLocation.
  ///
  /// In ar, this message translates to:
  /// **'استخدم موقعي'**
  String get myLocation;

  /// No description provided for @confirmPlace.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد الموقع'**
  String get confirmPlace;

  /// No description provided for @placeSet.
  ///
  /// In ar, this message translates to:
  /// **'الموقع على الخريطة'**
  String get placeSet;

  /// No description provided for @mapLabel.
  ///
  /// In ar, this message translates to:
  /// **'خريطة لتحديد الموقع'**
  String get mapLabel;

  /// No description provided for @trackTitle.
  ///
  /// In ar, this message translates to:
  /// **'تتبع طلبك'**
  String get trackTitle;

  /// No description provided for @trackHint.
  ///
  /// In ar, this message translates to:
  /// **'أدخل رقم الطلب ورقم الجوال المستخدم في الحجز.'**
  String get trackHint;

  /// No description provided for @trackNumber.
  ///
  /// In ar, this message translates to:
  /// **'رقم الطلب'**
  String get trackNumber;

  /// No description provided for @trackShow.
  ///
  /// In ar, this message translates to:
  /// **'اعرض الطلب'**
  String get trackShow;

  /// No description provided for @trackApprove.
  ///
  /// In ar, this message translates to:
  /// **'قطعك جاهزة للموافقة. سجل الدخول لرؤية الصور.'**
  String get trackApprove;

  /// No description provided for @forBusiness.
  ///
  /// In ar, this message translates to:
  /// **'للشركات'**
  String get forBusiness;

  /// No description provided for @businessShort.
  ///
  /// In ar, this message translates to:
  /// **'طلبات كبيرة باسم منشأتك'**
  String get businessShort;

  /// No description provided for @businessTitle.
  ///
  /// In ar, this message translates to:
  /// **'خدمة غسيل للفنادق والعيادات والمطاعم والمكاتب'**
  String get businessTitle;

  /// No description provided for @businessB1.
  ///
  /// In ar, this message translates to:
  /// **'حتى 2000 قطعة من كل صنف'**
  String get businessB1;

  /// No description provided for @businessB2.
  ///
  /// In ar, this message translates to:
  /// **'أكياس مختومة للكميات الكبيرة'**
  String get businessB2;

  /// No description provided for @businessB3.
  ///
  /// In ar, this message translates to:
  /// **'نعد كل قطعة وتوافق عليها قبل التنظيف'**
  String get businessB3;

  /// No description provided for @businessStart.
  ///
  /// In ar, this message translates to:
  /// **'ابدأ طلب منشأة'**
  String get businessStart;

  /// No description provided for @businessOrder.
  ///
  /// In ar, this message translates to:
  /// **'طلب منشأة'**
  String get businessOrder;

  /// No description provided for @backToPersonal.
  ///
  /// In ar, this message translates to:
  /// **'العودة إلى الطلب الشخصي'**
  String get backToPersonal;

  /// No description provided for @businessDetails.
  ///
  /// In ar, this message translates to:
  /// **'بيانات المنشأة'**
  String get businessDetails;

  /// No description provided for @businessDetailsHint.
  ///
  /// In ar, this message translates to:
  /// **'نحتاجها مرة واحدة، وننسخها على كل طلب.'**
  String get businessDetailsHint;

  /// No description provided for @businessName.
  ///
  /// In ar, this message translates to:
  /// **'اسم المنشأة'**
  String get businessName;

  /// No description provided for @businessCr.
  ///
  /// In ar, this message translates to:
  /// **'رقم السجل التجاري أو الرقم الموحد'**
  String get businessCr;

  /// No description provided for @businessVat.
  ///
  /// In ar, this message translates to:
  /// **'الرقم الضريبي (اختياري)'**
  String get businessVat;

  /// No description provided for @saveBusiness.
  ///
  /// In ar, this message translates to:
  /// **'حفظ بيانات المنشأة'**
  String get saveBusiness;

  /// No description provided for @businessSaved.
  ///
  /// In ar, this message translates to:
  /// **'حفظنا بيانات المنشأة.'**
  String get businessSaved;

  /// No description provided for @eBusinessName.
  ///
  /// In ar, this message translates to:
  /// **'أدخل اسم المنشأة.'**
  String get eBusinessName;

  /// No description provided for @eCr.
  ///
  /// In ar, this message translates to:
  /// **'رقم السجل من 10 أرقام.'**
  String get eCr;

  /// No description provided for @eVat.
  ///
  /// In ar, this message translates to:
  /// **'الرقم الضريبي من 15 رقماً، يبدأ وينتهي بالرقم 3.'**
  String get eVat;

  /// No description provided for @eOutsideArea.
  ///
  /// In ar, this message translates to:
  /// **'لا نستلم من هذا الموقع حالياً. اختر موقعاً داخل منطقة محددة.'**
  String get eOutsideArea;

  /// No description provided for @ePlaces.
  ///
  /// In ar, this message translates to:
  /// **'البحث غير متاح الآن. حرك الخريطة إلى موقعك.'**
  String get ePlaces;

  /// No description provided for @eLocation.
  ///
  /// In ar, this message translates to:
  /// **'لم نتمكن من تحديد موقعك. اسمح بالموقع أو حرك الخريطة.'**
  String get eLocation;

  /// No description provided for @ePhoneTaken.
  ///
  /// In ar, this message translates to:
  /// **'هذا الرقم مرتبط بحساب آخر. اختر «سجل الدخول بطريقة أخرى» واستخدم الرقم.'**
  String get ePhoneTaken;

  /// No description provided for @eOrderNotFound.
  ///
  /// In ar, this message translates to:
  /// **'لا يوجد طلب بهذا الرقم والجوال.'**
  String get eOrderNotFound;

  /// No description provided for @eTries.
  ///
  /// In ar, this message translates to:
  /// **'محاولات كثيرة. حاول بعد ساعة أو سجل الدخول.'**
  String get eTries;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
