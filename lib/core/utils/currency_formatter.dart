import 'package:intl/intl.dart';

class CurrencyFormatter {
  CurrencyFormatter._();

  static final NumberFormat _standardUsd = NumberFormat.currency(
    locale: 'en_US',
    symbol: '\$',
    decimalDigits: 2,
  );

  static String formatPrice(double? value, {String symbol = '\$'}) {
    if (value == null || value.isNaN || value.isInfinite) {
      return 'N/A';
    }
    final abs = value.abs();
    if (abs == 0) {
      return '${symbol}0.00';
    }
    if (abs >= 1) {
      return symbol == '\$'
          ? _standardUsd.format(value)
          : NumberFormat.currency(locale: 'en_US', symbol: symbol, decimalDigits: 2).format(value);
    }
    if (abs >= 0.01) {
      return '$symbol${value.toStringAsFixed(4)}';
    }
    return '$symbol${value.toStringAsFixed(6)}';
  }

  static String formatCompactCurrency(double? value, {String symbol = '\$'}) {
    if (value == null || value.isNaN || value.isInfinite) {
      return 'N/A';
    }
    final abs = value.abs();
    final sign = value < 0 ? '-' : '';
    if (abs >= 1e12) {
      return '$sign$symbol${(abs / 1e12).toStringAsFixed(2)}T';
    }
    if (abs >= 1e9) {
      return '$sign$symbol${(abs / 1e9).toStringAsFixed(2)}B';
    }
    if (abs >= 1e6) {
      return '$sign$symbol${(abs / 1e6).toStringAsFixed(2)}M';
    }
    if (abs >= 1e3) {
      return '$sign$symbol${(abs / 1e3).toStringAsFixed(2)}K';
    }
    return formatPrice(value, symbol: symbol);
  }

  static String formatPercentage(double? value) {
    if (value == null || value.isNaN || value.isInfinite) {
      return 'N/A';
    }
    final prefix = value > 0 ? '+' : '';
    return '$prefix${value.toStringAsFixed(2)}%';
  }
}
