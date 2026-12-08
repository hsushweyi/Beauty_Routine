import 'package:flutter/material.dart';

import '../../constants/app_colors.dart';
import '../../constants/ingredient_rules.dart';
import '../../models/app_settings_model.dart';

/// FR-1.3: Active Ingredient ဓာတ်မတည့်မှု သတိပေးချက် Banner Widget ဖြစ်သည်။
class ConflictBanner extends StatelessWidget {
  final List<ConflictAlertModel> alerts;

  const ConflictBanner({super.key, required this.alerts});

  @override
  Widget build(BuildContext context) {
    if (alerts.isEmpty) return const SizedBox.shrink();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      children: alerts.map((alert) {
        final isHigh = alert.severity == ConflictSeverity.highRisk;
        final accent = isHigh
            ? (isDark ? AppColors.statusDangerDark : AppColors.statusDanger)
            : (isDark ? AppColors.statusWarningDark : AppColors.statusWarning);

        return Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: accent, width: 1.2),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    isHigh ? Icons.dangerous_rounded : Icons.warning_amber_rounded,
                    color: accent,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${isHigh ? "High Risk" : "Warning"}: ${alert.titleMy}',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: accent,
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
                    ),
              ),
              const SizedBox(height: 4),
              Text(alert.explanationMy, style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 4),
              Text(
                'အကြံပြုချက်: ${alert.recommendationMy}',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}
