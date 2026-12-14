class ApiConstants {
  ApiConstants._();

  /// Configurable backend base URL.
  /// Defaults to http://10.0.2.2:5000 for the standard Android emulator.
  /// Override via: `--dart-define=API_BASE_URL=http://<YOUR_LAN_IP>:5000`
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:5000',
  );

  static const bool hasCustomBaseUrl = bool.hasEnvironment('API_BASE_URL');
  static const String loopbackUrl = 'http://127.0.0.1:5000';
  static const String customBaseUrlStorageKey = 'cryptopulse_custom_api_url';

  static const Duration connectTimeout = Duration(seconds: 12);
  static const Duration receiveTimeout = Duration(seconds: 15);

  static const String health = '/api/health';
  static const String coins = '/api/coins';
  static String coinDetails(String id) => '/api/coins/$id';
  static String coinChart(String id) => '/api/coins/$id/chart';
  static const String globalMarket = '/api/markets/global';
  static const String trendingCoins = '/api/markets/trending';
  static const String search = '/api/search';
  static const String binancePrice = '/api/binance/price';
  static const String binanceKlines = '/api/binance/klines';
}
