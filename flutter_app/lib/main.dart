import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'constants/app_theme.dart';
import 'logic/log_bloc.dart';
import 'logic/routine_bloc.dart';
import 'logic/settings_cubit.dart';
import 'logic/shelf_bloc.dart';
import 'logic/timer_bloc.dart';
import 'models/active_timer_state_model.dart';
import 'repositories/log_repository.dart';
import 'repositories/product_repository.dart';
import 'repositories/routine_repository.dart';
import 'repositories/sync_repository.dart';
import 'services/api_sync_service.dart';
import 'services/export_service.dart';
import 'services/local_storage_service.dart';
import 'services/notification_service.dart';
import 'services/sandbox_file_service.dart';
import 'services/security_service.dart';
import 'ui/screens/main_shell_screen.dart';

/// Skincare Routine Timer & Logger Application Entry Point (SRS v1.2)
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // NFR-1.1: Cold Launch မြန်ဆန်စေရန် အခြေခံ Service များကို စတင်ပြင်ဆင်ခြင်း
  final prefs = await SharedPreferences.getInstance();
  final localStorage = LocalStorageService(prefs);
  await localStorage.ensureSchemaVersion();

  final fileService = SandboxFileService(prefs: prefs);
  final notificationService = NotificationService();
  final securityService = SecurityService(prefs);
  final exportService = ExportService(fileService);
  final apiSyncService = ApiSyncService();

  // NFR-3.3: Crash Recovery State ရှိ/မရှိ စစ်ဆေးခြင်း
  final pendingRecovery = await localStorage.loadActiveTimerState();

  runApp(
    SkincareRoutineApp(
      localStorage: localStorage,
      fileService: fileService,
      notificationService: notificationService,
      securityService: securityService,
      exportService: exportService,
      apiSyncService: apiSyncService,
      pendingRecovery: pendingRecovery,
    ),
  );
}

class SkincareRoutineApp extends StatelessWidget {
  final LocalStorageService localStorage;
  final SandboxFileService fileService;
  final NotificationService notificationService;
  final SecurityService securityService;
  final ExportService exportService;
  final ApiSyncService apiSyncService;
  final ActiveTimerStateModel? pendingRecovery;

  const SkincareRoutineApp({
    super.key,
    required this.localStorage,
    required this.fileService,
    required this.notificationService,
    required this.securityService,
    required this.exportService,
    required this.apiSyncService,
    this.pendingRecovery,
  });

  @override
  Widget build(BuildContext context) {
    final routineRepo = RoutineRepository(localStorage);
    final productRepo = ProductRepository(localStorage, notifications: notificationService);
    final logRepo = LogRepository(localStorage, fileService);
    final syncRepo = SyncRepository(localStorage, apiSyncService);

    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider.value(value: localStorage),
        RepositoryProvider.value(value: fileService),
        RepositoryProvider.value(value: notificationService),
        RepositoryProvider.value(value: securityService),
        RepositoryProvider.value(value: exportService),
        RepositoryProvider.value(value: routineRepo),
        RepositoryProvider.value(value: productRepo),
        RepositoryProvider.value(value: logRepo),
        RepositoryProvider.value(value: syncRepo),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider(
            create: (_) => SettingsCubit(
              localStorage,
              notificationService,
              syncRepository: syncRepo,
            )..loadSettings(),
          ),
          BlocProvider(
            create: (_) => RoutineBloc(routineRepo)..add(const LoadRoutinesEvent()),
          ),
          BlocProvider(
            create: (_) => ShelfBloc(productRepo)..add(const LoadProductsEvent()),
          ),
          BlocProvider(
            create: (_) => LogBloc(logRepo)..add(const LoadLogsEvent()),
          ),
          BlocProvider(
            create: (_) => TimerBloc(localStorage),
          ),
        ],
        child: BlocBuilder<SettingsCubit, SettingsState>(
          builder: (context, settingsState) {
            return MaterialApp(
              title: 'Skincare Routine Timer & Logger',
              debugShowCheckedModeBanner: false,
              theme: AppTheme.lightTheme,
              darkTheme: AppTheme.darkTheme,
              themeMode: settingsState.settings.isDarkMode ? ThemeMode.dark : ThemeMode.light,
              home: MainShellScreen(
                notificationService: notificationService,
                initialRecoveryState: pendingRecovery,
              ),
            );
          },
        ),
      ),
    );
  }
}
