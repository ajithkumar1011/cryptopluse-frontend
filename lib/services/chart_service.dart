import 'package:dio/dio.dart';
import '../core/constants/api_constants.dart';
import '../core/network/api_client.dart';
import '../models/chart_model.dart';

class ChartService {
  final ApiClient _apiClient;

  ChartService(this._apiClient);

  Future<ApiResponse<ChartModel>> getCoinChart(
    String coinId, {
    String vsCurrency = 'usd',
    int days = 7,
    CancelToken? cancelToken,
  }) {
    return _apiClient.get<ChartModel>(
      ApiConstants.coinChart(coinId),
      queryParameters: {
        'vs_currency': vsCurrency,
        'days': days,
      },
      cancelToken: cancelToken,
      parser: (json) => ChartModel.fromJson(
        json is Map<String, dynamic> ? json : const <String, dynamic>{},
      ),
    );
  }
}
