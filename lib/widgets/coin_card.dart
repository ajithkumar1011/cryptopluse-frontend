import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../core/constants/app_constants.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_text_styles.dart';
import '../core/utils/currency_formatter.dart';
import '../core/utils/number_formatter.dart';
import '../models/coin_model.dart';

class CoinLogoAvatar extends StatelessWidget {
  final String? imageUrl;
  final String symbol;
  final double size;

  const CoinLogoAvatar({
    super.key,
    required this.imageUrl,
    required this.symbol,
    this.size = AppDimensions.coinLogoMd,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final placeholder = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: colorScheme.primary.withValues(alpha: 0.14),
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Text(
        symbol.isNotEmpty ? symbol.substring(0, symbol.length.clamp(0, 3)) : '?',
        style: AppTextStyles.caption.copyWith(
          color: colorScheme.primary,
          fontWeight: FontWeight.w700,
        ),
      ),
    );

    if (imageUrl == null || imageUrl!.isEmpty) {
      return placeholder;
    }

    return ClipOval(
      child: CachedNetworkImage(
        imageUrl: imageUrl!,
        width: size,
        height: size,
        fit: BoxFit.cover,
        placeholder: (_, _) => placeholder,
        errorWidget: (_, _, _) => placeholder,
      ),
    );
  }
}

class PriceChangeBadge extends StatelessWidget {
  final double? percentage;
  final bool compact;

  const PriceChangeBadge({
    super.key,
    required this.percentage,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    if (percentage == null) {
      return Text(
        'N/A',
        style: AppTextStyles.caption.copyWith(
          color: Theme.of(context).textTheme.bodyMedium?.color,
        ),
      );
    }

    final isPositive = percentage! >= 0;
    final color = isPositive ? AppColors.positive : AppColors.negative;
    final bgColor = isPositive ? AppColors.positiveSoft : AppColors.negativeSoft;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 6 : 8,
        vertical: compact ? 3 : 4,
      ),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isPositive ? Icons.arrow_drop_up_rounded : Icons.arrow_drop_down_rounded,
            color: color,
            size: compact ? 16 : 18,
          ),
          Text(
            CurrencyFormatter.formatPercentage(percentage),
            style: (compact ? AppTextStyles.caption : AppTextStyles.labelMedium).copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class CoinCard extends StatelessWidget {
  final CoinModel coin;
  final VoidCallback onTap;
  final bool showRank;
  final bool showMarketCap;
  final Widget? trailing;

  const CoinCard({
    super.key,
    required this.coin,
    required this.onTap,
    this.showRank = true,
    this.showMarketCap = true,
    this.trailing,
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
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              if (showRank) ...[
                SizedBox(
                  width: 30,
                  child: Text(
                    NumberFormatter.formatRank(coin.marketCapRank),
                    style: AppTextStyles.caption.copyWith(
                      color: secondaryColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
              ],
              CoinLogoAvatar(imageUrl: coin.image, symbol: coin.symbol),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      coin.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Text(
                          coin.symbol,
                          style: AppTextStyles.caption.copyWith(
                            color: secondaryColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (showMarketCap && coin.marketCap != null) ...[
                          Text(
                            ' • MCap ${CurrencyFormatter.formatCompactCurrency(coin.marketCap)}',
                            style: AppTextStyles.caption.copyWith(color: secondaryColor),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    CurrencyFormatter.formatPrice(coin.currentPrice),
                    style: AppTextStyles.priceMedium.copyWith(
                      color: theme.textTheme.titleMedium?.color,
                    ),
                  ),
                  const SizedBox(height: 4),
                  PriceChangeBadge(
                    percentage: coin.priceChangePercentage24h,
                    compact: true,
                  ),
                ],
              ),
              if (trailing != null) ...[
                const SizedBox(width: 6),
                trailing!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}
