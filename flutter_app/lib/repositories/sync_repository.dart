import '../models/completion_log_model.dart';
import '../models/product_model.dart';
import '../models/routine_model.dart';
import '../services/api_sync_service.dart';
import '../services/local_storage_service.dart';

/// NFR-3.2: Optional Background Cloud Sync Repository (Last-Write-Wins Merge)။
class SyncRepository {
  final LocalStorageService _storage;
  final ApiSyncService _api;

  SyncRepository(this._storage, this._api);

  /// Local နှင့် Remote Server Data များကို updated_at timestamp ဖြင့် Last-Write-Wins ပေါင်းစည်းသည်။
  Future<DateTime> synchronize({String userId = 'default_user'}) async {
    final settings = await _storage.loadSettings();
    _api.updateBaseUrl(settings.serverBaseUrl);

    final localRoutines = await _storage.loadRoutines();
    final localProducts = await _storage.loadProducts();
    final localLogs = await _storage.loadAllLogs();

    final serverResult = await _api.syncAll(
      userId: userId,
      lastSyncedAt: settings.lastSyncedAt,
      routines: localRoutines,
      products: localProducts,
      logs: localLogs,
    );

    final mergedRoutines = _mergeRoutines(localRoutines, serverResult.routines);
    final mergedProducts = _mergeProducts(localProducts, serverResult.products);
    final mergedLogs = _mergeLogs(localLogs, serverResult.logs);

    await _storage.saveRoutines(mergedRoutines);
    await _storage.saveProducts(mergedProducts);
    await _storage.saveAllLogs(mergedLogs);
    await _storage.saveSettings(settings.copyWith(lastSyncedAt: serverResult.syncedAt));

    return serverResult.syncedAt;
  }

  List<RoutineModel> _mergeRoutines(
    List<RoutineModel> local,
    List<RoutineModel> remote,
  ) {
    final map = {for (final item in local) item.clientId: item};
    for (final r in remote) {
      final existing = map[r.clientId];
      if (existing == null || !r.updatedAt.isBefore(existing.updatedAt)) {
        map[r.clientId] = r;
      }
    }
    return map.values.toList();
  }

  List<ProductModel> _mergeProducts(
    List<ProductModel> local,
    List<ProductModel> remote,
  ) {
    final map = {for (final item in local) item.clientId: item};
    for (final p in remote) {
      final existing = map[p.clientId];
      if (existing == null || !p.updatedAt.isBefore(existing.updatedAt)) {
        map[p.clientId] = p;
      }
    }
    return map.values.toList();
  }

  List<CompletionLogModel> _mergeLogs(
    List<CompletionLogModel> local,
    List<CompletionLogModel> remote,
  ) {
    final map = {for (final item in local) item.clientId: item};
    for (final l in remote) {
      final existing = map[l.clientId];
      if (existing == null || !l.updatedAt.isBefore(existing.updatedAt)) {
        map[l.clientId] = l;
      }
    }
    final list = map.values.toList();
    list.sort((a, b) => b.completedAt.compareTo(a.completedAt));
    return list;
  }
}
