import 'package:flutter/material.dart';
import '../../constants/app_colors.dart';
import '../../constants/ingredient_rules.dart';
import '../../models/app_settings_model.dart';

/// FR-1.3: Active Ingredient Warning / High Risk Conflict Alert Banner.
class ConflictAlertBanner extends StatelessWidget {
  final List<ConflictAlertModel> alerts;

  const ConflictAlertBanner({super.key, required this.alerts});

  @override
  Widget build(BuildContext context) {
    if (alerts.isEmpty) return const SizedBox.shrink();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: alerts.map((alert) {
        final isHigh = alert.severity == ConflictSeverity.highRisk;
        final accent = isHigh
            ? (isDark ? AppColors.statusDangerDark : AppColors.statusDanger)
            : (isDark ? AppColors.statusWarningDark : AppColors.statusWarning);

        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: accent, width: 1.1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    isHigh ? Icons.dangerous_outlined : Icons.warning_amber_rounded,
                    color: accent,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${isHigh ? "High Risk" : "Warning"}: ${alert.titleMy}',
                      style: TextStyle(
                        color: accent,
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                '${alert.stepAName} (${alert.ingredientA}) ↔ ${alert.stepBName} (${alert.ingredientB})',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary(context),
                    ),
              ),
              const SizedBox(height: 4),
              Text(
                alert.explanationMy,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary(context),
                    ),
              ),
              const SizedBox(height: 4),
              Text(
                'Tip: ${alert.recommendationMy}',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontStyle: FontStyle.italic,
                      color: AppColors.textSecondary(context),
                    ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}
