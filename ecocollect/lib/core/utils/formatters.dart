import 'package:intl/intl.dart';

import '../l10n/app_strings.dart';

/// Tarih, sayı ve ağırlık biçimlendirme yardımcıları (seçili dile göre).
abstract final class Formatters {
  static String get _numLocale => switch (appLanguage.value) {
        AppLanguage.tk => 'tr_TR',
        AppLanguage.ru => 'ru',
        AppLanguage.en => 'en',
      };

  static const Map<String, List<String>> _months = {
    'tk': [
      'Ýanwar', 'Fewral', 'Mart', 'Aprel', 'Maý', 'Iýun',
      'Iýul', 'Awgust', 'Sentýabr', 'Oktýabr', 'Noýabr', 'Dekabr',
    ],
    'ru': [
      'января', 'февраля', 'марта', 'апреля', 'мая', 'июня',
      'июля', 'августа', 'сентября', 'октября', 'ноября', 'декабря',
    ],
    'en': [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ],
  };

  static String point(int points) =>
      NumberFormat('#,##0', _numLocale).format(points);

  /// 2600 → "2,6 kg" (dile göre ondalık ayırıcı)
  static String weight(int grams) =>
      '${NumberFormat('#,##0.0', _numLocale).format(grams / 1000)} kg';

  static String carbon(double kgCo2) =>
      '${NumberFormat('#,##0.0', _numLocale).format(kgCo2)} kg CO₂';

  static const Map<String, List<String>> _weekdays = {
    'tk': ['Duş', 'Siş', 'Çar', 'Pen', 'Juma', 'Şen', 'Ýek'],
    'ru': ['Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб', 'Вс'],
    'en': ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'],
  };

  static String weekdayShort(DateTime dt) =>
      _weekdays[appLanguage.value.name]![dt.weekday - 1];

  static String date(DateTime dt) {
    final months = _months[appLanguage.value.name]!;
    return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
  }

  static String dateTime(DateTime dt) => '${date(dt)}, ${time(dt)}';
  static String time(DateTime dt) =>
      '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  static String fileStamp(DateTime dt) =>
      DateFormat('yyyyMMdd_HHmmss').format(dt);

  /// 2600 g → 2,6
  static double gramsToKg(int grams) => grams / 1000.0;
}
