import 'package:flutter/material.dart';

class AppConstants {
  AppConstants._();

  static const String appName = 'CryptoPulse';
  static const String appSubtitle = 'Cryptocurrency Market & Research';

  // Local storage keys
  static const String watchlistStorageKey = 'cryptopulse_watchlist_ids';
  static const String recentSearchesStorageKey = 'cryptopulse_recent_searches';
  static const String themeModeStorageKey = 'cryptopulse_theme_mode';

  // Pagination & search tuning
  static const int defaultPerPage = 25;
  static const int maxRecentSearches = 8;
  static const Duration searchDebounce = Duration(milliseconds: 420);

  // Supported chart periods mapped to backend `days` parameter (1, 7, 30, 90, 365)
  static const List<ChartPeriodOption> chartPeriods = [
    ChartPeriodOption(label: '1D', days: 1),
    ChartPeriodOption(label: '7D', days: 7),
    ChartPeriodOption(label: '30D', days: 30),
    ChartPeriodOption(label: '90D', days: 90),
    ChartPeriodOption(label: '1Y', days: 365),
  ];
}

class ChartPeriodOption {
  final String label;
  final int days;

  const ChartPeriodOption({required this.label, required this.days});
}

class AppSpacing {
  AppSpacing._();

  static const double xxs = 4.0;
  static const double xs = 8.0;
  static const double sm = 12.0;
  static const double md = 16.0;
  static const double lg = 20.0;
  static const double xl = 24.0;
  static const double xxl = 32.0;

  static const EdgeInsets screenPadding = EdgeInsets.symmetric(horizontal: 16, vertical: 12);
  static const EdgeInsets cardPadding = EdgeInsets.all(16);
}

class AppDimensions {
  AppDimensions._();

  static const double cardRadius = 16.0;
  static const double chipRadius = 12.0;
  static const double buttonRadius = 12.0;
  static const double inputRadius = 14.0;
  static const double coinLogoSm = 28.0;
  static const double coinLogoMd = 38.0;
  static const double coinLogoLg = 48.0;
  static const double minTouchTarget = 48.0;
  static const double borderWidth = 1.0;
}
