import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../constants/app_colors.dart';
import '../../logic/log_bloc.dart';
import '../../logic/routine_bloc.dart';
import '../../logic/settings_cubit.dart';
import '../../logic/shelf_bloc.dart';
import '../../logic/timer_bloc.dart';
import '../../models/active_timer_state_model.dart';
import '../../models/routine_model.dart';
import '../widgets/botanical_widgets.dart';
import 'active_timer_screen.dart';
import 'routine_builder_screen.dart';

/// Home Dashboard matching the Figma design.
/// Hero banner, streak summary, routine quick-start cards with inline
/// snooze / edit / delete actions, crash recovery and expiry warnings.
class HomeDashboardScreen extends StatelessWidget {
  final ActiveTimerStateModel? pendingRecoveryState;
  final VoidCallback onDismissRecovery;

  const HomeDashboardScreen({
    super.key,
    required this.pendingRecoveryState,
    required this.onDismissRecovery,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: BlocBuilder<RoutineBloc, RoutineState>(
        builder: (context, routineState) {
          final routines = routineState.routines;
          return BlocBuilder<LogBloc, LogState>(
            builder: (context, logState) {
              final today = DateTime.now();
              final todayCount = logState.logs.where((l) {
                final d = l.completedAt.toLocal();
                return d.year == today.year &&
                    d.month == today.month &&
                    d.day == today.day;
              }).length;

              return BlocBuilder<ShelfBloc, ShelfState>(
                builder: (context, shelfState) {
                  final expiring = shelfState.expiringOrExpiredProducts;

                  return RefreshIndicator(
                    onRefresh: () async {
                      context
                          .read<RoutineBloc>()
                          .add(const LoadRoutinesEvent());
                      context.read<LogBloc>().add(const LoadLogsEvent());
                      context.read<ShelfBloc>().add(const LoadProductsEvent());
                    },
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                      children: [
                        if (pendingRecoveryState != null) ...[
                          _buildCrashRecoveryCard(
                              context, routines, pendingRecoveryState!),
                          const SizedBox(height: 14),
                        ],
                        const BotanicalHeroBanner(),
                        const SizedBox(height: 14),
                        _buildStreakCard(
                            context, logState, todayCount),
                        if (expiring.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          _buildExpiryAlertBanner(
                              context, expiring.length),
                        ],
                        const SizedBox(height: 22),
                        _buildSectionHeader(context),
                        const SizedBox(height: 10),
                        const Divider(height: 1),
                        const SizedBox(height: 14),
                        if (routineState.isLoading)
                          const Center(
                            child: Padding(
                              padding: EdgeInsets.all(24),
                              child: CircularProgressIndicator(),
                            ),
                          )
                        else if (routines.isEmpty)
                          _buildEmptyRoutines(context)
                        else
                          ...routines.map(
                            (r) => _buildRoutineCard(
                              context,
                              r,
                              routineState.conflictsByRoutineId[r.clientId] ??
                                  const [],
                            ),
                          ),
                      ],
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildSectionHeader(BuildContext context) {
    final primary = AppColors.primaryOlive(context);
    return Row(
      children: [
        Expanded(
          child: Text(
            'Your Skincare Routine',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary(context),
            ),
          ),
        ),
        IconButton(
          tooltip: 'Add routine',
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const RoutineBuilderScreen()),
            );
          },
          style: IconButton.styleFrom(
            backgroundColor: primary,
            foregroundColor:
                Theme.of(context).brightness == Brightness.dark
                    ? AppColors.darkOnPrimary
                    : Colors.white,
            minimumSize: const Size(48, 40),
            maximumSize: const Size(56, 40),
            padding: EdgeInsets.zero,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(6),
            ),
          ),
          icon: const Icon(Icons.add, size: 22),
        ),
      ],
    );
  }

  Widget _buildStreakCard(
    BuildContext context,
    LogState logState,
    int todayCount,
  ) {
    final streak = logState.streakStats;
    final primary = AppColors.primaryOlive(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      decoration: BoxDecoration(
        color: AppColors.sageCard(context),
        borderRadius: BorderRadius.circular(10),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.10),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          CalendarStreakIcon(color: primary, size: 46),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${streak.currentStreak} Day Streak',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary(context),
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'Completed Today : $todayCount   •   Total: ${streak.totalCompletions}',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textPrimary(context),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyRoutines(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 26),
      decoration: BoxDecoration(
        color: AppColors.sageCard(context),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        'No routines yet. Tap + to create your first routine.',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 14.5,
          height: 1.45,
          color: AppColors.textSecondary(context),
        ),
      ),
    );
  }

  Widget _buildRoutineCard(
    BuildContext context,
    RoutineModel routine,
    List<dynamic> conflicts,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = AppColors.primaryOlive(context);
    final meta = '${_titleCase(routine.routineType.apiValue)} • '
        '${routine.steps.length} Steps • '
        '${_formatDuration(routine.totalDurationSeconds)}';

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: AppColors.sageCard(context),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.28 : 0.13),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: routine.steps.isEmpty
              ? null
              : () => _startRoutine(context, routine),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 8, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          routine.name,
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                            height: 1.25,
                            color: AppColors.textPrimary(context),
                          ),
                        ),
                      ),
                    ),
                    _RoutineActionButton(
                      icon: Icons.alarm,
                      tooltip: 'Smart snooze',
                      onPressed: () => _showSnoozeSheet(context, routine),
                    ),
                    _RoutineActionButton(
                      icon: Icons.edit_outlined,
                      tooltip: 'Edit routine',
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                RoutineBuilderScreen(existingRoutine: routine),
                          ),
                        );
                      },
                    ),
                    _RoutineActionButton(
                      icon: Icons.delete_outline,
                      tooltip: 'Delete routine',
                      onPressed: () => _confirmDelete(context, routine),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  meta,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSecondary(context),
                  ),
                ),
                if (routine.reminderTime != null) ...[
                  const SizedBox(height: 7),
                  Row(
                    children: [
                      const Icon(
                        Icons.alarm,
                        size: 15,
                        color: AppColors.alarmOrange,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        routine.reminderTime!,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.alarmOrange,
                        ),
                      ),
                    ],
                  ),
                ],
                if (conflicts.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        size: 17,
                        color: isDark
                            ? AppColors.statusDangerDark
                            : AppColors.statusDanger,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Ingredient conflict warning (${conflicts.length})',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: isDark
                                ? AppColors.statusDangerDark
                                : AppColors.statusDanger,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                if (routine.steps.isEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Add at least one step to start this routine.',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildExpiryAlertBanner(BuildContext context, int count) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final color =
        isDark ? AppColors.statusWarningDark : AppColors.statusWarning;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color),
      ),
      child: Row(
        children: [
          Icon(Icons.hourglass_bottom_rounded, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Heads up: $count product(s) are expiring soon or already expired.',
              style: TextStyle(color: color, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCrashRecoveryCard(
    BuildContext context,
    List<RoutineModel> routines,
    ActiveTimerStateModel saved,
  ) {
    final matching =
        routines.where((r) => r.clientId == saved.routineId).toList();
    if (matching.isEmpty) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.sageCard(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.outlineOlive(context), width: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Unfinished routine found',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary(context),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${saved.routineName} (step ${saved.stepIndex + 1}). Continue where you left off?',
            style: TextStyle(
              fontSize: 12.5,
              color: AppColors.textSecondary(context),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              ElevatedButton.icon(
                onPressed: () {
                  final settings =
                      context.read<SettingsCubit>().state.settings;
                  context.read<TimerBloc>().add(
                        RestoreCrashTimerEvent(matching.first, saved,
                            settings: settings),
                      );
                  onDismissRecovery();
                  Navigator.of(context).push(
                    MaterialPageRoute(
                        builder: (_) => const ActiveTimerScreen()),
                  );
                },
                icon: const Icon(Icons.play_arrow),
                label: const Text('Continue'),
              ),
              const SizedBox(width: 10),
              OutlinedButton(
                onPressed: () {
                  context.read<TimerBloc>().add(const CancelTimerEvent());
                  onDismissRecovery();
                },
                child: const Text('Discard'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _startRoutine(BuildContext context, RoutineModel routine) {
    final settings = context.read<SettingsCubit>().state.settings;
    context.read<TimerBloc>().add(
          StartRoutineTimerEvent(routine, settings: settings),
        );
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const ActiveTimerScreen()),
    );
  }

  Future<void> _confirmDelete(
      BuildContext context, RoutineModel routine) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: AppColors.sheetSurface(ctx),
        insetPadding: const EdgeInsets.symmetric(horizontal: 34),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 30, 24, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Are you sure to delete this routine?',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  height: 1.35,
                  color: AppColors.textPrimary(ctx),
                ),
              ),
              const SizedBox(height: 26),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 46,
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(ctx).pop(false),
                        style: OutlinedButton.styleFrom(
                          backgroundColor: AppColors.sheetSurface(ctx),
                          side: BorderSide(
                            color: AppColors.outlineOlive(ctx),
                            width: 1.1,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(7),
                          ),
                        ),
                        child: Text(
                          'Cancel',
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary(ctx),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 18),
                  Expanded(
                    child: SizedBox(
                      height: 46,
                      child: ElevatedButton(
                        onPressed: () => Navigator.of(ctx).pop(true),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.deleteYellow,
                          foregroundColor: AppColors.lightTextPrimary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(7),
                          ),
                        ),
                        child: const Text(
                          'Delete',
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    if (confirmed == true && context.mounted) {
      context.read<RoutineBloc>().add(DeleteRoutineEvent(routine.clientId));
    }
  }

  void _showSnoozeSheet(BuildContext context, RoutineModel routine) {
    final snoozeColor = Theme.of(context).brightness == Brightness.dark
        ? AppColors.darkSecondary
        : AppColors.snoozeHighlight;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.sheetSurface(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(28, 28, 28, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Smart Snooze_',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary(ctx),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  routine.name,
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary(ctx),
                  ),
                ),
                const SizedBox(height: 14),
                _snoozeOption(ctx, 'Snooze for 15 minutes',
                    const Duration(minutes: 15), snoozeColor),
                _snoozeOption(ctx, 'Snooze for 30 minutes',
                    const Duration(minutes: 30), snoozeColor),
                _snoozeOption(ctx, 'Snooze for 1 hour',
                    const Duration(hours: 1), snoozeColor),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _snoozeOption(
    BuildContext context,
    String label,
    Duration duration,
    Color color,
  ) {
    return InkWell(
      onTap: () {
        context.read<SettingsCubit>().snoozeReminder(duration);
        final messenger = ScaffoldMessenger.of(context);
        Navigator.of(context).pop();
        messenger.showSnackBar(
          SnackBar(content: Text('Reminder snoozed for ${label.split('for ').last}.')),
        );
      },
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 11),
        child: Row(
          children: [
            Icon(Icons.alarm, size: 21, color: color),
            const SizedBox(width: 14),
            Text(
              label,
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _formatDuration(int totalSeconds) {
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;
    if (minutes == 0) return '${seconds}s';
    if (seconds == 0) return '${minutes}m';
    return '${minutes}m${seconds}s';
  }

  static String _titleCase(String value) {
    if (value.isEmpty) return value;
    return value[0].toUpperCase() + value.substring(1);
  }
}

class _RoutineActionButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  const _RoutineActionButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      icon: Icon(icon, size: 20),
      color: AppColors.textSecondary(context),
      visualDensity: VisualDensity.compact,
      constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
      padding: EdgeInsets.zero,
    );
  }
}
