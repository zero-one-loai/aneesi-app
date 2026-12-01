import 'package:hijri/hijri_calendar.dart';
import 'package:intl/intl.dart';

class DateFormatterHelper {
  DateFormatterHelper._();

  static const List<String> _hijriMonthsAr = [
    'محرم',
    'صفر',
    'ربيع الأول',
    'ربيع الآخر',
    'جمادى الأولى',
    'جمادى الآخرة',
    'رجب',
    'شعبان',
    'رمضان',
    'شوال',
    'ذو القعدة',
    'ذو الحجة',
  ];

  static const List<String> _hijriMonthsEn = [
    'Muharram',
    'Safar',
    'Rabi al-Awwal',
    'Rabi al-Thani',
    'Jumada al-Ula',
    'Jumada al-Akhirah',
    'Rajab',
    'Sha\'ban',
    'Ramadan',
    'Shawwal',
    'Dhu al-Qi\'dah',
    'Dhu al-Hijjah',
  ];

  static String formatHijri(DateTime date, {required bool isArabic}) {
    final h = HijriCalendar.fromDate(date);
    final monthIndex = (h.hMonth - 1).clamp(0, 11);
    if (isArabic) {
      return '${h.hDay} ${_hijriMonthsAr[monthIndex]} ${h.hYear} هـ';
    }
    return '${h.hDay} ${_hijriMonthsEn[monthIndex]} ${h.hYear} AH';
  }

  static String formatGregorian(DateTime date, String localeCode) {
    try {
      return DateFormat.yMMMd(localeCode).format(date);
    } catch (_) {
      return DateFormat.yMMMd('en').format(date);
    }
  }

  /// Converts standard digits to Arabic-Indic digits for ornamental ayah end markers.
  static String toArabicIndicDigits(int number) {
    const western = ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9'];
    const eastern = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
    var str = number.toString();
    for (var i = 0; i < 10; i++) {
      str = str.replaceAll(western[i], eastern[i]);
    }
    return str;
  }
}
