import 'package:intl/intl.dart';

abstract final class Fmt {
  static String number(double value, int decimals, {bool grouping = true}) {
    final zeros = List.filled(decimals, '0').join();
    final pattern = decimals == 0
        ? (grouping ? '#,##0' : '0')
        : (grouping ? '#,##0.$zeros' : '0.$zeros');
    return NumberFormat(pattern, 'id_ID').format(value);
  }

  static String value(double? value, int decimals, {String? unit}) {
    if (value == null) return 'Tanpa data';
    final formatted = number(value, decimals);
    return unit == null ? formatted : '$formatted $unit';
  }

  static String confidence(double value) => number(value, 2);

  static String time(DateTime value) =>
      DateFormat('HH.mm', 'id_ID').format(value);

  static String timeWithSeconds(DateTime value) =>
      DateFormat('HH.mm.ss', 'id_ID').format(value);

  static String dayName(DateTime value) =>
      DateFormat('EEE', 'id_ID').format(value);

  static String shortDate(DateTime value) =>
      DateFormat('d MMM', 'id_ID').format(value);

  static String longDate(DateTime value) =>
      DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(value);

  static String dateTime(DateTime value) =>
      DateFormat('d MMM, HH.mm', 'id_ID').format(value);

  static String monthYear(DateTime value) =>
      DateFormat('MMMM yyyy', 'id_ID').format(value);

  static String relative(DateTime? value, {DateTime? now}) {
    if (value == null) return 'belum ada';
    final reference = now ?? DateTime.now();
    var difference = reference.difference(value);
    if (difference.isNegative) difference = Duration.zero;
    if (difference.inSeconds < 10) return 'baru saja';
    if (difference.inMinutes < 1) return '${difference.inSeconds} dtk lalu';
    if (difference.inHours < 1) return '${difference.inMinutes} mnt lalu';
    if (difference.inDays < 1) return '${difference.inHours} jam lalu';
    return '${difference.inDays} hari lalu';
  }

  static String durationMinutes(int minutes) {
    if (minutes <= 0) return '0m';
    final hours = minutes ~/ 60;
    final rest = minutes % 60;
    if (hours == 0) return '${rest}m';
    if (rest == 0) return '${hours}j';
    return '${hours}j ${rest}m';
  }

  static String fileStamp(DateTime value) =>
      DateFormat('yyyyMMdd-HHmm', 'id_ID').format(value);
}
