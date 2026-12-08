import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:skincare_routine_app/logic/progress_bloc.dart';
import 'package:skincare_routine_app/logic/routine_bloc.dart';
import 'package:skincare_routine_app/logic/settings_cubit.dart';
import 'package:skincare_routine_app/logic/shelf_bloc.dart';
import 'package:skincare_routine_app/logic/timer_bloc.dart';
import 'package:skincare_routine_app/models/app_settings_model.dart';
import 'package:skincare_routine_app/models/completion_log_model.dart';
import 'package:skincare_routine_app/models/product_model.dart';
import 'package:skincare_routine_app/models/routine_model.dart';
import 'package:skincare_routine_app/repositories/log_repository.dart';
import 'package:skincare_routine_app/repositories/product_repository.dart';
import 'package:skincare_routine_app/repositories/routine_repository.dart';
import 'package:skincare_routine_app/repositories/sync_repository.dart';
import 'package:skincare_routine_app/services/api_sync_service.dart';
import 'package:skincare_routine_app/services/export_service.dart';
import 'package:skincare_routine_app/services/local_storage_service.dart';
import 'package:skincare_routine_app/services/notification_service.dart';
import 'package:skincare_routine_app/services/sandbox_file_service.dart';
import 'package:skincare_routine_app/services/security_service.dart';
import 'package:skincare_routine_app/services/sync_api_service.dart';
import 'package:skincare_routine_app/services/timer_engine_service.dart';

class FakeTimerFeedback implements TimerFeedbackDriver {
  bool wakeLockActive = false;
  int stepNotifications = 0;
  int routineNotifications = 0;
  final List<String> spokenInstructions = [];

  @override
  Future<void> setWakeLock(bool enabled) async {
    wakeLockActive = enabled;
  }

  @override
  Future<void> notifyStepComplete({
    required String stepName,
    required bool soundEnabled,
    required bool ttsEnabled,
    required bool vibrationEnabled,
  }) async {
    stepNotifications += 1;
  }

  @override
  Future<void> notifyRoutineComplete({
    required String routineName,
    required bool soundEnabled,
    required bool ttsEnabled,
    required bool vibrationEnabled,
  }) async {
    routineNotifications += 1;
  }

  @override
  Future<void> speakStepInstruction(String text, {required bool ttsEnabled}) async {
    spokenInstructions.add(text);
  }
}

Future<void> settle([int milliseconds = 50]) =>
    Future<void>.delayed(Duration(milliseconds: milliseconds));

void main() {
  late SharedPreferences prefs;
  late Directory tempDir;
  late LocalStorageService storage;
  late SandboxFileService fileService;
  late SecurityService security;
  late FakeTimerFeedback feedback;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    storage = LocalStorageService(prefs);
    await storage.ensureSchemaVersion();
    tempDir = await Directory.systemTemp.createTemp('beauty_bloc_test_');
    fileService = SandboxFileService(
      documentsDirProvider: () async => tempDir,
      prefs: prefs,
    );
    security = SecurityService(prefs);
    feedback = FakeTimerFeedback();
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('RoutineBloc (FR-1.1, FR-1.3, FR-1.4)', () {
    test('seeds starter templates, saves, flags conflicts, deletes, and restores', () async {
      final bloc = RoutineBloc(RoutineRepository(storage));

      bloc.add(const LoadRoutinesEvent());
      await settle();
      expect(bloc.state.routines, hasLength(3));
      expect(bloc.state.conflictsByRoutineId['template_morning_basic'], isEmpty);

      bloc.add(
        SaveRoutineEvent(
          RoutineModel(
            clientId: 'r_custom',
            name: 'Custom Exfoliation',
            routineType: RoutineType.exfoliation,
            steps: const [
              RoutineStepModel(
                id: 'cs1',
                orderIndex: 0,
                productName: 'AHA Peel',
                category: ProductCategory.serum,
                durationSeconds: 30,
                activeIngredients: ['Glycolic Acid'],
              ),
              RoutineStepModel(
                id: 'cs2',
                orderIndex: 1,
                productName: 'Retinol Cream',
                category: ProductCategory.moisturizer,
                durationSeconds: 45,
                activeIngredients: ['Retinol'],
              ),
            ],
            createdAt: DateTime.utc(2026, 6, 15),
            updatedAt: DateTime.utc(2026, 6, 15),
          ),
        ),
      );
      await settle();
      expect(bloc.state.routines, hasLength(4));
      expect(bloc.state.conflictsByRoutineId['r_custom'], hasLength(1));

      bloc.add(const DeleteRoutineEvent('r_custom'));
      await settle();
      expect(bloc.state.routines, hasLength(3));
      expect(bloc.state.routines.any((r) => r.clientId == 'r_custom'), isFalse);

      bloc.add(const RestoreStarterTemplatesEvent());
      await settle();
      expect(bloc.state.routines, hasLength(3));

      await bloc.close();
    });
  });

  group('TimerBloc (FR-2.1..2.4, NFR-1.2, NFR-3.3)', () {
    final sampleRoutine = RoutineModel(
      clientId: 'r_timer',
      name: 'Test Night Routine',
      autoAdvance: true,
      createdAt: DateTime.utc(2026, 6, 15),
      updatedAt: DateTime.utc(2026, 6, 15),
      steps: const [
        RoutineStepModel(
          id: 's1',
          orderIndex: 0,
          productName: 'Cleanser',
          category: ProductCategory.cleanser,
          durationSeconds: 30,
        ),
        RoutineStepModel(
          id: 's2',
          orderIndex: 1,
          productName: 'Serum',
          category: ProductCategory.serum,
          durationSeconds: 45,
        ),
      ],
    );

    test('supports Pause, Resume, +30s, Skip, Manual Advance, and Crash Recovery', () async {
      var fakeNow = 1700000000000;
      final bloc = TimerBloc(
        storage,
        feedback: feedback,
        nowMsProvider: () => fakeNow,
      );

      bloc.add(StartRoutineTimerEvent(sampleRoutine));
      await settle();
      expect(bloc.state.status, TimerStatus.running);
      expect(bloc.state.remainingSeconds, 30);
      expect(feedback.wakeLockActive, isTrue);

      bloc.add(const AddExtraTimeEvent(30));
      await settle();
      expect(bloc.state.remainingSeconds, 60);

      // Simulate 20s sleep/background jump -> timestamp engine updates to 40s
      fakeNow += 20000;
      bloc.add(const SyncWithClockEvent());
      await settle();
      expect(bloc.state.remainingSeconds, 40);

      // Pause & Resume
      bloc.add(const PauseTimerEvent());
      await settle();
      expect(bloc.state.status, TimerStatus.paused);
      expect(feedback.wakeLockActive, isFalse);

      bloc.add(const ToggleAutoAdvanceEvent(false)); // switch to Manual Advance
      bloc.add(const AddExtraTimeEvent(15));
      await settle();
      expect(bloc.state.autoAdvance, isFalse);
      expect(bloc.state.status, TimerStatus.paused);
      expect(bloc.state.remainingSeconds, 55);

      bloc.add(const ResumeTimerEvent());
      await settle();
      expect(bloc.state.status, TimerStatus.running);
      expect(bloc.state.autoAdvance, isFalse);

      // Simulate step 1 finishing while Manual Advance is active
      fakeNow += 60000;
      bloc.add(const SyncWithClockEvent());
      await settle();
      expect(bloc.state.status, TimerStatus.awaitingManualNext);
      expect(feedback.stepNotifications, 1);

      // Confirm manual advance -> starts step 2
      bloc.add(const ManualAdvanceNextEvent());
      await settle();
      expect(bloc.state.status, TimerStatus.running);
      expect(bloc.state.currentStepIndex, 1);
      expect(bloc.state.remainingSeconds, 45);

      // Simulate app restart -> Crash Recovery finds saved snapshot & restores
      await bloc.close();
      final saved = await storage.loadActiveTimerState();
      expect(saved, isNotNull);
      expect(saved!.stepIndex, 1);

      final recoveredBloc = TimerBloc(
        storage,
        feedback: feedback,
        nowMsProvider: () => fakeNow,
      );
      recoveredBloc.add(RestoreCrashTimerEvent(sampleRoutine, saved));
      await settle();
      expect(recoveredBloc.state.status, TimerStatus.running);
      expect(recoveredBloc.state.currentStepIndex, 1);

      // Skip final step -> TimerStatus.completed
      recoveredBloc.add(const SkipStepEvent());
      await settle();
      expect(recoveredBloc.state.status, TimerStatus.completed);
      expect(feedback.routineNotifications, 1);

      recoveredBloc.add(const CancelTimerEvent());
      await settle();
      expect(recoveredBloc.state.status, TimerStatus.idle);
      expect(await storage.loadActiveTimerState(), isNull);
      await recoveredBloc.close();
    });

    test('discards crash recovery cleanly when user cancels', () async {
      final bloc = TimerBloc(
        storage,
        feedback: feedback,
        nowMsProvider: () => 1700000000000,
      );
      bloc.add(StartRoutineTimerEvent(sampleRoutine));
      await settle();
      await bloc.close();

      expect(await storage.loadActiveTimerState(), isNotNull);

      final second = TimerBloc(
        storage,
        feedback: feedback,
        nowMsProvider: () => 1700000000000,
      );
      second.add(const CancelTimerEvent());
      await settle();
      expect(second.state.status, TimerStatus.idle);
      expect(await storage.loadActiveTimerState(), isNull);
      await second.close();
    });
  });

  group('ShelfBloc & ProgressBloc & SettingsCubit', () {
    test('ShelfBloc saves, loads, flags expiry, and deletes products', () async {
      final bloc = ShelfBloc(ProductRepository(storage));
      bloc.add(
        SaveProductEvent(
          ProductModel(
            clientId: 'p_exp',
            brand: 'TestBrand',
            name: 'Old Serum',
            openedDate: DateTime.utc(2020, 1, 1),
            paoMonths: 6,
            createdAt: DateTime.utc(2020, 1, 1),
            updatedAt: DateTime.utc(2020, 1, 1),
          ),
        ),
      );
      await settle();
      expect(bloc.state.products, hasLength(1));
      expect(bloc.state.expiringOrExpiredProducts, hasLength(1));
      expect(bloc.state.products.first.expiryStatus(), ExpiryStatus.expired);

      bloc.add(const LoadProductsEvent());
      await settle();
      expect(bloc.state.products, hasLength(1));

      bloc.add(const DeleteProductEvent('p_exp'));
      await settle();
      expect(bloc.state.products, isEmpty);
      await bloc.close();
    });

    test('ProgressBloc saves logs with encrypted photo and deletes logs', () async {
      final logRepo = LogRepository(storage, fileService);
      final exportSvc = ExportService(fileService);
      final bloc = ProgressBloc(logRepo, exportSvc);

      final savedFuture = bloc.stream.firstWhere((s) => s.logs.isNotEmpty);
      bloc.add(
        SaveCompletionLogEvent(
          log: CompletionLogModel(
            clientId: 'log_1',
            routineId: 'r1',
            routineName: 'Morning',
            completedAt: DateTime.utc(2026, 6, 15),
            totalDurationSeconds: 180,
            skinConditionEmoji: '✨',
            notes: 'Glowing',
            updatedAt: DateTime.utc(2026, 6, 15),
          ),
          plainPhotoBytes: Uint8List.fromList([1, 2, 3, 4, 5]),
        ),
      );
      await savedFuture;
      expect(bloc.state.logs, hasLength(1));
      expect(bloc.state.photoLogs, hasLength(1));
      expect(bloc.state.photoLogs.first.photoRelativePath, isNotNull);

      final deletedFuture = bloc.stream.firstWhere((s) => s.logs.isEmpty);
      bloc.add(const ClearExportMessageEvent());
      bloc.add(const DeleteCompletionLogEvent('log_1'));
      await deletedFuture;
      expect(bloc.state.logs, isEmpty);
      await bloc.close();
    });

    test('SettingsCubit persists theme/feedback settings and SecurityService verifies PIN', () async {
      final syncRepo = SyncRepository(storage, ApiSyncService());
      final cubit = SettingsCubit(
        storage,
        NotificationService(),
        syncRepository: syncRepo,
      );
      await cubit.loadSettings();

      await cubit.toggleDarkMode(true);
      await cubit.updateSettings(
        cubit.state.settings.copyWith(
          soundEnabled: false,
          ttsEnabled: false,
          vibrationEnabled: false,
          biometricEnabled: true,
          cloudSyncEnabled: true,
          serverBaseUrl: 'https://example.local',
        ),
      );
      expect(cubit.state.settings.isDarkMode, isTrue);
      expect(cubit.state.settings.cloudSyncEnabled, isTrue);
      expect(cubit.state.settings.soundEnabled, isFalse);

      final reloaded = await storage.loadSettings();
      expect(reloaded.isDarkMode, isTrue);
      expect(reloaded.serverBaseUrl, 'https://example.local');

      final parsedSettings =
          AppSettingsModel.fromJson(cubit.state.settings.toJson());
      expect(parsedSettings.serverBaseUrl, 'https://example.local');
      expect(parsedSettings.ttsEnabled, isFalse);

      // NFR-4.1: PIN is hashed and verified through SecurityService
      await security.setPin('1234');
      expect(security.hasPinConfigured(), isTrue);
      expect(security.verifyPin('0000'), isFalse);
      expect(security.verifyPin('1234'), isTrue);
      await security.setPin('4321');
      expect(security.verifyPin('1234'), isFalse);
      expect(security.verifyPin('4321'), isTrue);

      final syncPayload = SyncPayload.fromJson({
        'synced_at': '2026-06-15T10:00:00Z',
        'routines': [],
        'products': [],
        'logs': [],
        'streak_summary': {
          'current_streak': 2,
          'longest_streak': 4,
          'total_completions': 6,
        },
      });
      expect(syncPayload.streakSummary.currentStreak, 2);
      await cubit.close();
    });
  });
}
