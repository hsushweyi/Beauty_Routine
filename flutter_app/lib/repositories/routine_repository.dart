import '../constants/starter_templates.dart';
import '../models/app_settings_model.dart';
import '../models/routine_model.dart';
import '../services/ingredient_conflict_service.dart';
import '../services/local_storage_service.dart';

/// FR-1.1, FR-1.3, FR-1.4 & NFR-3.1: Offline-First Routine Data Repository ဖြစ်သည်။
class RoutineRepository {
  final LocalStorageService _storage;
  final IngredientConflictService _conflictService;

  RoutineRepository(
    this._storage, {
    IngredientConflictService? conflictService,
  }) : _conflictService = conflictService ?? const IngredientConflictService();

  /// Local မှ Routine များကို ဖတ်ယူပြီး ပထမဆုံးအကြိမ်ဖြစ်ပါက Starter Templates များ ထည့်သွင်းပေးသည်။
  Future<List<RoutineModel>> getRoutines({bool includeDeleted = false}) async {
    var all = await _storage.loadRoutines();
    if (all.isEmpty) {
      all = StarterTemplates.buildDefaultRoutines();
      await _storage.saveRoutines(all);
    }
    if (includeDeleted) return all;
    return all.where((r) => !r.isDeleted).toList();
  }

  /// FR-1.4: Starter Templates များကို ထပ်မံထည့်သွင်းရန် Helper Method ဖြစ်သည်။
  Future<List<RoutineModel>> resetOrRestoreTemplates() async {
    final existing = await _storage.loadRoutines();
    final templates = StarterTemplates.buildDefaultRoutines();
    final byId = {for (final r in existing) r.clientId: r};
    for (final t in templates) {
      byId[t.clientId] = t;
    }
    final merged = byId.values.toList();
    await _storage.saveRoutines(merged);
    return merged.where((r) => !r.isDeleted).toList();
  }

  Future<void> saveRoutine(RoutineModel routine) async {
    final all = await _storage.loadRoutines();
    final updated = routine.copyWith(updatedAt: DateTime.now().toUtc());
    final index = all.indexWhere((r) => r.clientId == updated.clientId);
    if (index >= 0) {
      all[index] = updated;
    } else {
      all.add(updated);
    }
    await _storage.saveRoutines(all);
  }

  Future<void> deleteRoutine(String clientId) async {
    final all = await _storage.loadRoutines();
    final index = all.indexWhere((r) => r.clientId == clientId);
    if (index >= 0) {
      all[index] = all[index].copyWith(
        isDeleted: true,
        updatedAt: DateTime.now().toUtc(),
      );
      await _storage.saveRoutines(all);
    }
  }

  List<ConflictAlertModel> checkConflicts(List<RoutineStepModel> steps) {
    return _conflictService.evaluateRoutine(steps);
  }
}
