import 'package:flutter/material.dart';
import '../models/coin_model.dart';
import '../screens/coin_details/coin_details_screen.dart';
import '../screens/search/search_screen.dart';

class CoinDetailsArgs {
  final String coinId;
  final String? name;
  final String? symbol;
  final String? imageUrl;
  final CoinModel? initialCoin;

  const CoinDetailsArgs({
    required this.coinId,
    this.name,
    this.symbol,
    this.imageUrl,
    this.initialCoin,
  });
}

class AppRoutes {
  AppRoutes._();

  static const String home = '/';
  static const String coinDetails = '/coin-details';
  static const String search = '/search';

  static Route<dynamic>? onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case coinDetails:
        final args = settings.arguments;
        if (args is CoinDetailsArgs) {
          return MaterialPageRoute<void>(
            settings: settings,
            builder: (_) => CoinDetailsScreen(args: args),
          );
        }
        return MaterialPageRoute<void>(
          builder: (_) => const Scaffold(
            body: Center(child: Text('Missing coin details arguments.')),
          ),
        );
      case search:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const SearchScreen(),
        );
      default:
        return null;
    }
  }
}
