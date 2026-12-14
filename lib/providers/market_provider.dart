import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../core/network/api_exceptions.dart';
import '../models/global_market_model.dart';
import '../models/trending_model.dart';
import '../services/market_service.dart';

class MarketProvider extends ChangeNotifier {
  final MarketService _marketService;

  MarketProvider(this._marketService);

  GlobalMarketModel? _globalMarket;
  List<TrendingCoinModel> _trendingCoins = const [];

  bool _isGlobalLoading = false;
  bool _isTrendingLoading = false;
  String? _globalError;
  String? _trendingError;
  String? _globalSourceLabel;
  bool _globalIsMock = false;
  String? _trendingSourceLabel;
  bool _trendingIsMock = false;

  CancelToken? _cancelToken;

  GlobalMarketModel? get globalMarket => _globalMarket;
  List<TrendingCoinModel> get trendingCoins => _trendingCoins;
  bool get isGlobalLoading => _isGlobalLoading;
  bool get isTrendingLoading => _isTrendingLoading;
  String? get globalError => _globalError;
  String? get trendingError => _trendingError;
  String? get globalSourceLabel => _globalSourceLabel;
  bool get globalIsMock => _globalIsMock;
  String? get trendingSourceLabel => _trendingSourceLabel;
  bool get trendingIsMock => _trendingIsMock;

  Future<void> fetchMarketOverview({bool refresh = false}) async {
    if (!refresh && _globalMarket != null && _trendingCoins.isNotEmpty) {
      return;
    }

    _cancelToken?.cancel();
    _cancelToken = CancelToken();

    await Future.wait([
      fetchGlobalMarket(refresh: refresh),
      fetchTrendingCoins(refresh: refresh),
    ]);
  }

  Future<void> fetchGlobalMarket({bool refresh = false}) async {
    if (_isGlobalLoading && !refresh) return;
    if (!refresh && _globalMarket != null) return;

    _isGlobalLoading = true;
    _globalError = null;
    notifyListeners();

    try {
      final res = await _marketService.getGlobalMarket(cancelToken: _cancelToken);
      _globalMarket = res.data;
      _globalSourceLabel = res.sourceLabel;
      _globalIsMock = res.isMock;
    } on RequestCancelledException {
      return;
    } on ApiException catch (e) {
      _globalError = e.message;
    } catch (_) {
      _globalError = 'Failed to load global market statistics.';
    } finally {
      _isGlobalLoading = false;
      notifyListeners();
    }
  }

  Future<void> fetchTrendingCoins({bool refresh = false}) async {
    if (_isTrendingLoading && !refresh) return;
    if (!refresh && _trendingCoins.isNotEmpty) return;

    _isTrendingLoading = true;
    _trendingError = null;
    notifyListeners();

    try {
      final res = await _marketService.getTrendingCoins(cancelToken: _cancelToken);
      _trendingCoins = res.data;
      _trendingSourceLabel = res.sourceLabel;
      _trendingIsMock = res.isMock;
    } on RequestCancelledException {
      return;
    } on ApiException catch (e) {
      _trendingError = e.message;
    } catch (_) {
      _trendingError = 'Failed to load trending coins.';
    } finally {
      _isTrendingLoading = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _cancelToken?.cancel();
    super.dispose();
  }
}
