import 'package:cryptopulse/app/app.dart';
import 'package:cryptopulse/core/network/api_client.dart';
import 'package:cryptopulse/core/network/api_exceptions.dart';
import 'package:cryptopulse/models/chart_model.dart';
import 'package:cryptopulse/models/coin_detail_model.dart';
import 'package:cryptopulse/models/coin_model.dart';
import 'package:cryptopulse/models/global_market_model.dart';
import 'package:cryptopulse/models/market_model.dart';
import 'package:cryptopulse/models/trending_model.dart';
import 'package:cryptopulse/providers/theme_provider.dart';
import 'package:cryptopulse/services/chart_service.dart';
import 'package:cryptopulse/services/coin_service.dart';
import 'package:cryptopulse/services/market_service.dart';
import 'package:cryptopulse/services/search_service.dart';
import 'package:cryptopulse/services/watchlist_service.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockCoinService extends CoinService {
  final bool failCoins;
  static const List<CoinModel> _defaultCoins = [
    CoinModel(
      id: 'bitcoin',
      symbol: 'BTC',
      name: 'Bitcoin',
      currentPrice: 94250,
      marketCap: 1865000000000,
      marketCapRank: 1,
      totalVolume: 42500000000,
      priceChange24h: 1120,
      priceChangePercentage24h: 1.25,
    ),
    CoinModel(
      id: 'ethereum',
      symbol: 'ETH',
      name: 'Ethereum',
      currentPrice: 3380,
      marketCap: 407000000000,
      marketCapRank: 2,
      totalVolume: 19200000000,
      priceChange24h: -42,
      priceChangePercentage24h: -1.15,
    ),
  ];

  _MockCoinService({this.failCoins = false}) : super(ApiClient());

  @override
  Future<ApiResponse<List<CoinModel>>> getCoins({
    String vsCurrency = 'usd',
    String order = 'market_cap_desc',
    int perPage = 25,
    int page = 1,
    String priceChangePercentage = '24h',
    CancelToken? cancelToken,
  }) async {
    if (failCoins) {
      throw const NetworkException('Backend server unreachable');
    }
    return const ApiResponse<List<CoinModel>>(
      data: _defaultCoins,
      dataSource: 'coingecko',
    );
  }

  @override
  Future<ApiResponse<CoinDetailModel>> getCoinDetails(
    String id, {
    CancelToken? cancelToken,
  }) async {
    return ApiResponse<CoinDetailModel>(
      data: CoinDetailModel(
        id: id,
        symbol: id == 'ethereum' ? 'ETH' : 'BTC',
        name: id == 'ethereum' ? 'Ethereum' : 'Bitcoin',
        description: 'Decentralized digital currency network.',
        marketCapRank: id == 'ethereum' ? 2 : 1,
        marketData: const CoinMarketData(
          currentPrice: {'usd': 94250},
          marketCap: {'usd': 1865000000000},
          totalVolume: {'usd': 42500000000},
          circulatingSupply: 19790000,
          ath: {'usd': 108000},
          atl: {'usd': 67.81},
          priceChange24h: 1120,
          priceChangePercentage24h: 1.25,
        ),
      ),
      dataSource: 'coingecko',
    );
  }
}

class _MockMarketService extends MarketService {
  final bool failGlobal;

  _MockMarketService({this.failGlobal = false}) : super(ApiClient());

  @override
  Future<ApiResponse<GlobalMarketModel>> getGlobalMarket({CancelToken? cancelToken}) async {
    if (failGlobal) {
      throw const ServerUnavailableException();
    }
    return const ApiResponse<GlobalMarketModel>(
      data: GlobalMarketModel(
        activeCryptocurrencies: 15200,
        markets: 1180,
        totalMarketCapUsd: 3240000000000,
        totalVolumeUsd: 128000000000,
        bitcoinDominance: 57.5,
        ethereumDominance: 12.6,
        marketCapChangePercentage24hUsd: 1.42,
      ),
      dataSource: 'coingecko',
    );
  }

  @override
  Future<ApiResponse<List<TrendingCoinModel>>> getTrendingCoins({
    CancelToken? cancelToken,
  }) async {
    return const ApiResponse<List<TrendingCoinModel>>(
      data: [
        TrendingCoinModel(
          id: 'solana',
          name: 'Solana',
          symbol: 'SOL',
          marketCapRank: 5,
          priceUsd: 198.4,
          priceChangePercentage24h: 2.64,
        ),
      ],
      dataSource: 'coingecko',
    );
  }

  @override
  Future<ApiResponse<BinanceTickerModel>> getBinancePrice(
    String symbol, {
    CancelToken? cancelToken,
  }) async {
    return ApiResponse<BinanceTickerModel>(
      data: BinanceTickerModel(symbol: symbol, price: 94265.0),
      dataSource: 'binance',
    );
  }
}

class _MockChartService extends ChartService {
  _MockChartService() : super(ApiClient());

  @override
  Future<ApiResponse<ChartModel>> getCoinChart(
    String coinId, {
    String vsCurrency = 'usd',
    int days = 7,
    CancelToken? cancelToken,
  }) async {
    return ApiResponse<ChartModel>(
      data: ChartModel(
        coinId: coinId,
        vsCurrency: vsCurrency,
        days: days,
        prices: const [
          ChartPoint(timestamp: 1700000000000, value: 92000),
          ChartPoint(timestamp: 1700086400000, value: 94250),
        ],
      ),
      dataSource: 'coingecko',
    );
  }
}

class _MockSearchService extends SearchService {
  _MockSearchService(SharedPreferences prefs) : super(ApiClient(), prefs);

  @override
  Future<ApiResponse<SearchResultModel>> searchCoins(
    String query, {
    CancelToken? cancelToken,
  }) async {
    return ApiResponse<SearchResultModel>(
      data: SearchResultModel(
        query: query,
        totalResults: 1,
        coins: const [
          SearchCoinModel(
            id: 'bitcoin',
            name: 'Bitcoin',
            symbol: 'BTC',
            marketCapRank: 1,
          ),
        ],
      ),
      dataSource: 'coingecko',
    );
  }
}

Future<CryptoPulseApp> _buildTestApp({
  bool failCoins = false,
  bool failGlobal = false,
  List<String> initialWatchlist = const [],
}) async {
  SharedPreferences.setMockInitialValues({
    if (initialWatchlist.isNotEmpty) 'cryptopulse_watchlist_ids': initialWatchlist,
  });
  final prefs = await SharedPreferences.getInstance();
  final themeProvider = ThemeProvider(prefs);
  await themeProvider.loadTheme();

  return CryptoPulseApp(
    coinService: _MockCoinService(failCoins: failCoins),
    marketService: _MockMarketService(failGlobal: failGlobal),
    chartService: _MockChartService(),
    searchService: _MockSearchService(prefs),
    watchlistService: WatchlistService(prefs),
    themeProvider: themeProvider,
  );
}

void main() {
  testWidgets('renders Home screen, Markets tab, Empty Watchlist, and Statistics tab',
      (WidgetTester tester) async {
    final app = await _buildTestApp();
    await tester.pumpWidget(app);
    await tester.pumpAndSettle();

    // Home screen renders app name, global summary, trending, and popular coins
    expect(find.text('CryptoPulse'), findsOneWidget);
    expect(find.text('Global Market Cap'), findsOneWidget);
    expect(find.text('Trending Now'), findsOneWidget);
    expect(find.text('Bitcoin'), findsOneWidget);

    // Switch to Markets tab and verify coins & filtering
    await tester.tap(find.text('Markets'));
    await tester.pumpAndSettle();
    expect(find.text('Ethereum'), findsWidgets);

    await tester.tap(find.text('Gainers'));
    await tester.pumpAndSettle();
    expect(find.text('Bitcoin'), findsWidgets);
    expect(find.text('Ethereum'), findsNothing);

    await tester.tap(find.text('Reset'));
    await tester.pumpAndSettle();
    expect(find.text('Ethereum'), findsWidgets);

    // Switch to Watchlist tab and verify empty state + navigation button
    await tester.tap(find.text('Watchlist'));
    await tester.pumpAndSettle();
    expect(find.text('Your watchlist is empty'), findsOneWidget);
    expect(find.text('Browse Markets'), findsOneWidget);

    await tester.tap(find.text('Browse Markets'));
    await tester.pumpAndSettle();
    expect(find.text('Gainers'), findsOneWidget);

    // Switch to Statistics tab and verify dominance metrics
    await tester.tap(find.text('Statistics'));
    await tester.pumpAndSettle();
    expect(find.text('Market Statistics'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Market Dominance Breakdown'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Market Dominance Breakdown'), findsOneWidget);
  });

  testWidgets('supports coin details, chart period selection, watchlist toggle, and search',
      (WidgetTester tester) async {
    final app = await _buildTestApp();
    await tester.pumpWidget(app);
    await tester.pumpAndSettle();

    // Open Bitcoin details
    await tester.tap(find.text('Bitcoin').first);
    await tester.pumpAndSettle();

    expect(find.text('Price Chart'), findsOneWidget);
    expect(find.text('30D'), findsOneWidget);
    await tester.tap(find.text('30D'));
    await tester.pumpAndSettle();

    // Toggle watchlist star button
    await tester.tap(find.byIcon(Icons.star_outline_rounded));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.star_rounded), findsOneWidget);

    // Navigate back and check Watchlist tab has Bitcoin
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Watchlist'));
    await tester.pumpAndSettle();
    expect(find.text('Bitcoin'), findsWidgets);

    // Open Search screen from Home and search
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.search_rounded));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'bitcoin');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(find.text('Bitcoin'), findsWidgets);
  });

  testWidgets('renders error state with Retry button when API fails',
      (WidgetTester tester) async {
    final app = await _buildTestApp(failCoins: true, failGlobal: true);
    await tester.pumpWidget(app);
    await tester.pumpAndSettle();

    expect(find.text('Unable to load data'), findsWidgets);
    expect(find.text('Retry'), findsWidgets);
  });

  testWidgets('restores persisted watchlist coins and allows removal',
      (WidgetTester tester) async {
    final app = await _buildTestApp(initialWatchlist: const ['ethereum']);
    await tester.pumpWidget(app);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Watchlist'));
    await tester.pumpAndSettle();
    expect(find.text('Ethereum'), findsWidgets);

    await tester.tap(find.byIcon(Icons.delete_outline_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Your watchlist is empty'), findsOneWidget);
  });
}
