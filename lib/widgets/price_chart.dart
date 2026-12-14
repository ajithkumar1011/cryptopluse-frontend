import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../core/constants/app_constants.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_text_styles.dart';
import '../core/utils/currency_formatter.dart';
import '../core/utils/date_formatter.dart';
import '../models/chart_model.dart';
import 'empty_state_widget.dart';
import 'error_widget.dart';
import 'market_summary_card.dart';

class PriceChartWidget extends StatefulWidget {
  final ChartModel? chart;
  final bool isLoading;
  final String? error;
  final String? sourceLabel;
  final bool isMock;
  final VoidCallback onRetry;

  const PriceChartWidget({
    super.key,
    required this.chart,
    required this.isLoading,
    required this.error,
    this.sourceLabel,
    this.isMock = false,
    required this.onRetry,
  });

  @override
  State<PriceChartWidget> createState() => _PriceChartWidgetState();
}

class _PriceChartWidgetState extends State<PriceChartWidget> {
  ChartPoint? _touchedPoint;

  @override
  void didUpdateWidget(covariant PriceChartWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.chart != widget.chart) {
      _touchedPoint = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isLoading) {
      return const SizedBox(
        height: 240,
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (widget.error != null) {
      return AppErrorWidget(
        message: widget.error!,
        onRetry: widget.onRetry,
        compact: true,
      );
    }

    final chart = widget.chart;
    if (chart == null || chart.isEmpty) {
      return const EmptyStateWidget(
        icon: Icons.show_chart_rounded,
        title: 'No chart data available',
        message: 'Historical price points are unavailable for this timeframe.',
      );
    }

    final points = chart.prices;
    final isPositive = (chart.priceChangePercentage ?? 0) >= 0;
    final lineColor = isPositive ? AppColors.positive : AppColors.negative;

    double minVal = points.first.value;
    double maxVal = points.first.value;
    for (final p in points) {
      if (p.value < minVal) minVal = p.value;
      if (p.value > maxVal) maxVal = p.value;
    }

    final range = maxVal - minVal;
    final padding = range == 0 ? (maxVal == 0 ? 1.0 : maxVal * 0.02) : range * 0.1;

    final spots = List<FlSpot>.generate(
      points.length,
      (i) => FlSpot(i.toDouble(), points[i].value),
    );

    final theme = Theme.of(context);
    final secondaryColor = theme.textTheme.bodyMedium?.color;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            if (_touchedPoint != null)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    CurrencyFormatter.formatPrice(_touchedPoint!.value),
                    style: AppTextStyles.titleLarge.copyWith(color: lineColor),
                  ),
                  Text(
                    DateFormatter.formatTooltipDate(_touchedPoint!.timestamp, chart.days),
                    style: AppTextStyles.caption.copyWith(color: secondaryColor),
                  ),
                ],
              )
            else
              Text(
                'Touch and drag to inspect historical prices',
                style: AppTextStyles.caption.copyWith(color: secondaryColor),
              ),
            if (widget.sourceLabel != null)
              DataSourceBadge(label: widget.sourceLabel!, isMock: widget.isMock),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 220,
          child: LineChart(
            LineChartData(
              minY: minVal - padding,
              maxY: maxVal + padding,
              gridData: FlGridData(
                show: true,
                drawVerticalLine: false,
                horizontalInterval: range == 0 ? 1 : range / 3,
                getDrawingHorizontalLine: (_) => FlLine(
                  color: theme.dividerTheme.color ?? Colors.grey.withValues(alpha: 0.2),
                  strokeWidth: 0.7,
                  dashArray: [4, 4],
                ),
              ),
              borderData: FlBorderData(show: false),
              titlesData: FlTitlesData(
                topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 58,
                    getTitlesWidget: (value, meta) {
                      if (value == meta.min || value == meta.max) {
                        return const SizedBox.shrink();
                      }
                      return Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: Text(
                          CurrencyFormatter.formatCompactCurrency(value),
                          style: AppTextStyles.caption.copyWith(color: secondaryColor),
                          textAlign: TextAlign.right,
                        ),
                      );
                    },
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 26,
                    interval: (points.length / 3).clamp(1, points.length).toDouble(),
                    getTitlesWidget: (value, _) {
                      final idx = value.toInt();
                      if (idx < 0 || idx >= points.length) {
                        return const SizedBox.shrink();
                      }
                      return Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          DateFormatter.formatChartAxis(points[idx].timestamp, chart.days),
                          style: AppTextStyles.caption.copyWith(color: secondaryColor),
                        ),
                      );
                    },
                  ),
                ),
              ),
              lineTouchData: LineTouchData(
                handleBuiltInTouches: true,
                touchCallback: (event, response) {
                  if (!event.isInterestedForInteractions ||
                      response == null ||
                      response.lineBarSpots == null ||
                      response.lineBarSpots!.isEmpty) {
                    if (_touchedPoint != null) {
                      setState(() => _touchedPoint = null);
                    }
                    return;
                  }
                  final index = response.lineBarSpots!.first.spotIndex;
                  if (index >= 0 && index < points.length) {
                    setState(() => _touchedPoint = points[index]);
                  }
                },
                getTouchedSpotIndicator: (barData, spotIndexes) {
                  return spotIndexes.map((_) {
                    return TouchedSpotIndicatorData(
                      FlLine(color: lineColor.withValues(alpha: 0.6), strokeWidth: 1.5),
                      FlDotData(
                        show: true,
                        getDotPainter: (_, _, _, _) => FlDotCirclePainter(
                          radius: 5,
                          color: lineColor,
                          strokeWidth: 2,
                          strokeColor: theme.scaffoldBackgroundColor,
                        ),
                      ),
                    );
                  }).toList();
                },
                touchTooltipData: LineTouchTooltipData(
                  getTooltipColor: (_) => theme.colorScheme.surfaceContainerHighest,
                  tooltipRoundedRadius: 10,
                  getTooltipItems: (touchedSpots) {
                    return touchedSpots.map((spot) {
                      final idx = spot.spotIndex.clamp(0, points.length - 1);
                      final point = points[idx];
                      return LineTooltipItem(
                        '${CurrencyFormatter.formatPrice(point.value)}\n',
                        AppTextStyles.labelMedium.copyWith(
                          color: theme.textTheme.titleMedium?.color,
                          fontWeight: FontWeight.w700,
                        ),
                        children: [
                          TextSpan(
                            text: DateFormatter.formatTooltipDate(point.timestamp, chart.days),
                            style: AppTextStyles.caption.copyWith(color: secondaryColor),
                          ),
                        ],
                      );
                    }).toList();
                  },
                ),
              ),
              lineBarsData: [
                LineChartBarData(
                  spots: spots,
                  isCurved: true,
                  curveSmoothness: 0.22,
                  color: lineColor,
                  barWidth: 2.5,
                  isStrokeCapRound: true,
                  dotData: const FlDotData(show: false),
                  belowBarData: BarAreaData(
                    show: true,
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        lineColor.withValues(alpha: 0.28),
                        lineColor.withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            duration: const Duration(milliseconds: 350),
          ),
        ),
        if (widget.isMock) ...[
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.warningSoft,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              'Displaying fallback chart data while external API is unreachable.',
              style: AppTextStyles.caption.copyWith(color: AppColors.warning),
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.xs),
      ],
    );
  }
}
