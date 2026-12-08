import 'package:equatable/equatable.dart';

/// NFR-1.2 (Timestamp တိကျမှု ±0.5s) နှင့် NFR-3.3 (Crash Recovery) အတွက်
/// Local Storage တွင် သိမ်းဆည်းထားသော Active Timer State Model ဖြစ်သည်။
class ActiveTimerSnapshot extends Equatable {
  final String routineId;
  final String routineName;
  final int stepIndex;
  final int totalSteps;
  final int targetEndEpochMs;
  final bool isPaused;
  final bool waitingManualAdvance;
  final int pausedRemainingSeconds;
  final int accumulatedElapsedSeconds;
  final bool autoAdvance;
  final List<String> completedProductNames;
  final int savedAtEpochMs;

  const ActiveTimerSnapshot({
    required this.routineId,
    required this.routineName,
    required this.stepIndex,
    required this.totalSteps,
    required this.targetEndEpochMs,
    this.isPaused = false,
    this.waitingManualAdvance = false,
    this.pausedRemainingSeconds = 0,
    this.accumulatedElapsedSeconds = 0,
    this.autoAdvance = true,
    this.completedProductNames = const [],
    required this.savedAtEpochMs,
  });

  ActiveTimerSnapshot copyWith({
    String? routineId,
    String? routineName,
    int? stepIndex,
    int? totalSteps,
    int? targetEndEpochMs,
    bool? isPaused,
    bool? waitingManualAdvance,
    int? pausedRemainingSeconds,
    int? accumulatedElapsedSeconds,
    bool? autoAdvance,
    List<String>? completedProductNames,
    int? savedAtEpochMs,
  }) {
    return ActiveTimerSnapshot(
      routineId: routineId ?? this.routineId,
      routineName: routineName ?? this.routineName,
      stepIndex: stepIndex ?? this.stepIndex,
      totalSteps: totalSteps ?? this.totalSteps,
      targetEndEpochMs: targetEndEpochMs ?? this.targetEndEpochMs,
      isPaused: isPaused ?? this.isPaused,
      waitingManualAdvance: waitingManualAdvance ?? this.waitingManualAdvance,
      pausedRemainingSeconds: pausedRemainingSeconds ?? this.pausedRemainingSeconds,
      accumulatedElapsedSeconds: accumulatedElapsedSeconds ?? this.accumulatedElapsedSeconds,
      autoAdvance: autoAdvance ?? this.autoAdvance,
      completedProductNames: completedProductNames ?? this.completedProductNames,
      savedAtEpochMs: savedAtEpochMs ?? this.savedAtEpochMs,
    );
  }

  factory ActiveTimerSnapshot.fromJson(Map<String, dynamic> json) {
    return ActiveTimerSnapshot(
      routineId: json['routine_id'] as String? ?? '',
      routineName: json['routine_name'] as String? ?? '',
      stepIndex: (json['step_index'] as num?)?.toInt() ?? 0,
      totalSteps: (json['total_steps'] as num?)?.toInt() ?? 0,
      targetEndEpochMs: (json['target_end_epoch_ms'] as num?)?.toInt() ?? 0,
      isPaused: json['is_paused'] as bool? ?? false,
      waitingManualAdvance: json['waiting_manual_advance'] as bool? ?? false,
      pausedRemainingSeconds: (json['paused_remaining_seconds'] as num?)?.toInt() ?? 0,
      accumulatedElapsedSeconds: (json['accumulated_elapsed_seconds'] as num?)?.toInt() ?? 0,
      autoAdvance: json['auto_advance'] as bool? ?? true,
      completedProductNames: (json['completed_product_names'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      savedAtEpochMs: (json['saved_at_epoch_ms'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'routine_id': routineId,
        'routine_name': routineName,
        'step_index': stepIndex,
        'total_steps': totalSteps,
        'target_end_epoch_ms': targetEndEpochMs,
        'is_paused': isPaused,
        'waiting_manual_advance': waitingManualAdvance,
        'paused_remaining_seconds': pausedRemainingSeconds,
        'accumulated_elapsed_seconds': accumulatedElapsedSeconds,
        'auto_advance': autoAdvance,
        'completed_product_names': completedProductNames,
        'saved_at_epoch_ms': savedAtEpochMs,
      };

  @override
  List<Object?> get props => [
        routineId,
        routineName,
        stepIndex,
        totalSteps,
        targetEndEpochMs,
        isPaused,
        waitingManualAdvance,
        pausedRemainingSeconds,
        accumulatedElapsedSeconds,
        autoAdvance,
        completedProductNames,
        savedAtEpochMs,
      ];
}
