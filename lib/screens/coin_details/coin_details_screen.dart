import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../app/routes.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/number_formatter.dart';
import '../../models/coin_detail_model.dart';
import '../../models/coin_model.dart';
import '../../providers/chart_provider.dart';
import '../../providers/coin_provider.dart';
import '../../providers/watchlist_provider.dart';
import '../../widgets/chart_period_selector.dart';
import '../../widgets/coin_card.dart';
import '../../widgets/error_widget.dart';
import '../../widgets/market_stat_card.dart';
import '../../widgets/market_summary_card.dart';
import '../../widgets/price_chart.dart';

class CoinDetailsScreen extends StatefulWidget {
  final CoinDetailsArgs args;

  const CoinDetailsScreen({super.key, required this.args});

  @override
  State<CoinDetailsScreen> createState() => _CoinDetailsScreenState();
}

class _CoinDetailsScreenState extends State<CoinDetailsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<CoinProvider>().fetchCoinDetails(widget.args.coinId);
      context.read<ChartProvider>().loadChart(widget.args.coinId);
    });
  }

  Future<void> _refresh() async {
    final coinProvider = context.read<CoinProvider>();
    final chartProvider = context.read<ChartProvider>();
    await Future.wait([
      coinProvider.fetchCoinDetails(widget.args.coinId, forceRefresh: true),
      chartProvider.loadChart(widget.args.coinId, forceRefresh: true),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final coinProvider = context.watch<CoinProvider>();
    final chartProvider = context.watch<ChartProvider>();
    final watchlistProvider = context.watch<WatchlistProvider>();

    final detail = coinProvider.selectedCoinDetail?.id == widget.args.coinId
        ? coinProvider.selectedCoinDetail
        : null;
    final fallbackCoin = widget.args.initialCoin ?? coinProvider.findCoinById(widget.args.coinId);

    final displayName = detail?.name ?? widget.args.name ?? fallbackCoin?.name ?? widget.args.coinId;
    final displaySymbol = detail?.symbol ?? widget.args.symbol ?? fallbackCoin?.symbol ?? '';
    final displayImage = detail?.bestImage ?? widget.args.imageUrl ?? fallbackCoin?.image;
    final rank = detail?.marketCapRank ?? fallbackCoin?.marketCapRank;
    final isWatchlisted = watchlistProvider.isWatchlisted(widget.args.coinId);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            CoinLogoAvatar(
              imageUrl: displayImage,
              symbol: displaySymbol,
              size: 28,
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                displayName,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (displaySymbol.isNotEmpty) ...[
              const SizedBox(width: 6),
              Text(
                displaySymbol,
                style: AppTextStyles.labelMedium.copyWith(
                  color: theme.textTheme.bodyMedium?.color,
                ),
              ),
            ],
            if (rank != null) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  NumberFormatter.formatRank(rank),
                  style: AppTextStyles.caption,
                ),
              ),
            ],
          ],
        ),
        actions: [
          IconButton(
            tooltip: isWatchlisted ? 'Remove from watchlist' : 'Add to watchlist',
            icon: Icon(
              isWatchlisted ? Icons.star_rounded : Icons.star_outline_rounded,
              color: isWatchlisted ? AppColors.warning : null,
            ),
            onPressed: () async {
              final snapshot = detail != null
                  ? CoinModel(
                      id: detail.id,
                      symbol: detail.symbol,
                      name: detail.name,
                      image: detail.bestImage,
                      currentPrice: detail.marketData.usdPrice,
                      marketCap: detail.marketData.usdMarketCap,
                      marketCapRank: detail.marketCapRank,
                      totalVolume: detail.marketData.usdVolume,
                      priceChange24h: detail.marketData.priceChange24h,
                      priceChangePercentage24h: detail.marketData.priceChangePercentage24h,
                    )
                  : fallbackCoin;

              final added = await watchlistProvider.toggleWatchlist(
                widget.args.coinId,
                coinSnapshot: snapshot,
              );
              if (!context.mounted) return;
              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(
                  SnackBar(
                    content: Text(
                      added
                          ? 'Added $displayName to your watchlist'
                          : 'Removed $displayName from your watchlist',
                    ),
                  ),
                );
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: _buildBody(context, coinProvider, chartProvider, detail, fallbackCoin),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    CoinProvider coinProvider,
    ChartProvider chartProvider,
    CoinDetailModel? detail,
    CoinModel? fallbackCoin,
  ) {
    if (coinProvider.isDetailLoading && detail == null && fallbackCoin == null) {
      return const Center(child: CircularProgressIndicator());
    }

    if (coinProvider.detailError != null && detail == null && fallbackCoin == null) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          AppErrorWidget(
            message: coinProvider.detailError!,
            onRetry: _refresh,
          ),
        ],
      );
    }

    final theme = Theme.of(context);
    final secondaryColor = theme.textTheme.bodyMedium?.color;
    final price = detail?.marketData.usdPrice ?? fallbackCoin?.currentPrice;
    final change24hAbs = detail?.marketData.priceChange24h ?? fallbackCoin?.priceChange24h;
    final change24hPct =
        detail?.marketData.priceChangePercentage24h ?? fallbackCoin?.priceChangePercentage24h;
    final isPositive = (change24hPct ?? 0) >= 0;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: AppSpacing.screenPadding,
      children: [
        // Price Section
        Card(
          child: Padding(
            padding: AppSpacing.cardPadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Price (USD)',
                      style: AppTextStyles.caption.copyWith(color: secondaryColor),
                    ),
                    if (coinProvider.detailSourceLabel != null)
                      DataSourceBadge(
                        label: coinProvider.detailSourceLabel!,
                        isMock: coinProvider.detailIsMock,
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  CurrencyFormatter.formatPrice(price),
                  style: AppTextStyles.priceLarge.copyWith(
                    color: theme.textTheme.displayLarge?.color,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 10,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    PriceChangeBadge(percentage: change24hPct),
                    if (change24hAbs != null)
                      Text(
                        '${change24hAbs >= 0 ? '+' : ''}${CurrencyFormatter.formatPrice(change24hAbs)} (24h)',
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: isPositive ? AppColors.positive : AppColors.negative,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isPositive ? Icons.trending_up_rounded : Icons.trending_down_rounded,
                          size: 18,
                          color: isPositive ? AppColors.positive : AppColors.negative,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          isPositive ? 'Bullish 24h' : 'Bearish 24h',
                          style: AppTextStyles.caption.copyWith(
                            color: isPositive ? AppColors.positive : AppColors.negative,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                if (coinProvider.binanceTicker?.price != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    'Binance Spot (${coinProvider.binanceTicker!.symbol}): ${CurrencyFormatter.formatPrice(coinProvider.binanceTicker!.price)}',
                    style: AppTextStyles.caption.copyWith(color: secondaryColor),
                  ),
                ],
              ],
            ),
          ),
        ),

        const SizedBox(height: AppSpacing.md),

        // Interactive Price Chart
        Card(
          child: Padding(
            padding: AppSpacing.cardPadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Price Chart', style: theme.textTheme.titleMedium),
                const SizedBox(height: 12),
                ChartPeriodSelector(
                  selectedDays: chartProvider.selectedDays,
                  onPeriodSelected: chartProvider.selectPeriod,
                ),
                const SizedBox(height: 14),
                PriceChartWidget(
                  chart: chartProvider.currentChart,
                  isLoading: chartProvider.isLoading,
                  error: chartProvider.error,
                  sourceLabel: chartProvider.sourceLabel,
                  isMock: chartProvider.isMock,
                  onRetry: () => chartProvider.loadChart(
                    widget.args.coinId,
                    forceRefresh: true,
                  ),
                ),
              ],
            ),
          ),
        ),

        if (coinProvider.detailError != null && detail == null) ...[
          const SizedBox(height: AppSpacing.md),
          AppErrorWidget(
            message: coinProvider.detailError!,
            onRetry: _refresh,
            compact: true,
          ),
        ],

        const SizedBox(height: AppSpacing.lg),
        Text('Market Statistics', style: theme.textTheme.titleLarge),
        const SizedBox(height: AppSpacing.sm),

        // Market Information Grid
        LayoutBuilder(
          builder: (context, constraints) {
            final crossAxisCount = constraints.maxWidth >= 600 ? 3 : 2;
            final marketData = detail?.marketData;
            final stats = [
              _StatItem(
                label: 'Market Cap',
                value: CurrencyFormatter.formatCompactCurrency(
                  marketData?.usdMarketCap ?? fallbackCoin?.marketCap,
                ),
                icon: Icons.account_balance_wallet_outlined,
              ),
              _StatItem(
                label: 'Fully Diluted Val.',
                value: CurrencyFormatter.formatCompactCurrency(marketData?.usdFdv),
                icon: Icons.analytics_outlined,
              ),
              _StatItem(
                label: '24h Trading Volume',
                value: CurrencyFormatter.formatCompactCurrency(
                  marketData?.usdVolume ?? fallbackCoin?.totalVolume,
                ),
                icon: Icons.bar_chart_rounded,
              ),
              _StatItem(
                label: 'Circulating Supply',
                value: NumberFormatter.formatCompact(
                  marketData?.circulatingSupply ?? fallbackCoin?.circulatingSupply,
                ),
                icon: Icons.sync_rounded,
              ),
              _StatItem(
                label: 'Total Supply',
                value: NumberFormatter.formatCompact(
                  marketData?.totalSupply ?? fallbackCoin?.totalSupply,
                ),
                icon: Icons.layers_outlined,
              ),
              _StatItem(
                label: 'Max Supply',
                value: NumberFormatter.formatCompact(
                  marketData?.maxSupply ?? fallbackCoin?.maxSupply,
                ),
                icon: Icons.all_inclusive_rounded,
              ),
              _StatItem(
                label: 'All-Time High',
                value: CurrencyFormatter.formatPrice(
                  marketData?.usdAth ?? fallbackCoin?.ath,
                ),
                icon: Icons.arrow_circle_up_rounded,
                accentColor: AppColors.positive,
              ),
              _StatItem(
                label: 'All-Time Low',
                value: CurrencyFormatter.formatPrice(
                  marketData?.usdAtl ?? fallbackCoin?.atl,
                ),
                icon: Icons.arrow_circle_down_rounded,
                accentColor: AppColors.negative,
              ),
            ];

            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: stats.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: crossAxisCount,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 1.55,
              ),
              itemBuilder: (context, index) {
                final item = stats[index];
                return MarketStatCard(
                  label: item.label,
                  value: item.value,
                  icon: item.icon,
                  accentColor: item.accentColor,
                );
              },
            );
          },
        ),

        const SizedBox(height: AppSpacing.lg),

        // Coin Description
        Text('About ${detail?.name ?? widget.args.name ?? ''}', style: theme.textTheme.titleLarge),
        const SizedBox(height: AppSpacing.sm),
        Card(
          child: Padding(
            padding: AppSpacing.cardPadding,
            child: detail == null && coinProvider.isDetailLoading
                ? const Center(child: CircularProgressIndicator())
                : Text(
                    (detail != null && detail.description.isNotEmpty)
                        ? detail.description
                        : 'Description is not available from the market data provider.',
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: (detail != null && detail.description.isNotEmpty)
                          ? theme.textTheme.bodyLarge?.color
                          : secondaryColor,
                    ),
                  ),
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
      ],
    );
  }
}

class _StatItem {
  final String label;
  final String value;
  final IconData icon;
  final Color? accentColor;

  const _StatItem({
    required this.label,
    required this.value,
    required this.icon,
    this.accentColor,
  });
}
