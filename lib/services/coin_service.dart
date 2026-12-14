import 'package:dio/dio.dart';
import '../core/constants/api_constants.dart';
import '../core/constants/app_constants.dart';
import '../core/network/api_client.dart';
import '../models/coin_detail_model.dart';
import '../models/coin_model.dart';

class CoinService {
  final ApiClient _apiClient;

  CoinService(this._apiClient);

  Future<ApiResponse<List<CoinModel>>> getCoins({
    String vsCurrency = 'usd',
    String order = 'market_cap_desc',
    int perPage = AppConstants.defaultPerPage,
    int page = 1,
    String priceChangePercentage = '24h',
    CancelToken? cancelToken,
  }) {
    return _apiClient.get<List<CoinModel>>(
      ApiConstants.coins,
      queryParameters: {
        'vs_currency': vsCurrency,
        'order': order,
        'per_page': perPage,
        'page': page,
        'price_change_percentage': priceChangePercentage,
      },
      cancelToken: cancelToken,
      parser: (json) {
        if (json is! List) return const [];
        return json
            .whereType<Map<String, dynamic>>()
            .map(CoinModel.fromJson)
            .toList();
      },
    );
  }

  Future<ApiResponse<CoinDetailModel>> getCoinDetails(
    String id, {
    CancelToken? cancelToken,
  }) {
    return _apiClient.get<CoinDetailModel>(
      ApiConstants.coinDetails(id),
      cancelToken: cancelToken,
      parser: (json) => CoinDetailModel.fromJson(
        json is Map<String, dynamic> ? json : const <String, dynamic>{},
      ),
    );
  }
}
