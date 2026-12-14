import 'package:flutter/material.dart';
import '../core/constants/app_constants.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_text_styles.dart';
import '../core/utils/currency_formatter.dart';
import '../models/global_market_model.dart';
import 'coin_card.dart';

class DataSourceBadge extends StatelessWidget {
  final String label;
  final bool isMock;

  const DataSourceBadge({
    super.key,
    required this.label,
    this.isMock = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = isMock ? AppColors.warning : Theme.of(context).colorScheme.primary;
    final bg = isMock ? AppColors.warningSoft : color.withValues(alpha: 0.14);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: AppTextStyles.caption.copyWith(
          color: color,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class MarketSummaryCard extends StatelessWidget {
  final GlobalMarketModel globalMarket;
  final String? sourceLabel;
  final bool isMock;
  final VoidCallback? onTap;

  const MarketSummaryCard({
    super.key,
    required this.globalMarket,
    this.sourceLabel,
    this.isMock = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final secondaryColor = theme.textTheme.bodyMedium?.color;

    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
        child: Padding(
          padding: AppSpacing.cardPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.public_rounded,
                    size: 18,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Global Market Cap',
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  if (sourceLabel != null)
                    DataSourceBadge(label: sourceLabel!, isMock: isMock),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 10,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    CurrencyFormatter.formatCompactCurrency(globalMarket.totalMarketCapUsd),
                    style: AppTextStyles.headlineMedium.copyWith(
                      color: theme.textTheme.displayLarge?.color,
                    ),
                  ),
                  PriceChangeBadge(
                    percentage: globalMarket.marketCapChangePercentage24hUsd,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Divider(),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _SummaryMetric(
                      label: '24h Volume',
                      value: CurrencyFormatter.formatCompactCurrency(
                        globalMarket.totalVolumeUsd,
                      ),
                      secondaryColor: secondaryColor,
                    ),
                  ),
                  Expanded(
                    child: _SummaryMetric(
                      label: 'BTC Dominance',
                      value: globalMarket.bitcoinDominance != null
                          ? '${globalMarket.bitcoinDominance!.toStringAsFixed(1)}%'
                          : 'N/A',
                      secondaryColor: secondaryColor,
                    ),
                  ),
                  if (globalMarket.ethereumDominance != null)
                    Expanded(
                      child: _SummaryMetric(
                        label: 'ETH Dominance',
                        value: '${globalMarket.ethereumDominance!.toStringAsFixed(1)}%',
                        secondaryColor: secondaryColor,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryMetric extends StatelessWidget {
  final String label;
  final String value;
  final Color? secondaryColor;

  const _SummaryMetric({
    required this.label,
    required this.value,
    this.secondaryColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTextStyles.caption.copyWith(color: secondaryColor),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: AppTextStyles.titleMedium.copyWith(
            color: Theme.of(context).textTheme.titleMedium?.color,
          ),
        ),
      ],
    );
  }
}
