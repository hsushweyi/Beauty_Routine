import '../models/completion_log_model.dart';

/// FR-3.2: Streak စာရင်းအင်း ရလဒ် Model ဖြစ်သည်။
class StreakStats {
  final int currentStreak;
  final int longestStreak;
  final int totalCompletions;
  final Set<DateTime> completedDayKeys;

  const StreakStats({
    required this.currentStreak,
    required this.longestStreak,
    required this.totalCompletions,
    required this.completedDayKeys,
  });
}

/// FR-3.2: ပြက္ခဒိန်နှင့် Streak တွက်ချက်ပေးသည့် Service ဖြစ်သည်။
class StreakService {
  const StreakService();

  StreakStats calculate(List<CompletionLogModel> logs, {DateTime? referenceDate}) {
    final activeLogs = logs.where((l) => !l.isDeleted).toList();
    if (activeLogs.isEmpty) {
      return const StreakStats(
        currentStreak: 0,
        longestStreak: 0,
        totalCompletions: 0,
        completedDayKeys: {},
      );
    }

    final daySet = <DateTime>{};
    for (final log in activeLogs) {
      final local = log.completedAt.toLocal();
      daySet.add(DateTime(local.year, local.month, local.day));
    }

    final sortedDays = daySet.toList()..sort();
    var longest = 1;
    var running = 1;
    for (var i = 1; i < sortedDays.length; i++) {
      final diff = sortedDays[i].difference(sortedDays[i - 1]).inDays;
      if (diff == 1) {
        running += 1;
        if (running > longest) longest = running;
      } else {
        running = 1;
      }
    }

    final ref = (referenceDate ?? DateTime.now()).toLocal();
    final today = DateTime(ref.year, ref.month, ref.day);
    final yesterday = today.subtract(const Duration(days: 1));

    var current = 0;
    final latest = sortedDays.last;
    if (latest == today || latest == yesterday) {
      current = 1;
      var cursor = latest.subtract(const Duration(days: 1));
      while (daySet.contains(cursor)) {
        current += 1;
        cursor = cursor.subtract(const Duration(days: 1));
      }
    }

    return StreakStats(
      currentStreak: current,
      longestStreak: longest,
      totalCompletions: activeLogs.length,
      completedDayKeys: daySet,
    );
  }
}
