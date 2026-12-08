import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../models/app_settings_model.dart';
import '../repositories/sync_repository.dart';
import '../services/local_storage_service.dart';
import '../services/notification_service.dart';

/// App Settings State ဖြစ်သည်။
class SettingsState extends Equatable {
  final AppSettingsModel settings;
  final bool isSyncing;
  final String? syncMessage;

  const SettingsState({
    required this.settings,
    this.isSyncing = false,
    this.syncMessage,
  });

  SettingsState copyWith({
    AppSettingsModel? settings,
    bool? isSyncing,
    String? syncMessage,
    bool clearSyncMessage = false,
  }) {
    return SettingsState(
      settings: settings ?? this.settings,
      isSyncing: isSyncing ?? this.isSyncing,
      syncMessage: clearSyncMessage ? null : (syncMessage ?? this.syncMessage),
    );
  }

  @override
  List<Object?> get props => [settings, isSyncing, syncMessage];
}

/// Theme, Audio/TTS/Vibration, Notifications, App Lock နှင့် Optional Cloud Sync Cubit ဖြစ်သည်။
class SettingsCubit extends Cubit<SettingsState> {
  final LocalStorageService _storage;
  final NotificationService _notifications;
  final SyncRepository? _syncRepository;

  SettingsCubit(
    this._storage,
    this._notifications, {
    SyncRepository? syncRepository,
  })  : _syncRepository = syncRepository,
        super(const SettingsState(settings: AppSettingsModel()));

  Future<void> loadSettings() async {
    final loaded = await _storage.loadSettings();
    emit(state.copyWith(settings: loaded));
  }

  Future<void> updateSettings(AppSettingsModel updated) async {
    await _storage.saveSettings(updated);
    emit(state.copyWith(settings: updated));
  }

  Future<void> toggleDarkMode(bool isDark) =>
      updateSettings(state.settings.copyWith(isDarkMode: isDark));

  Future<void> setMorningReminder(String? hhMm) async {
    final updated = hhMm == null
        ? state.settings.copyWith(clearMorningReminder: true)
        : state.settings.copyWith(morningReminderTime: hhMm);
    await updateSettings(updated);

    if (hhMm != null) {
      await _notifications.scheduleDailyRoutineReminder(
        id: NotificationService.morningReminderId,
        timeHhMm: hhMm,
        title: 'မနက်ပိုင်း Skincare Routine အချိန်',
        body: 'မနက်ပိုင်း အသားအရေ ထိန်းသိမ်းမှု စတင်ရန် အချိန်ရောက်ပါပြီ ☀️',
      );
    } else {
      await _notifications.cancelReminder(NotificationService.morningReminderId);
    }
  }

  Future<void> setNightReminder(String? hhMm) async {
    final updated = hhMm == null
        ? state.settings.copyWith(clearNightReminder: true)
        : state.settings.copyWith(nightReminderTime: hhMm);
    await updateSettings(updated);

    if (hhMm != null) {
      await _notifications.scheduleDailyRoutineReminder(
        id: NotificationService.nightReminderId,
        timeHhMm: hhMm,
        title: 'ညပိုင်း Skincare Routine အချိန်',
        body: 'အိပ်ရာမဝင်မီ ညပိုင်း Skincare Routine လုပ်ဆောင်လိုက်ပါ 🌙',
      );
    } else {
      await _notifications.cancelReminder(NotificationService.nightReminderId);
    }
  }

  /// FR-5.2: 15m / 30m / 1h Smart Snooze ပြုလုပ်ခြင်း။
  Future<void> snoozeReminder(Duration duration) async {
    await _notifications.scheduleSnooze(duration);
  }

  /// NFR-3.2: Optional Cloud Sync (Last-Write-Wins) ကို လုပ်ဆောင်သည်။
  Future<bool> triggerCloudSync() async {
    if (_syncRepository == null || !state.settings.cloudSyncEnabled) {
      return false;
    }
    emit(state.copyWith(isSyncing: true, clearSyncMessage: true));
    try {
      final syncedAt = await _syncRepository.synchronize();
      final refreshed = await _storage.loadSettings();
      emit(
        state.copyWith(
          settings: refreshed.copyWith(lastSyncedAt: syncedAt),
          isSyncing: false,
          syncMessage: 'Cloud Sync အောင်မြင်စွာ ပြီးစီးပါပြီ။',
        ),
      );
      return true;
    } catch (e) {
      emit(
        state.copyWith(
          isSyncing: false,
          syncMessage: 'Sync မအောင်မြင်ပါ (Offline အဖြစ် ဆက်လက်သုံးနိုင်ပါသည်)။',
        ),
      );
      return false;
    }
  }
}
