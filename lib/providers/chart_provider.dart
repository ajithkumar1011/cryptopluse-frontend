import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../core/network/api_exceptions.dart';
import '../models/chart_model.dart';
import '../services/chart_service.dart';

class ChartProvider extends ChangeNotifier {
  final ChartService _chartService;

  ChartProvider(this._chartService);

  final Map<String, ChartModel> _cache = {};
  String? _activeCoinId;
  int _selectedDays = 7;
  bool _isLoading = false;
  String? _error;
  String? _sourceLabel;
  bool _isMock = false;
  String? _warning;

  CancelToken? _cancelToken;

  int get selectedDays => _selectedDays;
  bool get isLoading => _isLoading;
  String? get error => _error;
  String? get sourceLabel => _sourceLabel;
  bool get isMock => _isMock;
  String? get warning => _warning;

  ChartModel? get currentChart {
    if (_activeCoinId == null) return null;
    return _cache['${_activeCoinId}_$_selectedDays'];
  }

  Future<void> loadChart(
    String coinId, {
    int? days,
    bool forceRefresh = false,
  }) async {
    final targetDays = days ?? _selectedDays;
    final key = '${coinId}_$targetDays';

    _activeCoinId = coinId;
    _selectedDays = targetDays;

    if (!forceRefresh && _cache.containsKey(key)) {
      _error = null;
      notifyListeners();
      return;
    }

    _cancelToken?.cancel();
    _cancelToken = CancelToken();

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final response = await _chartService.getCoinChart(
        coinId,
        days: targetDays,
        cancelToken: _cancelToken,
      );

      _cache[key] = response.data;
      _sourceLabel = response.sourceLabel;
      _isMock = response.isMock;
      _warning = response.warning;
    } on RequestCancelledException {
      return;
    } on ApiException catch (e) {
      _error = e.message;
    } catch (_) {
      _error = 'Failed to load price chart.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> selectPeriod(int days) async {
    if (_activeCoinId == null) {
      _selectedDays = days;
      notifyListeners();
      return;
    }
    await loadChart(_activeCoinId!, days: days);
  }

  @override
  void dispose() {
    _cancelToken?.cancel();
    super.dispose();
  }
}
