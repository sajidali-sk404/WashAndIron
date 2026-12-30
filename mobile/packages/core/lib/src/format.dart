/// Turns Arabic-Indic (٠-٩) and Persian (۰-۹) digits into 0-9.
String normaliseDigits(String value) => String.fromCharCodes(
  value.runes.map((r) {
    if (r >= 0x660 && r <= 0x669) return r - 0x660 + 0x30;
    if (r >= 0x6F0 && r <= 0x6F9) return r - 0x6F0 + 0x30;
    return r;
  }),
);

/// Digits only, in 0-9 form.
String digitsOnly(String value) =>
    normaliseDigits(value).replaceAll(RegExp('[^0-9]'), '');

/// Accepts 05XXXXXXXX, 5XXXXXXXX, 9665XXXXXXXX, 009665XXXXXXXX and +9665XXXXXXXX.
/// Returns +9665XXXXXXXX, or null when it is not a Saudi mobile number.
String? parseSaudiMobile(String input) {
  final match = RegExp(r'^(?:00966|966|0)?(5\d{8})$')
      .firstMatch(digitsOnly(input));
  return match == null ? null : '+966${match[1]}';
}

/// The one place that decides how numbers, money and times look.
/// Digits are Western (0-9) in both languages until the client decides.
abstract final class Fmt {
  static const _daysAr = [
    'الاثنين',
    'الثلاثاء',
    'الأربعاء',
    'الخميس',
    'الجمعة',
    'السبت',
    'الأحد',
  ];
  static const _daysEn = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];
  static const _monthsAr = [
    'يناير',
    'فبراير',
    'مارس',
    'أبريل',
    'مايو',
    'يونيو',
    'يوليو',
    'أغسطس',
    'سبتمبر',
    'أكتوبر',
    'نوفمبر',
    'ديسمبر',
  ];
  static const _monthsEn = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  /// Whole halalas to "9 SAR" or "9.50 SAR". No floating point.
  static String money(int halalas, {required bool arabic}) {
    final sign = halalas < 0 ? '-' : '';
    final value = halalas.abs();
    final cents = value % 100;
    final amount = cents == 0
        ? '${value ~/ 100}'
        : '${value ~/ 100}.${cents.toString().padLeft(2, '0')}';
    return '$sign$amount ${arabic ? 'ريال' : 'SAR'}';
  }

  /// VAT already contained in a price that includes 15%.
  static int vatInside(int halalas) => (halalas * 15 / 115).round();

  /// A calendar date such as a pickup date. It has no time zone.
  static String date(DateTime day, {required bool arabic}) => arabic
      ? '${_daysAr[day.weekday - 1]} ${day.day} ${_monthsAr[day.month - 1]}'
      : '${_daysEn[day.weekday - 1]}, ${day.day} ${_monthsEn[day.month - 1]}';

  /// "17:00:00" to "5 PM" or "5 م".
  static String clock(String hhmmss, {required bool arabic}) {
    final parts = hhmmss.split(':').map(int.parse).toList();
    final hour = parts[0] % 12 == 0 ? 12 : parts[0] % 12;
    final minutes = parts[1] == 0
        ? ''
        : ':${parts[1].toString().padLeft(2, '0')}';
    final half = parts[0] < 12 ? (arabic ? 'ص' : 'AM') : (arabic ? 'م' : 'PM');
    return '$hour$minutes $half';
  }

  /// A period, or one time when both ends are the same.
  static String slot(String from, String to, {required bool arabic}) =>
      from == to
      ? clock(from, arabic: arabic)
      : '${clock(from, arabic: arabic)} - ${clock(to, arabic: arabic)}';

  /// A moment, shown in Riyadh time (UTC+3 all year).
  static String moment(DateTime at, {required bool arabic}) {
    final riyadh = at.toUtc().add(const Duration(hours: 3));
    final time = clock('${riyadh.hour}:${riyadh.minute}', arabic: arabic);
    final month = (arabic ? _monthsAr : _monthsEn)[riyadh.month - 1];
    return '${riyadh.day} $month${arabic ? '،' : ','} $time';
  }
}
