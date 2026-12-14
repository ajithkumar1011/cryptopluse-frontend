import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/constants/api_constants.dart';
import '../core/constants/app_constants.dart';
import '../core/network/api_client.dart';
import '../models/market_model.dart';

class SearchService {
  final ApiClient _apiClient;
  final SharedPreferences? _prefs;

  SearchService(this._apiClient, [this._prefs]);

  Future<ApiResponse<SearchResultModel>> searchCoins(
    String query, {
    CancelToken? cancelToken,
  }) {
    return _apiClient.get<SearchResultModel>(
      ApiConstants.search,
      queryParameters: {'q': query.trim()},
      cancelToken: cancelToken,
      parser: (json) => SearchResultModel.fromJson(
        json is Map<String, dynamic> ? json : const <String, dynamic>{},
      ),
    );
  }

  Future<List<String>> getRecentSearches() async {
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    return prefs.getStringList(AppConstants.recentSearchesStorageKey) ?? const [];
  }

  Future<List<String>> saveRecentSearch(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return getRecentSearches();

    final prefs = _prefs ?? await SharedPreferences.getInstance();
    final existing = List<String>.from(
      prefs.getStringList(AppConstants.recentSearchesStorageKey) ?? const [],
    );

    existing.removeWhere((item) => item.toLowerCase() == trimmed.toLowerCase());
    existing.insert(0, trimmed);

    if (existing.length > AppConstants.maxRecentSearches) {
      existing.removeRange(AppConstants.maxRecentSearches, existing.length);
    }

    await prefs.setStringList(AppConstants.recentSearchesStorageKey, existing);
    return existing;
  }

  Future<void> clearRecentSearches() async {
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    await prefs.remove(AppConstants.recentSearchesStorageKey);
  }
}
