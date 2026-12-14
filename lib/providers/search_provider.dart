import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../core/constants/app_constants.dart';
import '../core/network/api_exceptions.dart';
import '../models/market_model.dart';
import '../services/search_service.dart';

class SearchProvider extends ChangeNotifier {
  final SearchService _searchService;

  SearchProvider(this._searchService);

  String _query = '';
  List<SearchCoinModel> _results = const [];
  List<String> _recentSearches = const [];
  bool _isLoading = false;
  String? _error;
  String? _sourceLabel;
  bool _isMock = false;

  Timer? _debounce;
  CancelToken? _cancelToken;

  String get query => _query;
  List<SearchCoinModel> get results => _results;
  List<String> get recentSearches => _recentSearches;
  bool get isLoading => _isLoading;
  String? get error => _error;
  String? get sourceLabel => _sourceLabel;
  bool get isMock => _isMock;

  Future<void> loadRecentSearches() async {
    _recentSearches = await _searchService.getRecentSearches();
    notifyListeners();
  }

  void onQueryChanged(String value) {
    _query = value;
    _debounce?.cancel();

    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      _cancelToken?.cancel();
      _results = const [];
      _error = null;
      _isLoading = false;
      notifyListeners();
      return;
    }

    _isLoading = true;
    _error = null;
    notifyListeners();

    _debounce = Timer(AppConstants.searchDebounce, () {
      executeSearch(trimmed);
    });
  }

  Future<void> executeSearch(String query, {bool saveToHistory = false}) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return;

    _cancelToken?.cancel();
    _cancelToken = CancelToken();

    _query = query;
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final response = await _searchService.searchCoins(
        trimmed,
        cancelToken: _cancelToken,
      );
      _results = response.data.coins;
      _sourceLabel = response.sourceLabel;
      _isMock = response.isMock;

      if (saveToHistory) {
        _recentSearches = await _searchService.saveRecentSearch(trimmed);
      }
    } on RequestCancelledException {
      return;
    } on ApiException catch (e) {
      _error = e.message;
      _results = const [];
    } catch (_) {
      _error = 'Search failed. Please try again.';
      _results = const [];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> recordSearchSelection(String term) async {
    if (term.trim().isEmpty) return;
    _recentSearches = await _searchService.saveRecentSearch(term);
    notifyListeners();
  }

  void clearQuery() {
    _debounce?.cancel();
    _cancelToken?.cancel();
    _query = '';
    _results = const [];
    _error = null;
    _isLoading = false;
    notifyListeners();
  }

  Future<void> clearHistory() async {
    await _searchService.clearRecentSearches();
    _recentSearches = const [];
    notifyListeners();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _cancelToken?.cancel();
    super.dispose();
  }
}
