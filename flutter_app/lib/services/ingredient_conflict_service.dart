import '../constants/ingredient_rules.dart';
import '../models/app_settings_model.dart';
import '../models/routine_model.dart';

/// FR-1.3: Offline-First Active Ingredient Conflict Rule Engine Service။
class IngredientConflictService {
  const IngredientConflictService();

  /// Routine အဆင့်များအတွင်း အတူတွဲမသုံးသင့်သော Active Ingredients များကို စစ်ဆေးသည်။
  List<ConflictAlertModel> evaluateRoutine(List<RoutineStepModel> steps) {
    final alerts = <ConflictAlertModel>[];
    final seenKeys = <String>{};

    for (var i = 0; i < steps.length; i++) {
      final ingI = _normalize(steps[i].activeIngredients);
      if (ingI.isEmpty) continue;

      for (var j = i + 1; j < steps.length; j++) {
        final ingJ = _normalize(steps[j].activeIngredients);
        if (ingJ.isEmpty) continue;

        for (final rule in IngredientRules.conflictMatrix) {
          final matchAB = ingI.any(rule.groupA.contains) && ingJ.any(rule.groupB.contains);
          final matchBA = ingI.any(rule.groupB.contains) && ingJ.any(rule.groupA.contains);
          if (!matchAB && !matchBA) continue;

          final idA = steps[i].id.compareTo(steps[j].id) <= 0 ? steps[i].id : steps[j].id;
          final idB = steps[i].id.compareTo(steps[j].id) <= 0 ? steps[j].id : steps[i].id;
          final dedupKey = '$idA|$idB|${rule.titleMy}';
          if (!seenKeys.add(dedupKey)) continue;

          final combined = {...rule.groupA, ...rule.groupB};
          final matchedA = steps[i].activeIngredients.firstWhere(
                (x) => combined.contains(x.trim().toLowerCase()),
                orElse: () => steps[i].activeIngredients.first,
              );
          final matchedB = steps[j].activeIngredients.firstWhere(
                (x) => combined.contains(x.trim().toLowerCase()),
                orElse: () => steps[j].activeIngredients.first,
              );

          alerts.add(
            ConflictAlertModel(
              ingredientA: matchedA,
              ingredientB: matchedB,
              stepAName: steps[i].productName,
              stepBName: steps[j].productName,
              severity: rule.severity,
              titleMy: rule.titleMy,
              explanationMy: rule.explanationMy,
              recommendationMy: rule.recommendationMy,
            ),
          );
        }
      }
    }
    return alerts;
  }

  List<String> _normalize(List<String> raw) {
    return raw.map((e) => e.trim().toLowerCase()).where((e) => e.isNotEmpty).toList();
  }
}
