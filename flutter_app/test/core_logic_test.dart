import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:skincare_routine_app/constants/api_endpoints.dart';
import 'package:skincare_routine_app/constants/ingredient_rules.dart';
import 'package:skincare_routine_app/constants/starter_templates.dart';
import 'package:skincare_routine_app/logic/routine_bloc.dart';
import 'package:skincare_routine_app/logic/shelf_bloc.dart';
import 'package:skincare_routine_app/logic/timer_bloc.dart';
import 'package:skincare_routine_app/models/active_timer_state_model.dart';
import 'package:skincare_routine_app/models/completion_log_model.dart';
import 'package:skincare_routine_app/models/product_model.dart';
import 'package:skincare_routine_app/models/routine_model.dart';
import 'package:skincare_routine_app/repositories/product_repository.dart';
import 'package:skincare_routine_app/repositories/routine_repository.dart';
import 'package:skincare_routine_app/services/export_service.dart';
import 'package:skincare_routine_app/services/ingredient_conflict_service.dart';
import 'package:skincare_routine_app/services/local_storage_service.dart';
import 'package:skincare_routine_app/services/sandbox_file_service.dart';
import 'package:skincare_routine_app/services/security_service.dart';
import 'package:skincare_routine_app/services/streak_service.dart';
import 'package:skincare_routine_app/services/timer_engine_service.dart';

/// Unit Test များအတွက် Platform Plugin မလိုအပ်သော Fake Feedback Driver ဖြစ်သည်။
class _FakeTimerFeedbackDriver implements TimerFeedbackDriver {
  bool wakeLockEnabled = false;
  int stepCompleteCalls = 0;
  int routineCompleteCalls = 0;

  @override
  Future<void> setWakeLock(bool enabled) async {
    wakeLockEnabled = enabled;
  }

  @override
  Future<void> notifyStepComplete({
    required String stepName,
    required bool soundEnabled,
    required bool ttsEnabled,
    required bool vibrationEnabled,
  }) async {
    stepCompleteCalls += 1;
  }

  @override
  Future<void> notifyRoutineComplete({
    required String routineName,
    required bool soundEnabled,
    required bool ttsEnabled,
    required bool vibrationEnabled,
  }) async {
    routineCompleteCalls += 1;
  }

  @override
  Future<void> speakStepInstruction(String text, {required bool ttsEnabled}) async {}
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('FR-1.2 & FR-1.4 Models & Starter Templates', () {
    test('RoutineStepModel clamps duration between 10s and 1800s and serializes JSON', () {
      const tooShort = RoutineStepModel(
        id: 's1',
        orderIndex: 0,
        productName: 'Cleanser',
        category: ProductCategory.cleanser,
        durationSeconds: 3,
      );
      expect(tooShort.clampedDurationSeconds, 10);

      final roundTrip = RoutineStepModel.fromJson(tooShort.toJson());
      expect(roundTrip.durationSeconds, 10);
      expect(roundTrip.category, ProductCategory.cleanser);
    });

    test('StarterTemplates provides Morning, Night, and Exfoliation routines', () {
      final templates = StarterTemplates.buildDefaultRoutines();
      expect(templates.length, 3);
      expect(templates.any((r) => r.routineType == RoutineType.morning), isTrue);
      expect(templates.any((r) => r.routineType == RoutineType.night), isTrue);
    });
  });

  group('FR-1.3 Ingredient Conflict Rule Engine', () {
    const engine = IngredientConflictService();

    test('Detects High Risk conflict between Retinol and Salicylic Acid', () {
      final alerts = engine.evaluateRoutine(const [
        RoutineStepModel(
          id: '1',
          orderIndex: 0,
          productName: 'BHA Toner',
          category: ProductCategory.toner,
          activeIngredients: ['Salicylic Acid'],
        ),
        RoutineStepModel(
          id: '2',
          orderIndex: 1,
          productName: 'Night Retinol',
          category: ProductCategory.serum,
          activeIngredients: ['Retinol'],
        ),
      ]);
      expect(alerts.length, 1);
      expect(alerts.first.severity, ConflictSeverity.highRisk);
    });

    test('Returns empty list for safe hydrating ingredients', () {
      final alerts = engine.evaluateRoutine(const [
        RoutineStepModel(
          id: '1',
          orderIndex: 0,
          productName: 'Toner',
          category: ProductCategory.toner,
          activeIngredients: ['Hyaluronic Acid'],
        ),
        RoutineStepModel(
          id: '2',
          orderIndex: 1,
          productName: 'Cream',
          category: ProductCategory.moisturizer,
          activeIngredients: ['Ceramides'],
        ),
      ]);
      expect(alerts, isEmpty);
    });
  });

  group('FR-4.1 & FR-4.2 PAO Expiry Calculator', () {
    test('Classifies Active (>14d), Expiring Soon (<=14d), and Expired (<=0d)', () {
      final ref = DateTime.utc(2026, 6, 15);

      final active = ProductModel(
        clientId: 'p1',
        brand: 'B1',
        name: 'Toner',
        openedDate: DateTime.utc(2026, 1, 1),
        paoMonths: 6,
        createdAt: ref,
        updatedAt: ref,
      );
      expect(active.expiryStatus(referenceTime: ref), ExpiryStatus.active);
      expect(active.daysRemaining(referenceTime: ref), 16);

      final soon = ProductModel(
        clientId: 'p2',
        brand: 'B2',
        name: 'Serum',
        openedDate: DateTime.utc(2025, 12, 25),
        paoMonths: 6,
        createdAt: ref,
        updatedAt: ref,
      );
      expect(soon.expiryStatus(referenceTime: ref), ExpiryStatus.expiringSoon);
      expect(soon.daysRemaining(referenceTime: ref), 10);

      final expired = ProductModel(
        clientId: 'p3',
        brand: 'B3',
        name: 'VitC',
        openedDate: DateTime.utc(2026, 1, 1),
        paoMonths: 3,
        createdAt: ref,
        updatedAt: ref,
      );
      expect(expired.expiryStatus(referenceTime: ref), ExpiryStatus.expired);
    });
  });

  group('FR-3.2 StreakService & NFR-3.1 Yearly Log Partitioning', () {
    test('Calculates current and longest streaks accurately', () {
      final today = DateTime(2026, 6, 15, 10, 0);
      final logs = [
        CompletionLogModel(
          clientId: 'l1',
          routineId: 'r1',
          routineName: 'M',
          completedAt: today.subtract(const Duration(days: 4)),
          totalDurationSeconds: 120,
          updatedAt: today,
        ),
        CompletionLogModel(
          clientId: 'l2',
          routineId: 'r1',
          routineName: 'M',
          completedAt: today.subtract(const Duration(days: 1)),
          totalDurationSeconds: 120,
          updatedAt: today,
        ),
        CompletionLogModel(
          clientId: 'l3',
          routineId: 'r1',
          routineName: 'N',
          completedAt: today,
          totalDurationSeconds: 120,
          updatedAt: today,
        ),
      ];
      final stats = const StreakService().calculate(logs, referenceDate: today);
      expect(stats.currentStreak, 2);
      expect(stats.longestStreak, 2);
      expect(stats.totalCompletions, 3);
    });

    test('Partitions logs by year keys (logs_2025, logs_2026) in SharedPreferences', () async {
      final prefs = await SharedPreferences.getInstance();
      final storage = LocalStorageService(prefs);
      await storage.ensureSchemaVersion();

      final log2025 = CompletionLogModel(
        clientId: 'a1',
        routineId: 'r1',
        routineName: 'R1',
        completedAt: DateTime.utc(2025, 11, 10),
        totalDurationSeconds: 100,
        updatedAt: DateTime.utc(2025, 11, 10),
      );
      final log2026 = CompletionLogModel(
        clientId: 'a2',
        routineId: 'r1',
        routineName: 'R1',
        completedAt: DateTime.utc(2026, 2, 10),
        totalDurationSeconds: 150,
        updatedAt: DateTime.utc(2026, 2, 10),
      );
      await storage.saveAllLogs([log2025, log2026]);

      expect(prefs.getInt(StorageKeys.schemaVersion), StorageKeys.currentSchemaVersion);
      expect(prefs.getString(StorageKeys.logsForYear(2025)), isNotNull);
      expect(prefs.getString(StorageKeys.logsForYear(2026)), isNotNull);

      final reloaded = await storage.loadAllLogs();
      expect(reloaded.length, 2);
      expect(reloaded.first.clientId, 'a2');
    });
  });

  group('FR-2.1..2.4, NFR-1.2 & NFR-3.3 TimerBloc & Crash Recovery', () {
    test('Timestamp timer maintains accuracy, supports +30s, Pause/Resume, and Auto-Advance', () async {
      var fakeNowMs = 1700000000000;
      final storage = await LocalStorageService.create();
      final feedback = _FakeTimerFeedbackDriver();
      final bloc = TimerBloc(
        storage,
        feedback: feedback,
        nowMsProvider: () => fakeNowMs,
      );

      final routine = RoutineModel(
        clientId: 'r_timer',
        name: 'Test Routine',
        autoAdvance: true,
        createdAt: DateTime.utc(2026),
        updatedAt: DateTime.utc(2026),
        steps: const [
          RoutineStepModel(
            id: 's1',
            orderIndex: 0,
            productName: 'Step 1',
            category: ProductCategory.cleanser,
            durationSeconds: 20,
          ),
          RoutineStepModel(
            id: 's2',
            orderIndex: 1,
            productName: 'Step 2',
            category: ProductCategory.toner,
            durationSeconds: 30,
          ),
        ],
      );

      bloc.add(StartRoutineTimerEvent(routine));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(bloc.state.status, TimerStatus.running);
      expect(bloc.state.remainingSeconds, 20);
      expect(feedback.wakeLockEnabled, isTrue);

      // +30s ထပ်တိုးခြင်း
      bloc.add(const AddExtraTimeEvent(30));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(bloc.state.remainingSeconds, 50);

      // ဖုန်း Sleep ဝင်ပြီး ၂၅ စက္ကန့်အကြာ ပြန်တက်လာသည့်အခြေအနေ (NFR-1.2)
      fakeNowMs += 25000;
      bloc.add(const SyncWithClockEvent());
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(bloc.state.remainingSeconds, 25);

      // Pause & Resume (FR-2.2)
      bloc.add(const PauseTimerEvent());
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(bloc.state.status, TimerStatus.paused);
      expect(feedback.wakeLockEnabled, isFalse);

      bloc.add(const ResumeTimerEvent());
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(bloc.state.status, TimerStatus.running);

      // Step 1 ပြီးဆုံးချိန် Auto-Advance ဖြင့် Step 2 သို့ ကူးပြောင်းခြင်း (FR-2.4)
      fakeNowMs += 25000;
      bloc.add(const SyncWithClockEvent());
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(bloc.state.currentStepIndex, 1);
      expect(bloc.state.remainingSeconds, 30);
      expect(feedback.stepCompleteCalls, 1);

      // Crash Recovery state Local တွင် သိမ်းဆည်းထားကြောင်း စစ်ဆေးခြင်း (NFR-3.3)
      final savedState = await storage.loadActiveTimerState();
      expect(savedState, isNotNull);
      expect(savedState!.stepIndex, 1);

      await bloc.close();
    });

    test('Restores interrupted timer state after app crash (NFR-3.3)', () async {
      var fakeNowMs = 1700000000000;
      final storage = await LocalStorageService.create();
      final feedback = _FakeTimerFeedbackDriver();

      final routine = RoutineModel(
        clientId: 'r_crash',
        name: 'Crash Recovery Routine',
        autoAdvance: false,
        createdAt: DateTime.utc(2026),
        updatedAt: DateTime.utc(2026),
        steps: const [
          RoutineStepModel(
            id: 's1',
            orderIndex: 0,
            productName: 'Step 1',
            category: ProductCategory.cleanser,
            durationSeconds: 60,
          ),
        ],
      );

      final saved = ActiveTimerStateModel(
        routineId: 'r_crash',
        routineName: 'Crash Recovery Routine',
        stepIndex: 0,
        targetEndTimestampMs: fakeNowMs + 40000,
        isPaused: false,
        autoAdvance: false,
      );
      // Crash ဖြစ်ပြီး ၁၅ စက္ကန့်အကြာ ပြန်ဖွင့်သည်
      fakeNowMs += 15000;

      final bloc = TimerBloc(storage, feedback: feedback, nowMsProvider: () => fakeNowMs);
      bloc.add(RestoreCrashTimerEvent(routine, saved));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(bloc.state.status, TimerStatus.running);
      expect(bloc.state.remainingSeconds, 25);
      await bloc.close();
    });
  });

  group('NFR-4.1 SecurityService, AES-256 SandboxFileService & NFR-5.2 ExportService', () {
    test('PIN hashing and verification rejects wrong PIN and accepts correct PIN', () async {
      final prefs = await SharedPreferences.getInstance();
      final security = SecurityService(prefs);
      await security.setPin('4829');

      expect(security.hasPinConfigured(), isTrue);
      expect(security.verifyPin('4829'), isTrue);
      expect(security.verifyPin('0000'), isFalse);
    });

    test('Encrypts and decrypts sandboxed photos with .nomedia and generates CSV & PDF', () async {
      final tempDir = await Directory.systemTemp.createTemp('beauty_routine_test_');
      try {
        final prefs = await SharedPreferences.getInstance();
        final fileService = SandboxFileService(
          documentsDirProvider: () async => tempDir,
          prefs: prefs,
        );

        final plainBytes = Uint8List.fromList([10, 20, 30, 40, 50, 99, 120]);
        final relPath = await fileService.saveEncryptedPhoto(plainBytes, fileName: 'test.enc');
        expect(relPath, 'private_photos/test.enc');

        final nomedia = File('${tempDir.path}${Platform.pathSeparator}private_photos${Platform.pathSeparator}.nomedia');
        expect(await nomedia.exists(), isTrue);

        // Disk ပေါ်တွင် Plaintext မဟုတ်ဘဲ Encrypt လုပ်ထားကြောင်း စစ်ဆေးခြင်း
        final rawOnDisk = await File('${tempDir.path}${Platform.pathSeparator}private_photos${Platform.pathSeparator}test.enc').readAsBytes();
        expect(rawOnDisk, isNot(equals(plainBytes)));

        final decrypted = await fileService.readDecryptedPhoto(relPath);
        expect(decrypted, equals(plainBytes));

        // CSV & PDF Export စစ်ဆေးခြင်း (NFR-5.2)
        final exporter = ExportService(fileService);
        final logs = [
          CompletionLogModel(
            clientId: 'l1',
            routineId: 'r1',
            routineName: 'Morning Routine',
            completedAt: DateTime.utc(2026, 6, 15, 8, 0),
            totalDurationSeconds: 180,
            productsUsed: const ['Cleanser', 'Sunscreen'],
            skinConditionEmoji: '✨',
            notes: 'Feeling hydrated',
            updatedAt: DateTime.utc(2026, 6, 15, 8, 0),
          ),
        ];
        final products = [
          ProductModel(
            clientId: 'p1',
            brand: 'CeraVe',
            name: 'Moisturizing Cream',
            openedDate: DateTime.utc(2026, 1, 1),
            paoMonths: 12,
            createdAt: DateTime.utc(2026, 1, 1),
            updatedAt: DateTime.utc(2026, 1, 1),
          ),
        ];

        final csvFile = await exporter.exportToCsv(logs: logs, products: products);
        final csvContent = await csvFile.readAsString();
        expect(csvContent, contains('Morning Routine'));
        expect(csvContent, contains('CeraVe'));

        final pdfFile = await exporter.exportToPdf(logs: logs, products: products);
        final pdfBytes = await pdfFile.readAsBytes();
        expect(pdfBytes.length, greaterThan(200));
      } finally {
        await tempDir.delete(recursive: true);
      }
    });
  });

  group('RoutineBloc & ShelfBloc Integration', () {
    test('RoutineBloc loads starter templates and ShelfBloc tracks products', () async {
      final storage = await LocalStorageService.create();
      final routineBloc = RoutineBloc(RoutineRepository(storage));
      routineBloc.add(const LoadRoutinesEvent());
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(routineBloc.state.routines.length, 3);

      final shelfBloc = ShelfBloc(ProductRepository(storage));
      shelfBloc.add(
        SaveProductEvent(
          ProductModel(
            clientId: 'prod1',
            brand: 'La Roche-Posay',
            name: 'Anthelios UV',
            category: ProductCategory.sunscreen,
            paoMonths: 12,
            createdAt: DateTime.utc(2026),
            updatedAt: DateTime.utc(2026),
          ),
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(shelfBloc.state.products.length, 1);

      await routineBloc.close();
      await shelfBloc.close();
    });
  });
}
