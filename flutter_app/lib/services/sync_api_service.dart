import 'package:dio/dio.dart';

import '../constants/api_endpoints.dart';
import '../models/completion_log_model.dart';
import '../models/product_model.dart';
import '../models/routine_model.dart';
import 'api_sync_service.dart';
import 'streak_service.dart';

/// NFR-3.2: Cloud Sync ရလဒ် Model (Legacy API Compatibility)။
class SyncPayload {
  final DateTime syncedAt;
  final List<RoutineModel> routines;
  final List<ProductModel> products;
  final List<CompletionLogModel> logs;
  final StreakStats streakSummary;

  const SyncPayload({
    required this.syncedAt,
    required this.routines,
    required this.products,
    required this.logs,
    required this.streakSummary,
  });

  factory SyncPayload.fromJson(Map<String, dynamic> json) {
    final routines = (json['routines'] as List<dynamic>? ?? [])
        .map((e) => RoutineModel.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    final products = (json['products'] as List<dynamic>? ?? [])
        .map((e) => ProductModel.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    final logs = (json['logs'] as List<dynamic>? ?? [])
        .map((e) => CompletionLogModel.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();

    final calculated = const StreakService().calculate(logs);
    final summary = json['streak_summary'] != null
        ? Map<String, dynamic>.from(json['streak_summary'] as Map)
        : const <String, dynamic>{};

    return SyncPayload(
      syncedAt: DateTime.tryParse(json['synced_at'] as String? ?? '')?.toUtc() ??
          DateTime.now().toUtc(),
      routines: routines,
      products: products,
      logs: logs,
      streakSummary: StreakStats(
        currentStreak: summary['current_streak'] as int? ?? calculated.currentStreak,
        longestStreak: summary['longest_streak'] as int? ?? calculated.longestStreak,
        totalCompletions:
            summary['total_completions'] as int? ?? calculated.totalCompletions,
        completedDayKeys: calculated.completedDayKeys,
      ),
    );
  }
}

/// NFR-3.2 (Optional Cloud Sync) & NFR-4.1 (TLS Security):
/// FastAPI + MongoDB Backend နှင့် Sync ပြုလုပ်သည့် Legacy-compatible Service။
///
/// အမှန်တကယ် HTTP လုပ်ဆောင်မှုများကို [ApiSyncService] သို့ Delegation ပြုလုပ်သည်။
class SyncApiService {
  final ApiSyncService _api;

  SyncApiService({
    String baseUrl = ApiEndpoints.defaultBaseUrl,
    Dio? dio,
  }) : _api = ApiSyncService(dio: dio, baseUrl: baseUrl);

  void updateBaseUrl(String baseUrl) {
    if (baseUrl.trim().isNotEmpty) {
      _api.updateBaseUrl(baseUrl.trim());
    }
  }

  Future<bool> checkHealth() => _api.checkHealth();

  /// NFR-3.2: Last-Write-Wins Timestamp စနစ်ဖြင့် Local Data များကို Server နှင့် Sync ပြုလုပ်သည်။
  Future<SyncPayload> syncAll({
    required String userId,
    DateTime? lastSyncedAt,
    required List<RoutineModel> routines,
    required List<ProductModel> products,
    required List<CompletionLogModel> logs,
  }) async {
    final result = await _api.syncAll(
      userId: userId,
      lastSyncedAt: lastSyncedAt,
      routines: routines,
      products: products,
      logs: logs,
    );

    return SyncPayload(
      syncedAt: result.syncedAt,
      routines: result.routines,
      products: result.products,
      logs: result.logs,
      streakSummary: const StreakService().calculate(result.logs),
    );
  }
}
