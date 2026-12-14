import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/number_formatter.dart';
import '../../models/global_market_model.dart';
import '../../providers/market_provider.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/error_widget.dart';
import '../../widgets/loading_widget.dart';
import '../../widgets/market_stat_card.dart';
import '../../widgets/market_summary_card.dart';

class StatisticsScreen extends StatelessWidget {
  const StatisticsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final marketProvider = context.watch<MarketProvider>();
    final global = marketProvider.globalMarket;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Market Statistics'),
        actions: [
          if (marketProvider.globalSourceLabel != null)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Center(
                child: DataSourceBadge(
                  label: marketProvider.globalSourceLabel!,
                  isMock: marketProvider.globalIsMock,
                ),
              ),
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => marketProvider.fetchGlobalMarket(refresh: true),
        child: _buildBody(context, theme, marketProvider, global),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    ThemeData theme,
    MarketProvider marketProvider,
    GlobalMarketModel? global,
  ) {
    if (marketProvider.isGlobalLoading && global == null) {
      return ListView(
        padding: AppSpacing.screenPadding,
        children: const [LoadingWidget(itemCount: 4)],
      );
    }

    if (marketProvider.globalError != null && global == null) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          AppErrorWidget(
            message: marketProvider.globalError!,
            onRetry: () => marketProvider.fetchGlobalMarket(refresh: true),
          ),
        ],
      );
    }

    if (global == null) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          EmptyStateWidget(
            icon: Icons.pie_chart_outline_rounded,
            title: 'No statistics available',
            message: 'Global cryptocurrency market statistics could not be loaded.',
            actionLabel: 'Refresh',
            onAction: () => marketProvider.fetchGlobalMarket(refresh: true),
          ),
        ],
      );
    }

    final btcDom = global.bitcoinDominance;
    final ethDom = global.ethereumDominance;
    final hasDominance = btcDom != null && ethDom != null && (btcDom + ethDom) <= 100;
    final otherDom = hasDominance ? (100 - btcDom - ethDom).clamp(0.0, 100.0) : null;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: AppSpacing.screenPadding,
      children: [
        MarketSummaryCard(
          globalMarket: global,
          sourceLabel: marketProvider.globalSourceLabel,
          isMock: marketProvider.globalIsMock,
        ),
        const SizedBox(height: AppSpacing.md),

        LayoutBuilder(
          builder: (context, constraints) {
            final crossAxisCount = constraints.maxWidth >= 600 ? 3 : 2;
            final metrics = [
              _StatMetric(
                label: 'Global Market Cap',
                value: CurrencyFormatter.formatCompactCurrency(global.totalMarketCapUsd),
                subtitle: 'Total crypto valuation',
                icon: Icons.public_rounded,
              ),
              _StatMetric(
                label: '24h Total Volume',
                value: CurrencyFormatter.formatCompactCurrency(global.totalVolumeUsd),
                subtitle: 'Spot & exchange volume',
                icon: Icons.swap_vert_rounded,
              ),
              _StatMetric(
                label: 'Bitcoin Dominance',
                value: btcDom != null ? '${btcDom.toStringAsFixed(2)}%' : 'N/A',
                subtitle: 'Share of total market cap',
                icon: Icons.currency_bitcoin_rounded,
                accentColor: AppColors.btcDominance,
              ),
              _StatMetric(
                label: 'Ethereum Dominance',
                value: ethDom != null ? '${ethDom.toStringAsFixed(2)}%' : 'N/A',
                subtitle: 'Share of total market cap',
                icon: Icons.diamond_outlined,
                accentColor: AppColors.ethDominance,
              ),
              _StatMetric(
                label: 'Active Cryptos',
                value: NumberFormatter.formatInteger(global.activeCryptocurrencies),
                subtitle: 'Tracked assets',
                icon: Icons.token_outlined,
              ),
              _StatMetric(
                label: 'Active Markets',
                value: NumberFormatter.formatInteger(global.markets),
                subtitle: 'Exchange trading pairs',
                icon: Icons.storefront_outlined,
              ),
            ];

            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: metrics.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: crossAxisCount,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 1.45,
              ),
              itemBuilder: (context, index) {
                final m = metrics[index];
                return MarketStatCard(
                  label: m.label,
                  value: m.value,
                  subtitle: m.subtitle,
                  icon: m.icon,
                  accentColor: m.accentColor,
                );
              },
            );
          },
        ),

        if (hasDominance && otherDom != null) ...[
          const SizedBox(height: AppSpacing.lg),
          Card(
            child: Padding(
              padding: AppSpacing.cardPadding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Market Dominance Breakdown', style: theme.textTheme.titleLarge),
                  const SizedBox(height: 4),
                  Text(
                    'Percentage share of total global cryptocurrency market capitalization.',
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 200,
                    child: PieChart(
                      PieChartData(
                        centerSpaceRadius: 46,
                        sectionsSpace: 3,
                        sections: [
                          PieChartSectionData(
                            value: btcDom,
                            title: '${btcDom.toStringAsFixed(1)}%',
                            color: AppColors.btcDominance,
                            radius: 52,
                            titleStyle: AppTextStyles.labelMedium.copyWith(color: Colors.white),
                          ),
                          PieChartSectionData(
                            value: ethDom,
                            title: '${ethDom.toStringAsFixed(1)}%',
                            color: AppColors.ethDominance,
                            radius: 52,
                            titleStyle: AppTextStyles.labelMedium.copyWith(color: Colors.white),
                          ),
                          PieChartSectionData(
                            value: otherDom,
                            title: '${otherDom.toStringAsFixed(1)}%',
                            color: AppColors.otherDominance,
                            radius: 52,
                            titleStyle: AppTextStyles.labelMedium.copyWith(color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 16,
                    runSpacing: 8,
                    children: [
                      _LegendItem(
                        color: AppColors.btcDominance,
                        label: 'Bitcoin (${btcDom.toStringAsFixed(2)}%)',
                      ),
                      _LegendItem(
                        color: AppColors.ethDominance,
                        label: 'Ethereum (${ethDom.toStringAsFixed(2)}%)',
                      ),
                      _LegendItem(
                        color: AppColors.otherDominance,
                        label: 'Altcoins (${otherDom.toStringAsFixed(2)}%)',
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.xl),
      ],
    );
  }
}

class _StatMetric {
  final String label;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color? accentColor;

  const _StatMetric({
    required this.label,
    required this.value,
    required this.subtitle,
    required this.icon,
    this.accentColor,
  });
}

class _LegendItem extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendItem({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(label, style: Theme.of(context).textTheme.bodyMedium),
      ],
    );
  }
}
