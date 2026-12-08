import 'dart:typed_data';

import '../models/completion_log_model.dart';
import '../services/local_storage_service.dart';
import '../services/sandbox_file_service.dart';
import '../services/streak_service.dart';

/// FR-3.1, FR-3.2, FR-3.3: Routine ပြီးမြောက်မှု မှတ်တမ်း၊
/// Streak နှင့် Sandboxed Encrypted Photo Repository ဖြစ်သည်။
class LogRepository {
  final LocalStorageService _storage;
  final SandboxFileService _fileService;
  final StreakService _streakService;

  LogRepository(
    this._storage,
    this._fileService, {
    StreakService? streakService,
  }) : _streakService = streakService ?? const StreakService();

  Future<List<CompletionLogModel>> getLogs({bool includeDeleted = false}) async {
    final all = await _storage.loadAllLogs();
    if (includeDeleted) return all;
    return all.where((l) => !l.isDeleted).toList();
  }

  Future<void> addOrUpdateLog(CompletionLogModel log) async {
    final all = await _storage.loadAllLogs();
    final updated = log.copyWith(updatedAt: DateTime.now().toUtc());
    final index = all.indexWhere((l) => l.clientId == updated.clientId);
    if (index >= 0) {
      all[index] = updated;
    } else {
      all.add(updated);
    }
    await _storage.saveAllLogs(all);
  }

  Future<String> saveEncryptedProgressPhoto(String sourcePath) {
    return _fileService.importAndEncryptPhoto(sourcePath);
  }

  Future<String> saveEncryptedProgressPhotoBytes(Uint8List plainBytes) {
    return _fileService.saveEncryptedPhoto(plainBytes);
  }

  Future<Uint8List?> readDecryptedProgressPhoto(String relativePath) {
    return _fileService.readDecryptedPhoto(relativePath);
  }

  StreakStats calculateStreakStats(List<CompletionLogModel> logs) {
    return _streakService.calculate(logs);
  }
}
