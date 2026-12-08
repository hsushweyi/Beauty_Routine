import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../constants/app_colors.dart';
import '../../logic/log_bloc.dart';
import '../../logic/routine_bloc.dart';
import '../../logic/settings_cubit.dart';
import '../../logic/shelf_bloc.dart';
import '../../services/security_service.dart';

/// Settings Screen matching the Figma design:
/// Appearance, Time Alerts, Security & Privacy, and Optional Cloud Sync.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _pickTime(
    BuildContext context, {
    required String? initialHhMm,
    required Future<void> Function(String) onPicked,
  }) async {
    final parts = (initialHhMm ?? '08:00').split(':');
    final initial = TimeOfDay(
      hour: int.tryParse(parts.first) ?? 8,
      minute: parts.length > 1 ? (int.tryParse(parts[1]) ?? 0) : 0,
    );
    final chosen = await showTimePicker(context: context, initialTime: initial);
    if (chosen == null) return;
    final formatted =
        '${chosen.hour.toString().padLeft(2, '0')}:${chosen.minute.toString().padLeft(2, '0')}';
    await onPicked(formatted);
  }

  Future<void> _setupPin(BuildContext context) async {
    final pinCtrl = TextEditingController();
    final saved = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.sheetSurface(ctx),
        title: Text(
          'Set 4-digit PIN',
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary(ctx),
          ),
        ),
        content: TextField(
          controller: pinCtrl,
          keyboardType: TextInputType.number,
          maxLength: 4,
          obscureText: true,
          decoration: const InputDecoration(
            labelText: 'PIN (e.g. 1234)',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, pinCtrl.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    pinCtrl.dispose();
    if (saved == null || !RegExp(r'^\d{4}$').hasMatch(saved)) return;
    if (!context.mounted) return;
    await context.read<SecurityService>().setPin(saved);
    if (!context.mounted) return;
    final cubit = context.read<SettingsCubit>();
    await cubit
        .updateSettings(cubit.state.settings.copyWith(appLockEnabled: true));
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: BlocBuilder<SettingsCubit, SettingsState>(
        builder: (context, state) {
          final s = state.settings;
          final cubit = context.read<SettingsCubit>();
          final primary = AppColors.primaryOlive(context);

          return ListView(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 30),
            children: [
              Text(
                'Settings',
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary(context),
                ),
              ),
              const SizedBox(height: 22),

              _sectionTitle(context, 'Appearance'),
              _switchRow(
                context,
                title: 'Enable dark mode',
                subtitle: 'Dark theme for eye comfort at night',
                value: s.isDarkMode,
                onChanged: cubit.toggleDarkMode,
              ),
              _divider(context),

              _sectionTitle(context, 'Time Alerts'),
              _switchRow(
                context,
                title: 'Sound Alert',
                value: s.soundEnabled,
                onChanged: (v) =>
                    cubit.updateSettings(s.copyWith(soundEnabled: v)),
              ),
              _switchRow(
                context,
                title: 'Voice Prompt',
                value: s.ttsEnabled,
                onChanged: (v) =>
                    cubit.updateSettings(s.copyWith(ttsEnabled: v)),
              ),
              _switchRow(
                context,
                title: 'Vibration',
                value: s.vibrationEnabled,
                onChanged: (v) =>
                    cubit.updateSettings(s.copyWith(vibrationEnabled: v)),
              ),
              const SizedBox(height: 4),
              _reminderRow(
                context,
                title: 'Morning Reminder',
                value: s.morningReminderTime,
                icon: Icons.wb_sunny_outlined,
                onTap: () => _pickTime(
                  context,
                  initialHhMm: s.morningReminderTime,
                  onPicked: cubit.setMorningReminder,
                ),
              ),
              _reminderRow(
                context,
                title: 'Night Reminder',
                value: s.nightReminderTime,
                icon: Icons.nightlight_round,
                onTap: () => _pickTime(
                  context,
                  initialHhMm: s.nightReminderTime,
                  onPicked: cubit.setNightReminder,
                ),
              ),
              _divider(context),

              _sectionTitle(context, 'Security & Privacy'),
              _switchRow(
                context,
                title: '4-digit PIN App Lock',
                subtitle: s.appLockEnabled ? 'Enabled' : 'Disabled',
                value: s.appLockEnabled,
                onChanged: (v) async {
                  if (v) {
                    await _setupPin(context);
                  } else {
                    await cubit
                        .updateSettings(s.copyWith(appLockEnabled: false));
                  }
                },
              ),
              _switchRow(
                context,
                title: 'Biometric Unlock (Fingerprint / FaceID)',
                subtitle: s.biometricEnabled ? 'Enabled' : 'Disabled',
                value: s.biometricEnabled,
                onChanged: (v) async {
                  await cubit.updateSettings(s.copyWith(biometricEnabled: v));
                },
              ),
              _divider(context),

              _sectionTitle(context, 'Optional Cloud Sync'),
              _switchRow(
                context,
                title: 'Enable Cloud Sync',
                subtitle: s.cloudSyncEnabled
                    ? (s.lastSyncedAt != null
                        ? 'Last sync: ${s.lastSyncedAt!.toLocal()}'
                        : 'Ready to sync with your account')
                    : 'Work 100% locally with Offline-First mode',
                value: s.cloudSyncEnabled,
                onChanged: (v) =>
                    cubit.updateSettings(s.copyWith(cloudSyncEnabled: v)),
              ),
              if (s.cloudSyncEnabled) ...[
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: OutlinedButton.icon(
                    onPressed: state.isSyncing
                        ? null
                        : () async {
                            final ok = await cubit.triggerCloudSync();
                            if (ok && context.mounted) {
                              context
                                  .read<RoutineBloc>()
                                  .add(const LoadRoutinesEvent());
                              context
                                  .read<ShelfBloc>()
                                  .add(const LoadProductsEvent());
                              context
                                  .read<LogBloc>()
                                  .add(const LoadLogsEvent());
                            }
                          },
                    icon: state.isSyncing
                        ? SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: primary,
                            ),
                          )
                        : const Icon(Icons.sync, size: 19),
                    label: Text(
                      state.isSyncing ? 'Syncing...' : 'Sync Now',
                      style: const TextStyle(fontSize: 14),
                    ),
                  ),
                ),
                if (state.syncMessage != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    state.syncMessage!,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textSecondary(context),
                    ),
                  ),
                ],
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _sectionTitle(BuildContext context, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary(context),
        ),
      ),
    );
  }

  Widget _switchRow(
    BuildContext context, {
    required String title,
    String? subtitle,
    required bool value,
    required Future<void> Function(bool) onChanged,
  }) {
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      visualDensity: VisualDensity.compact,
      title: Text(
        title,
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w500,
          color: AppColors.textPrimary(context),
        ),
      ),
      subtitle: subtitle == null
          ? null
          : Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                subtitle,
                style: TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textSecondary(context),
                ),
              ),
            ),
      value: value,
      onChanged: (v) {
        onChanged(v);
      },
    );
  }

  Widget _reminderRow(
    BuildContext context, {
    required String title,
    required String? value,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 2),
        child: Row(
          children: [
            Icon(icon, size: 19, color: AppColors.textSecondary(context)),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textPrimary(context),
                ),
              ),
            ),
            Text(
              value ?? 'Off',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: value == null
                    ? AppColors.textSecondary(context)
                    : AppColors.alarmOrange,
              ),
            ),
            const SizedBox(width: 6),
            Icon(
              Icons.chevron_right,
              size: 19,
              color: AppColors.textSecondary(context),
            ),
          ],
        ),
      ),
    );
  }

  Widget _divider(BuildContext context) {
    return Divider(
      height: 24,
      color: AppColors.outlineOlive(context).withValues(alpha: 0.35),
    );
  }
}
