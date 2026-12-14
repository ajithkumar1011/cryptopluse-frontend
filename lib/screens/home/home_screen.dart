import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';
import '../../app/routes.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/number_formatter.dart';
import '../../models/trending_model.dart';
import '../../providers/coin_provider.dart';
import '../../providers/market_provider.dart';
import '../../providers/theme_provider.dart';
import '../../widgets/coin_card.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/error_widget.dart';
import '../../widgets/loading_widget.dart';
import '../../widgets/market_summary_card.dart';

class HomeScreen extends StatefulWidget {
  final VoidCallback onNavigateToMarkets;
  final VoidCallback onNavigateToStatistics;

  const HomeScreen({
    super.key,
    required this.onNavigateToMarkets,
    required this.onNavigateToStatistics,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Future<void> _onRefresh() async {
    final marketProvider = context.read<MarketProvider>();
    final coinProvider = context.read<CoinProvider>();
    await Future.wait([
      marketProvider.fetchMarketOverview(refresh: true),
      coinProvider.fetchCoins(refresh: true),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final themeProvider = context.watch<ThemeProvider>();
    final marketProvider = context.watch<MarketProvider>();
    final coinProvider = context.watch<CoinProvider>();

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: SvgPicture.asset(
                'assets/images/cryptopulse_logo.svg',
                width: 34,
                height: 34,
                placeholderBuilder: (_) => Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(Icons.bolt_rounded, color: theme.colorScheme.primary),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppConstants.appName,
                  style: AppTextStyles.titleLarge.copyWith(
                    color: theme.textTheme.titleLarge?.color,
                  ),
                ),
                Text(
                  'Market Intelligence',
                  style: AppTextStyles.caption.copyWith(
                    color: theme.textTheme.bodyMedium?.color,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Search cryptocurrencies',
            icon: const Icon(Icons.search_rounded),
            onPressed: () => Navigator.of(context).pushNamed(AppRoutes.search),
          ),
          IconButton(
            tooltip: themeProvider.isDarkMode ? 'Switch to Light Mode' : 'Switch to Dark Mode',
            icon: Icon(
              themeProvider.isDarkMode ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
            ),
            onPressed: themeProvider.toggleTheme,
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: AppSpacing.screenPadding,
          children: [
            if (coinProvider.isMockData || marketProvider.globalIsMock)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.warningSoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.info_outline_rounded, size: 18, color: AppColors.warning),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Fallback data is currently shown because the external market API is unavailable.',
                          style: AppTextStyles.caption.copyWith(color: AppColors.warning),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            // Global Market Overview
            if (marketProvider.isGlobalLoading && marketProvider.globalMarket == null)
              const LoadingWidget(itemCount: 1)
            else if (marketProvider.globalError != null && marketProvider.globalMarket == null)
              AppErrorWidget(
                message: marketProvider.globalError!,
                onRetry: () => marketProvider.fetchGlobalMarket(refresh: true),
                compact: true,
              )
            else if (marketProvider.globalMarket != null)
              MarketSummaryCard(
                globalMarket: marketProvider.globalMarket!,
                sourceLabel: marketProvider.globalSourceLabel,
                isMock: marketProvider.globalIsMock,
                onTap: widget.onNavigateToStatistics,
              ),

            const SizedBox(height: AppSpacing.lg),

            // Trending Section
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Trending Now', style: theme.textTheme.titleLarge),
                if (marketProvider.trendingSourceLabel != null)
                  DataSourceBadge(
                    label: marketProvider.trendingSourceLabel!,
                    isMock: marketProvider.trendingIsMock,
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            _buildTrendingSection(context, marketProvider),

            const SizedBox(height: AppSpacing.lg),

            // Popular Cryptocurrencies
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Popular Cryptocurrencies', style: theme.textTheme.titleLarge),
                TextButton(
                  onPressed: widget.onNavigateToMarkets,
                  child: const Text('See All'),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            _buildPopularCoinsSection(context, coinProvider),
            const SizedBox(height: AppSpacing.lg),
          ],
        ),
      ),
    );
  }

  Widget _buildTrendingSection(BuildContext context, MarketProvider marketProvider) {
    if (marketProvider.isTrendingLoading && marketProvider.trendingCoins.isEmpty) {
      return const SizedBox(
        height: 122,
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (marketProvider.trendingError != null && marketProvider.trendingCoins.isEmpty) {
      return AppErrorWidget(
        message: marketProvider.trendingError!,
        onRetry: () => marketProvider.fetchTrendingCoins(refresh: true),
        compact: true,
      );
    }

    if (marketProvider.trendingCoins.isEmpty) {
      return const EmptyStateWidget(
        icon: Icons.trending_up_rounded,
        title: 'No trending coins',
        message: 'Trending coins are currently unavailable.',
      );
    }

    final trending = marketProvider.trendingCoins.take(10).toList();
    return SizedBox(
      height: 124,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: trending.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final coin = trending[index];
          return _TrendingCoinCard(
            coin: coin,
            onTap: () => Navigator.of(context).pushNamed(
              AppRoutes.coinDetails,
              arguments: CoinDetailsArgs(
                coinId: coin.id,
                name: coin.name,
                symbol: coin.symbol,
                imageUrl: coin.bestImage,
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildPopularCoinsSection(BuildContext context, CoinProvider coinProvider) {
    if (coinProvider.isLoading && coinProvider.allCoins.isEmpty) {
      return const LoadingWidget(itemCount: 5);
    }

    if (coinProvider.error != null && coinProvider.allCoins.isEmpty) {
      return AppErrorWidget(
        message: coinProvider.error!,
        onRetry: () => coinProvider.fetchCoins(refresh: true),
      );
    }

    if (coinProvider.allCoins.isEmpty) {
      return EmptyStateWidget(
        icon: Icons.currency_bitcoin_rounded,
        title: 'No cryptocurrencies found',
        message: 'Pull down or tap refresh to fetch the latest market prices.',
        actionLabel: 'Refresh',
        onAction: () => coinProvider.fetchCoins(refresh: true),
      );
    }

    final popular = coinProvider.allCoins.take(10).toList();
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: popular.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final coin = popular[index];
        return CoinCard(
          coin: coin,
          onTap: () => Navigator.of(context).pushNamed(
            AppRoutes.coinDetails,
            arguments: CoinDetailsArgs(
              coinId: coin.id,
              name: coin.name,
              symbol: coin.symbol,
              imageUrl: coin.image,
              initialCoin: coin,
            ),
          ),
        );
      },
    );
  }
}

class _TrendingCoinCard extends StatelessWidget {
  final TrendingCoinModel coin;
  final VoidCallback onTap;

  const _TrendingCoinCard({
    required this.coin,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final secondaryColor = theme.textTheme.bodyMedium?.color;

    return SizedBox(
      width: 162,
      child: Card(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    CoinLogoAvatar(
                      imageUrl: coin.bestImage,
                      symbol: coin.symbol,
                      size: AppDimensions.coinLogoSm,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            coin.symbol,
                            style: theme.textTheme.titleMedium,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            NumberFormatter.formatRank(coin.marketCapRank),
                            style: AppTextStyles.caption.copyWith(color: secondaryColor),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                Text(
                  coin.name,
                  style: AppTextStyles.bodyMedium.copyWith(color: secondaryColor),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        coin.priceUsd != null
                            ? CurrencyFormatter.formatPrice(coin.priceUsd)
                            : 'Trending',
                        style: AppTextStyles.labelMedium.copyWith(
                          color: theme.textTheme.titleMedium?.color,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (coin.priceChangePercentage24h != null)
                      PriceChangeBadge(
                        percentage: coin.priceChangePercentage24h,
                        compact: true,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
