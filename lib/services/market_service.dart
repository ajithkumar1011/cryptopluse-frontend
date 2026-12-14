import 'package:dio/dio.dart';
import '../core/constants/api_constants.dart';
import '../core/network/api_client.dart';
import '../models/global_market_model.dart';
import '../models/market_model.dart';
import '../models/trending_model.dart';

class MarketService {
  final ApiClient _apiClient;

  MarketService(this._apiClient);

  Future<ApiResponse<GlobalMarketModel>> getGlobalMarket({
    CancelToken? cancelToken,
  }) {
    return _apiClient.get<GlobalMarketModel>(
      ApiConstants.globalMarket,
      cancelToken: cancelToken,
      parser: (json) => GlobalMarketModel.fromJson(
        json is Map<String, dynamic> ? json : const <String, dynamic>{},
      ),
    );
  }

  Future<ApiResponse<List<TrendingCoinModel>>> getTrendingCoins({
    CancelToken? cancelToken,
  }) {
    return _apiClient.get<List<TrendingCoinModel>>(
      ApiConstants.trendingCoins,
      cancelToken: cancelToken,
      parser: (json) {
        if (json is! Map<String, dynamic>) return const [];
        final rawCoins = json['coins'] as List<dynamic>? ?? const [];
        return rawCoins
            .whereType<Map<String, dynamic>>()
            .map(TrendingCoinModel.fromJson)
            .toList();
      },
    );
  }

  Future<ApiResponse<BinanceTickerModel>> getBinancePrice(
    String symbol, {
    CancelToken? cancelToken,
  }) {
    return _apiClient.get<BinanceTickerModel>(
      ApiConstants.binancePrice,
      queryParameters: {'symbol': symbol.toUpperCase()},
      cancelToken: cancelToken,
      parser: (json) => BinanceTickerModel.fromJson(
        json is Map<String, dynamic> ? json : const <String, dynamic>{},
      ),
    );
  }
}
