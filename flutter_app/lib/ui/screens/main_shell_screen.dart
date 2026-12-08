import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../logic/progress_bloc.dart';
import '../../logic/settings_cubit.dart';
import '../../logic/shelf_bloc.dart';
import '../../models/active_timer_state_model.dart';
import '../../repositories/log_repository.dart';
import '../../services/export_service.dart';
import '../../services/local_storage_service.dart';
import '../../services/notification_service.dart';
import '../../services/security_service.dart';
import '../widgets/botanical_widgets.dart';
import 'app_lock_screen.dart';
import 'home_dashboard_screen.dart';
import 'progress_and_shelf_screen.dart';
import 'settings_screen.dart';

/// Main Navigation Shell (Home, Progress, Products, Settings) with
/// App Lock Gate and Crash Recovery handling.
class MainShellScreen extends StatefulWidget {
  final NotificationService notificationService;
  final ActiveTimerStateModel? initialRecoveryState;

  const MainShellScreen({
    super.key,
    required this.notificationService,
    this.initialRecoveryState,
  });

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen> {
  int _selectedIndex = 0;
  bool _unlocked = false;
  ActiveTimerStateModel? _pendingRecovery;

  @override
  void initState() {
    super.initState();
    _pendingRecovery = widget.initialRecoveryState;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<SettingsCubit>().triggerCloudSync();
      _loadPendingRecovery();
    });
  }

  /// NFR-3.3: App Crash Recovery အတွက် သိမ်းထားသော Active Timer State ကို ဖတ်သည်။
  Future<void> _loadPendingRecovery() async {
    final storage = context.read<LocalStorageService>();
    final pending = await storage.loadActiveTimerState();
    if (!mounted || pending == null) return;
    setState(() => _pendingRecovery = pending);
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsCubit>().state.settings;
    final securityService = context.read<SecurityService>();
    final needsLock = settings.appLockEnabled &&
        securityService.hasPinConfigured() &&
        !_unlocked;

    if (needsLock) {
      return AppLockScreen(
        securityService: securityService,
        biometricEnabled: settings.biometricEnabled,
        onUnlocked: () => setState(() => _unlocked = true),
      );
    }

    return BlocProvider(
      create: (context) => ProgressBloc(
        context.read<LogRepository>(),
        context.read<ExportService>(),
      )..add(const LoadProgressEvent()),
      child: Builder(
        builder: (context) {
          return Scaffold(
            body: IndexedStack(
              index: _selectedIndex,
              children: [
                HomeDashboardScreen(
                  pendingRecoveryState: _pendingRecovery,
                  onDismissRecovery: () => setState(() => _pendingRecovery = null),
                ),
                const ProgressScreen(),
                const ProductShelfScreen(),
                const SettingsScreen(),
              ],
            ),
            bottomNavigationBar: BotanicalBottomNavBar(
              selectedIndex: _selectedIndex,
              onTap: (idx) {
                setState(() => _selectedIndex = idx);
                if (idx == 1) {
                  context.read<ProgressBloc>().add(const LoadProgressEvent());
                } else if (idx == 2) {
                  context.read<ShelfBloc>().add(const LoadProductsEvent());
                }
              },
            ),
          );
        },
      ),
    );
  }
}
