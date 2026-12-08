import 'dart:io';
import 'package:dio/dio.dart';
import 'package:dio/io.dart';

import '../constants/api_endpoints.dart';
import '../models/completion_log_model.dart';
import '../models/product_model.dart';
import '../models/routine_model.dart';

/// Cloud Sync ရလဒ် Model (NFR-3.2)။
class SyncResult {
  final DateTime syncedAt;
  final List<RoutineModel> routines;
  final List<ProductModel> products;
  final List<CompletionLogModel> logs;

  const SyncResult({
    required this.syncedAt,
    required this.routines,
    required this.products,
    required this.logs,
  });
}

/// NFR-3.2 & NFR-4.1: Dio HTTP Client ကို အသုံးပြု၍
/// TLS 1.3 (HTTPS) နှင့် Last-Write-Wins Cloud Sync ပြုလုပ်ပေးသည့် Service ဖြစ်သည်။
class ApiSyncService {
  final Dio _dio;

  ApiSyncService({Dio? dio, String? baseUrl})
      : _dio = dio ?? _buildSecureDio(baseUrl ?? ApiEndpoints.localDevBaseUrl);

  static Dio _buildSecureDio(String baseUrl) {
    final dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 8),
        receiveTimeout: const Duration(seconds: 12),
        headers: {'Content-Type': 'application/json'},
      ),
    );

    // NFR-4.1: HTTPS ချိတ်ဆက်မှုများတွင် TLS 1.3 နှင့် Secure Context အသုံးပြုရန် စီစဉ်ခြင်း
    dio.httpClientAdapter = IOHttpClientAdapter(
      createHttpClient: () {
        final context = SecurityContext.defaultContext;
        return HttpClient(context: context);
      },
    );
    return dio;
  }

  void updateBaseUrl(String baseUrl) {
    _dio.options.baseUrl = baseUrl;
  }

  Future<bool> checkHealth() async {
    try {
      final res = await _dio.get(ApiEndpoints.health);
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  /// NFR-3.2: Local Routine, Product, Log များကို Server သို့ Last-Write-Wins Sync ပို့ဆောင်သည်။
  Future<SyncResult> syncAll({
    required String userId,
    DateTime? lastSyncedAt,
    required List<RoutineModel> routines,
    required List<ProductModel> products,
    required List<CompletionLogModel> logs,
  }) async {
    final response = await _dio.post(
      ApiEndpoints.sync,
      data: {
        'user_id': userId,
        'last_synced_at': lastSyncedAt?.toUtc().toIso8601String(),
        'routines': routines.map((r) => r.toJson()).toList(),
        'products': products.map((p) => p.toJson()).toList(),
        'logs': logs.map((l) => l.toJson()).toList(),
      },
    );

    final data = Map<String, dynamic>.from(response.data as Map);
    return SyncResult(
      syncedAt: DateTime.tryParse(data['synced_at'] as String? ?? '')?.toUtc() ??
          DateTime.now().toUtc(),
      routines: (data['routines'] as List<dynamic>? ?? [])
          .map((e) => RoutineModel.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      products: (data['products'] as List<dynamic>? ?? [])
          .map((e) => ProductModel.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      logs: (data['logs'] as List<dynamic>? ?? [])
          .map((e) => CompletionLogModel.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
    );
  }
}
