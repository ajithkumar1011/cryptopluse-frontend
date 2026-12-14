import 'package:cryptopulse/core/network/api_client.dart';
import 'package:cryptopulse/core/network/api_exceptions.dart';
import 'package:cryptopulse/models/chart_model.dart';
import 'package:cryptopulse/models/coin_detail_model.dart';
import 'package:cryptopulse/models/coin_model.dart';
import 'package:cryptopulse/models/global_market_model.dart';
import 'package:cryptopulse/models/market_model.dart';
import 'package:cryptopulse/models/trending_model.dart';
import 'package:cryptopulse/providers/chart_provider.dart';
import 'package:cryptopulse/providers/coin_provider.dart';
import 'package:cryptopulse/providers/watchlist_provider.dart';
import 'package:cryptopulse/services/chart_service.dart';
import 'package:cryptopulse/services/coin_service.dart';
import 'package:cryptopulse/services/watchlist_service.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeCoinService extends CoinService {
  final List<CoinModel> coinsToReturn;
  final Exception? errorToThrow;

  _FakeCoinService({
    this.coinsToReturn = const [],
    this.errorToThrow,
  }) : super(ApiClient());

  @override
  Future<ApiResponse<List<CoinModel>>> getCoins({
    String vsCurrency = 'usd',
    String order = 'market_cap_desc',
    int perPage = 25,
    int page = 1,
    String priceChangePercentage = '24h',
    CancelToken? cancelToken,
  }) async {
    if (errorToThrow != null) throw errorToThrow!;
    return ApiResponse<List<CoinModel>>(
      data: coinsToReturn,
      dataSource: 'coingecko',
    );
  }
}

class _FakeChartService extends ChartService {
  final List<int> requestedDays = [];

  _FakeChartService() : super(ApiClient());

  @override
  Future<ApiResponse<ChartModel>> getCoinChart(
    String coinId, {
    String vsCurrency = 'usd',
    int days = 7,
    CancelToken? cancelToken,
  }) async {
    requestedDays.add(days);
    return ApiResponse<ChartModel>(
      data: ChartModel(
        coinId: coinId,
        vsCurrency: vsCurrency,
        days: days,
        prices: const [
          ChartPoint(timestamp: 1700000000000, value: 94000),
          ChartPoint(timestamp: 1700003600000, value: 95200),
        ],
      ),
      dataSource: 'coingecko',
    );
  }
}

void main() {
  group('API Model JSON Parsing', () {
    test('parses CoinModel from backend /api/coins JSON', () {
      final coin = CoinModel.fromJson({
        'id': 'bitcoin',
        'symbol': 'btc',
        'name': 'Bitcoin',
        'image': 'https://example.com/btc.png',
        'current_price': 94500.25,
        'market_cap': 1870000000000,
        'market_cap_rank': 1,
        'total_volume': 41000000000,
        'price_change_percentage_24h': 2.45,
      });

      expect(coin.id, 'bitcoin');
      expect(coin.symbol, 'BTC');
      expect(coin.name, 'Bitcoin');
      expect(coin.currentPrice, 94500.25);
      expect(coin.marketCapRank, 1);
      expect(coin.isPositive24h, true);
    });

    test('parses CoinDetailModel from backend /api/coins/:id JSON', () {
      final detail = CoinDetailModel.fromJson({
        'id': 'ethereum',
        'symbol': 'eth',
        'name': 'Ethereum',
        'description': '<p>Smart contract platform.</p>',
        'marketCapRank': 2,
        'image': {'large': 'https://example.com/eth.png'},
        'marketData': {
          'currentPrice': {'usd': 3400.5},
          'marketCap': {'usd': 408000000000},
          'fullyDilutedValuation': {'usd': 408000000000},
          'totalVolume': {'usd': 19000000000},
          'circulatingSupply': 120000000,
          'ath': {'usd': 4878.26},
          'atl': {'usd': 0.43},
          'priceChangePercentage24h': -1.2,
        },
      });

      expect(detail.id, 'ethereum');
      expect(detail.symbol, 'ETH');
      expect(detail.description, 'Smart contract platform.');
      expect(detail.marketData.usdPrice, 3400.5);
      expect(detail.marketData.usdAth, 4878.26);
      expect(detail.marketData.priceChangePercentage24h, -1.2);
    });

    test('parses GlobalMarketModel, ChartModel, TrendingCoinModel, and SearchResultModel', () {
      final global = GlobalMarketModel.fromJson({
        'activeCryptocurrencies': 15200,
        'markets': 1180,
        'totalMarketCapUsd': 3240000000000,
        'totalVolumeUsd': 128000000000,
        'bitcoinDominance': 57.5,
        'ethereumDominance': 12.6,
        'marketCapChangePercentage24hUsd': 1.42,
      });
      expect(global.activeCryptocurrencies, 15200);
      expect(global.bitcoinDominance, 57.5);
      expect(global.ethereumDominance, 12.6);

      final chart = ChartModel.fromJson({
        'coinId': 'bitcoin',
        'vsCurrency': 'usd',
        'days': 30,
        'prices': [
          {'timestamp': 1700000000000, 'price': 90000},
          {'timestamp': 1700086400000, 'price': 99000},
        ],
      });
      expect(chart.days, 30);
      expect(chart.prices.length, 2);
      expect(chart.priceChangePercentage, closeTo(10.0, 0.001));

      final trending = TrendingCoinModel.fromJson({
        'id': 'solana',
        'name': 'Solana',
        'symbol': 'sol',
        'marketCapRank': 5,
        'data': {
          'price': 198.4,
          'price_change_percentage_24h': {'usd': 3.5},
        },
      });
      expect(trending.symbol, 'SOL');
      expect(trending.priceUsd, 198.4);
      expect(trending.priceChangePercentage24h, 3.5);

      final search = SearchResultModel.fromJson({
        'query': 'btc',
        'totalResults': 1,
        'coins': [
          {'id': 'bitcoin', 'name': 'Bitcoin', 'symbol': 'btc', 'marketCapRank': 1},
        ],
      });
      expect(search.coins.single.id, 'bitcoin');
      expect(search.coins.single.symbol, 'BTC');
    });
  });

  group('Providers: Sorting, Filtering, Watchlist Persistence, Chart Periods', () {
    test('CoinProvider sorts and filters coins accurately', () async {
      final coins = [
        const CoinModel(
          id: 'bitcoin',
          symbol: 'BTC',
          name: 'Bitcoin',
          currentPrice: 95000,
          marketCap: 1880000000000,
          marketCapRank: 1,
          totalVolume: 40000000000,
          priceChangePercentage24h: 2.5,
        ),
        const CoinModel(
          id: 'ethereum',
          symbol: 'ETH',
          name: 'Ethereum',
          currentPrice: 3400,
          marketCap: 407000000000,
          marketCapRank: 2,
          totalVolume: 50000000000,
          priceChangePercentage24h: -1.5,
        ),
        const CoinModel(
          id: 'pepe',
          symbol: 'PEPE',
          name: 'Pepe',
          currentPrice: 0.00002,
          marketCap: 8000000000,
          marketCapRank: 25,
          totalVolume: 3000000000,
          priceChangePercentage24h: 8.2,
        ),
      ];

      final provider = CoinProvider(_FakeCoinService(coinsToReturn: coins));
      await provider.fetchCoins();

      provider.setFilterOption(MarketFilterOption.gainers);
      expect(provider.filteredAndSortedCoins.map((c) => c.id), ['bitcoin', 'pepe']);

      provider.setFilterOption(MarketFilterOption.losers);
      expect(provider.filteredAndSortedCoins.map((c) => c.id), ['ethereum']);

      provider.setFilterOption(MarketFilterOption.topTen);
      expect(provider.filteredAndSortedCoins.map((c) => c.id), ['bitcoin', 'ethereum']);

      provider.resetFilters();
      provider.setSortOption(MarketSortOption.change24hDesc);
      expect(provider.filteredAndSortedCoins.first.id, 'pepe');

      provider.setSortOption(MarketSortOption.volumeDesc);
      expect(provider.filteredAndSortedCoins.first.id, 'ethereum');

      provider.setMarketsSearchQuery('btc');
      expect(provider.filteredAndSortedCoins.map((c) => c.id), ['bitcoin']);
    });

    test('CoinProvider exposes friendly message when backend returns RateLimitException', () async {
      final provider = CoinProvider(
        _FakeCoinService(errorToThrow: const RateLimitException()),
      );
      await provider.fetchCoins();

      expect(provider.allCoins, isEmpty);
      expect(provider.error, contains('rate limit'));
    });

    test('WatchlistProvider adds, removes, prevents duplicates, and persists via SharedPreferences',
        () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final service = WatchlistService(prefs);

      final provider1 = WatchlistProvider(service);
      await provider1.loadWatchlist();
      expect(provider1.isEmpty, true);

      final added = await provider1.toggleWatchlist('bitcoin');
      expect(added, true);
      await service.addCoinId('bitcoin'); // duplicate guard
      expect(provider1.coinIds, ['bitcoin']);

      // Simulate app restart with a fresh provider reading SharedPreferences
      final provider2 = WatchlistProvider(WatchlistService(prefs));
      await provider2.loadWatchlist();
      expect(provider2.isWatchlisted('bitcoin'), true);

      final removed = await provider2.toggleWatchlist('bitcoin');
      expect(removed, false);
      expect(provider2.isEmpty, true);
    });

    test('ChartProvider fetches data for selected period and caches period switches', () async {
      final chartService = _FakeChartService();
      final provider = ChartProvider(chartService);

      await provider.loadChart('bitcoin', days: 7);
      expect(provider.selectedDays, 7);
      expect(provider.currentChart?.days, 7);

      await provider.selectPeriod(30);
      expect(provider.selectedDays, 30);
      expect(provider.currentChart?.days, 30);

      await provider.selectPeriod(7); // served from in-memory provider cache
      expect(chartService.requestedDays, [7, 30]);
    });
  });
}
