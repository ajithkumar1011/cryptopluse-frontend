import 'package:intl/intl.dart';

class DateFormatter {
  DateFormatter._();

  static final DateFormat _timeOnly = DateFormat('HH:mm');
  static final DateFormat _shortDate = DateFormat('MMM d');
  static final DateFormat _dateTime = DateFormat('MMM d, HH:mm');
  static final DateFormat _fullDate = DateFormat('MMM d, yyyy');
  static final DateFormat _fullDateTime = DateFormat('MMM d, yyyy • HH:mm');

  static String formatChartAxis(int timestampMs, int days) {
    final date = DateTime.fromMillisecondsSinceEpoch(timestampMs);
    if (days <= 1) {
      return _timeOnly.format(date);
    }
    if (days <= 30) {
      return _shortDate.format(date);
    }
    return _fullDate.format(date);
  }

  static String formatTooltipDate(int timestampMs, int days) {
    final date = DateTime.fromMillisecondsSinceEpoch(timestampMs);
    if (days <= 30) {
      return _dateTime.format(date);
    }
    return _fullDateTime.format(date);
  }

  static String formatUpdatedTime(DateTime? date) {
    if (date == null) return 'N/A';
    return _fullDateTime.format(date.toLocal());
  }
}
