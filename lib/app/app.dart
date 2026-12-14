import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/constants/app_constants.dart';
import '../core/network/api_client.dart';
import '../core/theme/app_theme.dart';
import '../providers/chart_provider.dart';
import '../providers/coin_provider.dart';
import '../providers/market_provider.dart';
import '../providers/search_provider.dart';
import '../providers/theme_provider.dart';
import '../providers/watchlist_provider.dart';
import '../screens/home/home_screen.dart';
import '../screens/markets/markets_screen.dart';
import '../screens/statistics/statistics_screen.dart';
import '../screens/watchlist/watchlist_screen.dart';
import '../services/chart_service.dart';
import '../services/coin_service.dart';
import '../services/market_service.dart';
import '../services/search_service.dart';
import '../services/watchlist_service.dart';
import '../widgets/bottom_navigation.dart';
import 'routes.dart';

class CryptoPulseApp extends StatelessWidget {
  final ApiClient? apiClient;
  final CoinService? coinService;
  final MarketService? marketService;
  final ChartService? chartService;
  final SearchService? searchService;
  final WatchlistService? watchlistService;
  final ThemeProvider? themeProvider;

  const CryptoPulseApp({
    super.key,
    this.apiClient,
    this.coinService,
    this.marketService,
    this.chartService,
    this.searchService,
    this.watchlistService,
    this.themeProvider,
  });

  @override
  Widget build(BuildContext context) {
    final client = apiClient ?? ApiClient();
    final coinsApi = coinService ?? CoinService(client);
    final marketsApi = marketService ?? MarketService(client);
    final chartsApi = chartService ?? ChartService(client);
    final searchApi = searchService ?? SearchService(client);
    final watchlistApi = watchlistService ?? WatchlistService();

    return MultiProvider(
      providers: [
        ChangeNotifierProvider<ThemeProvider>(
          create: (_) => themeProvider ?? (ThemeProvider()..loadTheme()),
        ),
        ChangeNotifierProvider<CoinProvider>(
          create: (_) => CoinProvider(coinsApi, marketsApi),
        ),
        ChangeNotifierProvider<MarketProvider>(
          create: (_) => MarketProvider(marketsApi),
        ),
        ChangeNotifierProvider<ChartProvider>(
          create: (_) => ChartProvider(chartsApi),
        ),
        ChangeNotifierProvider<WatchlistProvider>(
          create: (_) => WatchlistProvider(watchlistApi, coinsApi),
        ),
        ChangeNotifierProvider<SearchProvider>(
          create: (_) => SearchProvider(searchApi),
        ),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, themeState, _) {
          return MaterialApp(
            title: AppConstants.appName,
            debugShowCheckedModeBanner: false,
            themeMode: themeState.themeMode,
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            onGenerateRoute: AppRoutes.onGenerateRoute,
            home: const MainNavigationShell(),
          );
        },
      ),
    );
  }
}

class MainNavigationShell extends StatefulWidget {
  const MainNavigationShell({super.key});

  @override
  State<MainNavigationShell> createState() => _MainNavigationShellState();
}

class _MainNavigationShellState extends State<MainNavigationShell> {
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _bootstrapInitialData();
    });
  }

  Future<void> _bootstrapInitialData() async {
    final coinProvider = context.read<CoinProvider>();
    final marketProvider = context.read<MarketProvider>();
    final watchlistProvider = context.read<WatchlistProvider>();

    await Future.wait([
      coinProvider.fetchCoins(),
      marketProvider.fetchMarketOverview(),
    ]);

    if (!mounted) return;
    await watchlistProvider.loadWatchlist(knownCoins: coinProvider.allCoins);
  }

  void _switchTab(int index) {
    if (_selectedIndex == index) return;
    setState(() => _selectedIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          HomeScreen(
            onNavigateToMarkets: () => _switchTab(1),
            onNavigateToStatistics: () => _switchTab(3),
          ),
          const MarketsScreen(),
          WatchlistScreen(
            onNavigateToMarkets: () => _switchTab(1),
          ),
          const StatisticsScreen(),
        ],
      ),
      bottomNavigationBar: BottomNavigation(
        currentIndex: _selectedIndex,
        onTap: _switchTab,
      ),
    );
  }
}
