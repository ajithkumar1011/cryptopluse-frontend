import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../core/constants/app_constants.dart';
import '../core/network/api_exceptions.dart';
import '../models/coin_detail_model.dart';
import '../models/coin_model.dart';
import '../models/market_model.dart';
import '../services/coin_service.dart';
import '../services/market_service.dart';

class CoinProvider extends ChangeNotifier {
  final CoinService _coinService;
  final MarketService? _marketService;

  CoinProvider(this._coinService, [this._marketService]);

  final List<CoinModel> _coins = [];
  bool _isLoading = false;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  int _currentPage = 1;
  String? _error;
  String? _sourceLabel;
  bool _isMockData = false;
  String? _dataWarning;

  // Markets sorting, filtering, and local search state
  MarketSortOption _sortOption = MarketSortOption.marketCapDesc;
  MarketFilterOption _filterOption = MarketFilterOption.all;
  String _marketsSearchQuery = '';

  // Coin detail state
  CoinDetailModel? _selectedCoinDetail;
  bool _isDetailLoading = false;
  String? _detailError;
  String? _detailSourceLabel;
  bool _detailIsMock = false;
  BinanceTickerModel? _binanceTicker;

  CancelToken? _coinsCancelToken;
  CancelToken? _detailCancelToken;

  List<CoinModel> get allCoins => List.unmodifiable(_coins);
  bool get isLoading => _isLoading;
  bool get isLoadingMore => _isLoadingMore;
  bool get hasMore => _hasMore;
  String? get error => _error;
  String? get sourceLabel => _sourceLabel;
  bool get isMockData => _isMockData;
  String? get dataWarning => _dataWarning;

  MarketSortOption get sortOption => _sortOption;
  MarketFilterOption get filterOption => _filterOption;
  String get marketsSearchQuery => _marketsSearchQuery;
  bool get hasActiveFilters =>
      _sortOption != MarketSortOption.marketCapDesc ||
      _filterOption != MarketFilterOption.all ||
      _marketsSearchQuery.trim().isNotEmpty;

  CoinDetailModel? get selectedCoinDetail => _selectedCoinDetail;
  bool get isDetailLoading => _isDetailLoading;
  String? get detailError => _detailError;
  String? get detailSourceLabel => _detailSourceLabel;
  bool get detailIsMock => _detailIsMock;
  BinanceTickerModel? get binanceTicker => _binanceTicker;

  /// Returns coins after applying local search query, filter, and sort.
  List<CoinModel> get filteredAndSortedCoins {
    Iterable<CoinModel> result = _coins;

    final query = _marketsSearchQuery.trim().toLowerCase();
    if (query.isNotEmpty) {
      result = result.where(
        (coin) =>
            coin.name.toLowerCase().contains(query) ||
            coin.symbol.toLowerCase().contains(query) ||
            coin.id.toLowerCase().contains(query),
      );
    }

    switch (_filterOption) {
      case MarketFilterOption.all:
        break;
      case MarketFilterOption.gainers:
        result = result.where((c) => (c.priceChangePercentage24h ?? 0) > 0);
        break;
      case MarketFilterOption.losers:
        result = result.where((c) => (c.priceChangePercentage24h ?? 0) < 0);
        break;
      case MarketFilterOption.topTen:
        result = result.where((c) => (c.marketCapRank ?? 9999) <= 10);
        break;
    }

    final sorted = result.toList();
    sorted.sort((a, b) {
      switch (_sortOption) {
        case MarketSortOption.marketCapDesc:
          return (b.marketCap ?? -1).compareTo(a.marketCap ?? -1);
        case MarketSortOption.priceDesc:
          return (b.currentPrice ?? -1).compareTo(a.currentPrice ?? -1);
        case MarketSortOption.change24hDesc:
          return (b.priceChangePercentage24h ?? -999999)
              .compareTo(a.priceChangePercentage24h ?? -999999);
        case MarketSortOption.volumeDesc:
          return (b.totalVolume ?? -1).compareTo(a.totalVolume ?? -1);
        case MarketSortOption.rankAsc:
          return (a.marketCapRank ?? 999999).compareTo(b.marketCapRank ?? 999999);
      }
    });

    return sorted;
  }

  Future<void> fetchCoins({bool refresh = false}) async {
    if (_isLoading && !refresh) return;
    if (!refresh && _coins.isNotEmpty) return;

    _coinsCancelToken?.cancel();
    _coinsCancelToken = CancelToken();

    _isLoading = true;
    _error = null;
    if (refresh) {
      _currentPage = 1;
      _hasMore = true;
    }
    notifyListeners();

    try {
      final response = await _coinService.getCoins(
        page: 1,
        perPage: AppConstants.defaultPerPage,
        priceChangePercentage: '1h,24h,7d',
        cancelToken: _coinsCancelToken,
      );

      _coins
        ..clear()
        ..addAll(response.data);
      _currentPage = 1;
      _hasMore = response.data.length >= AppConstants.defaultPerPage;
      _sourceLabel = response.sourceLabel;
      _isMockData = response.isMock;
      _dataWarning = response.warning;
    } on RequestCancelledException {
      return;
    } on ApiException catch (e) {
      _error = e.message;
    } catch (_) {
      _error = 'Failed to load market coins.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadMoreCoins() async {
    if (_isLoadingMore || _isLoading || !_hasMore) return;

    _isLoadingMore = true;
    notifyListeners();

    try {
      final nextPage = _currentPage + 1;
      final response = await _coinService.getCoins(
        page: nextPage,
        perPage: AppConstants.defaultPerPage,
        priceChangePercentage: '1h,24h,7d',
      );

      final existingIds = _coins.map((c) => c.id).toSet();
      final newItems = response.data.where((c) => !existingIds.contains(c.id)).toList();

      _coins.addAll(newItems);
      _currentPage = nextPage;
      _hasMore = response.data.length >= AppConstants.defaultPerPage;
      _sourceLabel = response.sourceLabel;
    } on ApiException catch (e) {
      _dataWarning = e.message;
    } finally {
      _isLoadingMore = false;
      notifyListeners();
    }
  }

  Future<void> fetchCoinDetails(String coinId, {bool forceRefresh = false}) async {
    if (!forceRefresh &&
        _selectedCoinDetail?.id == coinId &&
        _detailError == null &&
        !_isDetailLoading) {
      return;
    }

    _detailCancelToken?.cancel();
    _detailCancelToken = CancelToken();

    _isDetailLoading = true;
    _detailError = null;
    if (_selectedCoinDetail?.id != coinId) {
      _selectedCoinDetail = null;
      _binanceTicker = null;
    }
    notifyListeners();

    try {
      final response = await _coinService.getCoinDetails(
        coinId,
        cancelToken: _detailCancelToken,
      );
      _selectedCoinDetail = response.data;
      _detailSourceLabel = response.sourceLabel;
      _detailIsMock = response.isMock;

      // Optionally enrich with Binance spot price if symbol pair exists
      if (_marketService != null && response.data.symbol.isNotEmpty) {
        _fetchOptionalBinanceTicker('${response.data.symbol}USDT');
      }
    } on RequestCancelledException {
      return;
    } on ApiException catch (e) {
      _detailError = e.message;
    } catch (_) {
      _detailError = 'Unable to load cryptocurrency details.';
    } finally {
      _isDetailLoading = false;
      notifyListeners();
    }
  }

  Future<void> _fetchOptionalBinanceTicker(String pairSymbol) async {
    try {
      final res = await _marketService!.getBinancePrice(
        pairSymbol,
        cancelToken: _detailCancelToken,
      );
      _binanceTicker = res.data;
      notifyListeners();
    } catch (_) {
      // Many coins are not listed as <SYMBOL>USDT on Binance; ignore silently.
    }
  }

  void setSortOption(MarketSortOption option) {
    if (_sortOption == option) return;
    _sortOption = option;
    notifyListeners();
  }

  void setFilterOption(MarketFilterOption option) {
    if (_filterOption == option) return;
    _filterOption = option;
    notifyListeners();
  }

  void setMarketsSearchQuery(String query) {
    if (_marketsSearchQuery == query) return;
    _marketsSearchQuery = query;
    notifyListeners();
  }

  void resetFilters() {
    _sortOption = MarketSortOption.marketCapDesc;
    _filterOption = MarketFilterOption.all;
    _marketsSearchQuery = '';
    notifyListeners();
  }

  CoinModel? findCoinById(String id) {
    for (final coin in _coins) {
      if (coin.id == id) return coin;
    }
    return null;
  }

  @override
  void dispose() {
    _coinsCancelToken?.cancel();
    _detailCancelToken?.cancel();
    super.dispose();
  }
}
