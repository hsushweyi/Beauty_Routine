import 'package:equatable/equatable.dart';
import '../constants/ingredient_rules.dart';

/// FR-1.3: Active Ingredients ဓာတ်မတည့်မှု သတိပေးချက် Result Model ဖြစ်သည်။
class ConflictAlertModel extends Equatable {
  final String ingredientA;
  final String ingredientB;
  final String stepAName;
  final String stepBName;
  final ConflictSeverity severity;
  final String titleMy;
  final String explanationMy;
  final String recommendationMy;

  const ConflictAlertModel({
    required this.ingredientA,
    required this.ingredientB,
    required this.stepAName,
    required this.stepBName,
    required this.severity,
    required this.titleMy,
    required this.explanationMy,
    required this.recommendationMy,
  });

  @override
  List<Object?> get props => [
        ingredientA,
        ingredientB,
        stepAName,
        stepBName,
        severity,
        titleMy,
        explanationMy,
        recommendationMy,
      ];
}

/// အသုံးပြုသူ၏ App Settings Model (Theme, Cloud Sync, Reminders, Privacy Lock, Audio/TTS)။
class AppSettingsModel extends Equatable {
  final bool isDarkMode;
  final bool cloudSyncEnabled;
  final String serverBaseUrl;
  final DateTime? lastSyncedAt;
  final bool soundEnabled;
  final bool ttsEnabled;
  final bool vibrationEnabled;
  final bool appLockEnabled;
  final bool biometricEnabled;
  final String? morningReminderTime; // "07:30"
  final String? nightReminderTime; // "21:30"

  const AppSettingsModel({
    this.isDarkMode = false,
    this.cloudSyncEnabled = false,
    this.serverBaseUrl = 'http://10.0.2.2:8000',
    this.lastSyncedAt,
    this.soundEnabled = true,
    this.ttsEnabled = true,
    this.vibrationEnabled = true,
    this.appLockEnabled = false,
    this.biometricEnabled = false,
    this.morningReminderTime = '07:30',
    this.nightReminderTime = '21:30',
  });

  AppSettingsModel copyWith({
    bool? isDarkMode,
    bool? cloudSyncEnabled,
    String? serverBaseUrl,
    DateTime? lastSyncedAt,
    bool? soundEnabled,
    bool? ttsEnabled,
    bool? vibrationEnabled,
    bool? appLockEnabled,
    bool? biometricEnabled,
    String? morningReminderTime,
    bool clearMorningReminder = false,
    String? nightReminderTime,
    bool clearNightReminder = false,
  }) {
    return AppSettingsModel(
      isDarkMode: isDarkMode ?? this.isDarkMode,
      cloudSyncEnabled: cloudSyncEnabled ?? this.cloudSyncEnabled,
      serverBaseUrl: serverBaseUrl ?? this.serverBaseUrl,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      soundEnabled: soundEnabled ?? this.soundEnabled,
      ttsEnabled: ttsEnabled ?? this.ttsEnabled,
      vibrationEnabled: vibrationEnabled ?? this.vibrationEnabled,
      appLockEnabled: appLockEnabled ?? this.appLockEnabled,
      biometricEnabled: biometricEnabled ?? this.biometricEnabled,
      morningReminderTime: clearMorningReminder
          ? null
          : (morningReminderTime ?? this.morningReminderTime),
      nightReminderTime: clearNightReminder
          ? null
          : (nightReminderTime ?? this.nightReminderTime),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'is_dark_mode': isDarkMode,
      'cloud_sync_enabled': cloudSyncEnabled,
      'server_base_url': serverBaseUrl,
      'last_synced_at': lastSyncedAt?.toUtc().toIso8601String(),
      'sound_enabled': soundEnabled,
      'tts_enabled': ttsEnabled,
      'vibration_enabled': vibrationEnabled,
      'app_lock_enabled': appLockEnabled,
      'biometric_enabled': biometricEnabled,
      'morning_reminder_time': morningReminderTime,
      'night_reminder_time': nightReminderTime,
    };
  }

  factory AppSettingsModel.fromJson(Map<String, dynamic> json) {
    return AppSettingsModel(
      isDarkMode: json['is_dark_mode'] as bool? ?? false,
      cloudSyncEnabled: json['cloud_sync_enabled'] as bool? ?? false,
      serverBaseUrl: json['server_base_url'] as String? ?? 'http://10.0.2.2:8000',
      lastSyncedAt: json['last_synced_at'] != null
          ? DateTime.tryParse(json['last_synced_at'] as String)?.toUtc()
          : null,
      soundEnabled: json['sound_enabled'] as bool? ?? true,
      ttsEnabled: json['tts_enabled'] as bool? ?? true,
      vibrationEnabled: json['vibration_enabled'] as bool? ?? true,
      appLockEnabled: json['app_lock_enabled'] as bool? ?? false,
      biometricEnabled: json['biometric_enabled'] as bool? ?? false,
      morningReminderTime: json['morning_reminder_time'] as String? ?? '07:30',
      nightReminderTime: json['night_reminder_time'] as String? ?? '21:30',
    );
  }

  @override
  List<Object?> get props => [
        isDarkMode,
        cloudSyncEnabled,
        serverBaseUrl,
        lastSyncedAt,
        soundEnabled,
        ttsEnabled,
        vibrationEnabled,
        appLockEnabled,
        biometricEnabled,
        morningReminderTime,
        nightReminderTime,
      ];
}
