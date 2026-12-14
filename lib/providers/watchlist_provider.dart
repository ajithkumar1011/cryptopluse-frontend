import 'package:flutter/foundation.dart';
import '../models/coin_model.dart';
import '../services/coin_service.dart';
import '../services/watchlist_service.dart';

class WatchlistProvider extends ChangeNotifier {
  final WatchlistService _watchlistService;
  final CoinService? _coinService;

  WatchlistProvider(this._watchlistService, [this._coinService]);

  List<String> _coinIds = [];
  final Map<String, CoinModel> _resolvedCoins = {};
  bool _isLoading = false;
  bool _isLoaded = false;
  String? _error;

  List<String> get coinIds => List.unmodifiable(_coinIds);
  bool get isLoading => _isLoading;
  bool get isEmpty => _coinIds.isEmpty;
  String? get error => _error;

  bool isWatchlisted(String coinId) => _coinIds.contains(coinId.toLowerCase());

  Future<void> loadWatchlist({List<CoinModel> knownCoins = const []}) async {
    if (_isLoaded && _coinIds.isEmpty) {
      return;
    }

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _coinIds = await _watchlistService.getWatchlistIds();
      _isLoaded = true;
      await syncWithMarketCoins(knownCoins);
    } catch (_) {
      _error = 'Unable to load saved watchlist.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> syncWithMarketCoins(List<CoinModel> marketCoins) async {
    for (final coin in marketCoins) {
      if (_coinIds.contains(coin.id)) {
        _resolvedCoins[coin.id] = coin;
      }
    }

    // Fetch details individually for saved IDs not present in the top market page
    if (_coinService != null) {
      final missingIds = _coinIds.where((id) => !_resolvedCoins.containsKey(id)).toList();
      for (final id in missingIds) {
        try {
          final res = await _coinService.getCoinDetails(id);
          final detail = res.data;
          _resolvedCoins[id] = CoinModel(
            id: detail.id,
            symbol: detail.symbol,
            name: detail.name,
            image: detail.bestImage,
            currentPrice: detail.marketData.usdPrice,
            marketCap: detail.marketData.usdMarketCap,
            marketCapRank: detail.marketCapRank,
            totalVolume: detail.marketData.usdVolume,
            priceChange24h: detail.marketData.priceChange24h,
            priceChangePercentage24h: detail.marketData.priceChangePercentage24h,
            lastUpdated: detail.lastUpdated,
          );
        } catch (_) {
          // Keep entry even if temporary network error occurs
        }
      }
    }
    notifyListeners();
  }

  List<CoinModel> getWatchlistCoins(List<CoinModel> marketCoins) {
    final marketById = {for (final c in marketCoins) c.id: c};
    return _coinIds.map((id) {
      return marketById[id] ??
          _resolvedCoins[id] ??
          CoinModel(id: id, symbol: id.toUpperCase(), name: id);
    }).toList();
  }

  /// Toggles coin in watchlist and returns true if added, false if removed.
  Future<bool> toggleWatchlist(String coinId, {CoinModel? coinSnapshot}) async {
    final normalized = coinId.trim().toLowerCase();
    if (isWatchlisted(normalized)) {
      _coinIds = await _watchlistService.removeCoinId(normalized);
      _resolvedCoins.remove(normalized);
      notifyListeners();
      return false;
    } else {
      _coinIds = await _watchlistService.addCoinId(normalized);
      if (coinSnapshot != null) {
        _resolvedCoins[normalized] = coinSnapshot;
      }
      notifyListeners();
      return true;
    }
  }

  Future<void> removeCoin(String coinId) async {
    final normalized = coinId.trim().toLowerCase();
    _coinIds = await _watchlistService.removeCoinId(normalized);
    _resolvedCoins.remove(normalized);
    notifyListeners();
  }
}
