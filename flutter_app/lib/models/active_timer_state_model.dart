import 'package:equatable/equatable.dart';

/// NFR-1.2 & NFR-3.3: Target Timestamp Timer နှင့် Crash Recovery အတွက်
/// Local တွင် အမြဲသိမ်းဆည်းထားသော Active Timer State Model ဖြစ်သည်။
class ActiveTimerStateModel extends Equatable {
  final String routineId;
  final String routineName;
  final int stepIndex;
  final int targetEndTimestampMs;
  final int? remainingSecondsWhenPaused;
  final bool isPaused;
  final bool autoAdvance;
  final int totalElapsedSeconds;
  final bool awaitingManualNext;
  final int schemaVersion;

  const ActiveTimerStateModel({
    required this.routineId,
    required this.routineName,
    required this.stepIndex,
    required this.targetEndTimestampMs,
    this.remainingSecondsWhenPaused,
    required this.isPaused,
    required this.autoAdvance,
    this.totalElapsedSeconds = 0,
    this.awaitingManualNext = false,
    this.schemaVersion = 1,
  });

  /// NFR-1.2: Sleep/Background မှ ပြန်တက်ချိန်တွင် targetEndTimestampMs - now ဖြင့်
  /// ±0.5s တိကျမှုရှိသော ကျန်ရှိစက္ကန့်ကို တွက်ချက်ပေးသည်။
  int calculateRemainingSeconds({int? nowMs}) {
    if (awaitingManualNext) return 0;
    if (isPaused) {
      return (remainingSecondsWhenPaused ?? 0).clamp(0, 86400);
    }
    final currentMs = nowMs ?? DateTime.now().toUtc().millisecondsSinceEpoch;
    final diffMs = targetEndTimestampMs - currentMs;
    if (diffMs <= 0) return 0;
    return (diffMs / 1000.0).ceil();
  }

  Map<String, dynamic> toJson() {
    return {
      'routine_id': routineId,
      'routine_name': routineName,
      'step_index': stepIndex,
      'target_end_timestamp': targetEndTimestampMs,
      'remaining_seconds_when_paused': remainingSecondsWhenPaused,
      'is_paused': isPaused,
      'auto_advance': autoAdvance,
      'total_elapsed_seconds': totalElapsedSeconds,
      'awaiting_manual_next': awaitingManualNext,
      'schema_version': schemaVersion,
    };
  }

  factory ActiveTimerStateModel.fromJson(Map<String, dynamic> json) {
    return ActiveTimerStateModel(
      routineId: json['routine_id'] as String? ?? '',
      routineName: json['routine_name'] as String? ?? '',
      stepIndex: json['step_index'] as int? ?? 0,
      targetEndTimestampMs: json['target_end_timestamp'] as int? ?? 0,
      remainingSecondsWhenPaused: json['remaining_seconds_when_paused'] as int?,
      isPaused: json['is_paused'] as bool? ?? false,
      autoAdvance: json['auto_advance'] as bool? ?? true,
      totalElapsedSeconds: json['total_elapsed_seconds'] as int? ?? 0,
      awaitingManualNext: json['awaiting_manual_next'] as bool? ?? false,
      schemaVersion: json['schema_version'] as int? ?? 1,
    );
  }

  @override
  List<Object?> get props => [
        routineId,
        routineName,
        stepIndex,
        targetEndTimestampMs,
        remainingSecondsWhenPaused,
        isPaused,
        autoAdvance,
        totalElapsedSeconds,
        awaitingManualNext,
        schemaVersion,
      ];
}
