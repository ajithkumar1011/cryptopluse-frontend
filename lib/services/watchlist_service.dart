import 'package:shared_preferences/shared_preferences.dart';
import '../core/constants/app_constants.dart';

class WatchlistService {
  final SharedPreferences? _prefs;

  WatchlistService([this._prefs]);

  Future<List<String>> getWatchlistIds() async {
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    final stored = prefs.getStringList(AppConstants.watchlistStorageKey) ?? const [];
    return stored.toSet().toList();
  }

  Future<List<String>> addCoinId(String coinId) async {
    final normalized = coinId.trim().toLowerCase();
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    final current = List<String>.from(
      prefs.getStringList(AppConstants.watchlistStorageKey) ?? const [],
    );

    if (!current.contains(normalized) && normalized.isNotEmpty) {
      current.add(normalized);
      await prefs.setStringList(AppConstants.watchlistStorageKey, current);
    }
    return current;
  }

  Future<List<String>> removeCoinId(String coinId) async {
    final normalized = coinId.trim().toLowerCase();
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    final current = List<String>.from(
      prefs.getStringList(AppConstants.watchlistStorageKey) ?? const [],
    );

    current.remove(normalized);
    await prefs.setStringList(AppConstants.watchlistStorageKey, current);
    return current;
  }
}
