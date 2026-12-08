import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

import '../constants/api_endpoints.dart';
import '../models/active_timer_state_model.dart';
import '../models/app_settings_model.dart';
import '../models/completion_log_model.dart';
import '../models/product_model.dart';
import '../models/routine_model.dart';

/// NFR-3.1 (Offline-First) နှင့် NFR-3.3 (Crash Recovery) အတွက်
/// SharedPreferences JSON Store + Schema Versioning + နှစ်အလိုက် Log Partitioning Service ဖြစ်သည်။
class LocalStorageService {
  final SharedPreferences _prefs;

  LocalStorageService(this._prefs);

  static Future<LocalStorageService> create() async {
    final prefs = await SharedPreferences.getInstance();
    final service = LocalStorageService(prefs);
    await service.ensureSchemaVersion();
    return service;
  }

  /// အနာဂတ် App Update များတွင် Data မပျက်စီးစေရန် Schema Version စစ်ဆေးသိမ်းဆည်းသည်။
  Future<void> ensureSchemaVersion() async {
    final existing = _prefs.getInt(StorageKeys.schemaVersion);
    if (existing == null) {
      await _prefs.setInt(StorageKeys.schemaVersion, StorageKeys.currentSchemaVersion);
    } else if (existing < StorageKeys.currentSchemaVersion) {
      // Migration hook: လိုအပ်ပါက v1 -> v2 ပြောင်းလဲမှုများ ထည့်သွင်းရန်
      await _prefs.setInt(StorageKeys.schemaVersion, StorageKeys.currentSchemaVersion);
    }
  }

  // -------------------- Routines --------------------

  Future<List<RoutineModel>> loadRoutines() async {
    final raw = _prefs.getString(StorageKeys.routines);
    if (raw == null || raw.isEmpty) return [];
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((e) => RoutineModel.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<void> saveRoutines(List<RoutineModel> routines) async {
    final encoded = jsonEncode(routines.map((r) => r.toJson()).toList());
    await _prefs.setString(StorageKeys.routines, encoded);
  }

  // -------------------- Products (PAO Shelf) --------------------

  Future<List<ProductModel>> loadProducts() async {
    final raw = _prefs.getString(StorageKeys.products);
    if (raw == null || raw.isEmpty) return [];
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((e) => ProductModel.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<void> saveProducts(List<ProductModel> products) async {
    final encoded = jsonEncode(products.map((p) => p.toJson()).toList());
    await _prefs.setString(StorageKeys.products, encoded);
  }

  // -------------------- Completion Logs (Yearly Partitioned: logs_2026, logs_2027) --------------------

  Future<List<CompletionLogModel>> loadAllLogs() async {
    final yearsRaw = _prefs.getStringList(StorageKeys.logYearsIndex) ?? [];
    final allLogs = <CompletionLogModel>[];

    for (final yearStr in yearsRaw) {
      final year = int.tryParse(yearStr);
      if (year == null) continue;
      final raw = _prefs.getString(StorageKeys.logsForYear(year));
      if (raw == null || raw.isEmpty) continue;
      final decoded = jsonDecode(raw) as List<dynamic>;
      allLogs.addAll(
        decoded.map(
          (e) => CompletionLogModel.fromJson(Map<String, dynamic>.from(e as Map)),
        ),
      );
    }

    allLogs.sort((a, b) => b.completedAt.compareTo(a.completedAt));
    return allLogs;
  }

  Future<void> saveAllLogs(List<CompletionLogModel> logs) async {
    final byYear = <int, List<CompletionLogModel>>{};
    for (final log in logs) {
      final year = log.completedAt.toUtc().year;
      byYear.putIfAbsent(year, () => []).add(log);
    }

    final existingYears = (_prefs.getStringList(StorageKeys.logYearsIndex) ?? [])
        .map(int.tryParse)
        .whereType<int>()
        .toSet();
    final allYears = {...existingYears, ...byYear.keys}.toList()..sort();

    for (final year in allYears) {
      final list = byYear[year] ?? [];
      await _prefs.setString(
        StorageKeys.logsForYear(year),
        jsonEncode(list.map((l) => l.toJson()).toList()),
      );
    }
    await _prefs.setStringList(
      StorageKeys.logYearsIndex,
      allYears.map((y) => y.toString()).toList(),
    );
  }

  // -------------------- Active Timer State (Crash Recovery - NFR-3.3) --------------------

  Future<ActiveTimerStateModel?> loadActiveTimerState() async {
    final raw = _prefs.getString(StorageKeys.activeTimerState);
    if (raw == null || raw.isEmpty) return null;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return ActiveTimerStateModel.fromJson(map);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveActiveTimerState(ActiveTimerStateModel state) async {
    await _prefs.setString(StorageKeys.activeTimerState, jsonEncode(state.toJson()));
  }

  Future<void> clearActiveTimerState() async {
    await _prefs.remove(StorageKeys.activeTimerState);
  }

  // -------------------- App Settings --------------------

  Future<AppSettingsModel> loadSettings() async {
    final raw = _prefs.getString(StorageKeys.appSettings);
    if (raw == null || raw.isEmpty) return const AppSettingsModel();
    try {
      return AppSettingsModel.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return const AppSettingsModel();
    }
  }

  Future<void> saveSettings(AppSettingsModel settings) async {
    await _prefs.setString(StorageKeys.appSettings, jsonEncode(settings.toJson()));
  }
}
