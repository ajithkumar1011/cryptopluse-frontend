import 'package:intl/intl.dart';

class NumberFormatter {
  NumberFormatter._();

  static final NumberFormat _integerFormat = NumberFormat.decimalPattern('en_US');

  static String formatCompact(num? value) {
    if (value == null || value.isNaN || value.isInfinite) {
      return 'N/A';
    }
    final abs = value.abs();
    final sign = value < 0 ? '-' : '';
    if (abs >= 1e12) {
      return '$sign${(abs / 1e12).toStringAsFixed(2)}T';
    }
    if (abs >= 1e9) {
      return '$sign${(abs / 1e9).toStringAsFixed(2)}B';
    }
    if (abs >= 1e6) {
      return '$sign${(abs / 1e6).toStringAsFixed(2)}M';
    }
    if (abs >= 1e3) {
      return '$sign${(abs / 1e3).toStringAsFixed(2)}K';
    }
    return _integerFormat.format(value);
  }

  static String formatInteger(num? value) {
    if (value == null || value.isNaN || value.isInfinite) {
      return 'N/A';
    }
    return _integerFormat.format(value.round());
  }

  static String formatRank(int? rank) {
    if (rank == null || rank <= 0) return '#--';
    return '#$rank';
  }
}
