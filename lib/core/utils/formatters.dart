import 'package:intl/intl.dart';

final NumberFormat _inr =
    NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);

String formatInr(num amount) => _inr.format(amount);

String formatDateRange(DateTime start, DateTime end) {
  final startFmt = DateFormat.MMMd().format(start);
  final endFmt = DateFormat.MMMd().format(end);
  return '$startFmt – $endFmt';
}

String formatShortDate(DateTime d) => DateFormat.MMMd().format(d);

String formatDayLabel(int dayIndex, DateTime date) =>
    'Day ${dayIndex + 1} · ${DateFormat.EEEE().format(date)}';

String formatTime(DateTime d) => DateFormat.jm().format(d);
