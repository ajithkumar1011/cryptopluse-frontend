import 'package:flutter/material.dart';
import '../core/constants/app_constants.dart';
import '../core/theme/app_text_styles.dart';

class ChartPeriodSelector extends StatelessWidget {
  final int selectedDays;
  final ValueChanged<int> onPeriodSelected;

  const ChartPeriodSelector({
    super.key,
    required this.selectedDays,
    required this.onPeriodSelected,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;

    return Row(
      children: AppConstants.chartPeriods.map((period) {
        final isSelected = period.days == selectedDays;
        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: InkWell(
              onTap: () => onPeriodSelected(period.days),
              borderRadius: BorderRadius.circular(AppDimensions.chipRadius),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isSelected
                      ? primary.withValues(alpha: 0.18)
                      : theme.colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(AppDimensions.chipRadius),
                  border: Border.all(
                    color: isSelected
                        ? primary
                        : (theme.dividerTheme.color ?? Colors.transparent),
                  ),
                ),
                child: Text(
                  period.label,
                  style: AppTextStyles.labelMedium.copyWith(
                    color: isSelected ? primary : theme.textTheme.bodyMedium?.color,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
