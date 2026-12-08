import 'dart:async';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../models/active_timer_state_model.dart';
import '../models/app_settings_model.dart';
import '../models/routine_model.dart';
import '../services/local_storage_service.dart';
import '../services/timer_engine_service.dart';

/// Guided Routine Timer Events များ (FR-2.1 .. FR-2.4, NFR-1.2, NFR-3.3)။
abstract class TimerEvent extends Equatable {
  const TimerEvent();
  @override
  List<Object?> get props => [];
}

class StartRoutineTimerEvent extends TimerEvent {
  final RoutineModel routine;
  final AppSettingsModel settings;
  const StartRoutineTimerEvent(this.routine, {this.settings = const AppSettingsModel()});
  @override
  List<Object?> get props => [routine, settings];
}

class RestoreCrashTimerEvent extends TimerEvent {
  final RoutineModel routine;
  final ActiveTimerStateModel savedState;
  final AppSettingsModel settings;
  const RestoreCrashTimerEvent(
    this.routine,
    this.savedState, {
    this.settings = const AppSettingsModel(),
  });
  @override
  List<Object?> get props => [routine, savedState, settings];
}

class PauseTimerEvent extends TimerEvent {
  const PauseTimerEvent();
}

class ResumeTimerEvent extends TimerEvent {
  const ResumeTimerEvent();
}

class AddExtraTimeEvent extends TimerEvent {
  final int extraSeconds; // +30s သို့မဟုတ် +60s (+1m)
  const AddExtraTimeEvent(this.extraSeconds);
  @override
  List<Object?> get props => [extraSeconds];
}

class SkipStepEvent extends TimerEvent {
  const SkipStepEvent();
}

class ManualAdvanceNextEvent extends TimerEvent {
  const ManualAdvanceNextEvent();
}

class ToggleAutoAdvanceEvent extends TimerEvent {
  final bool autoAdvance;
  const ToggleAutoAdvanceEvent(this.autoAdvance);
  @override
  List<Object?> get props => [autoAdvance];
}

class SyncWithClockEvent extends TimerEvent {
  final int? nowMsOverride;
  const SyncWithClockEvent({this.nowMsOverride});
  @override
  List<Object?> get props => [nowMsOverride];
}

class CancelTimerEvent extends TimerEvent {
  const CancelTimerEvent();
}

enum TimerStatus { idle, running, paused, awaitingManualNext, completed }

/// Guided Timer State ဖြစ်သည်။
class TimerBlocState extends Equatable {
  final TimerStatus status;
  final RoutineModel? routine;
  final int currentStepIndex;
  final int remainingSeconds;
  final int targetEndTimestampMs;
  final int totalElapsedSeconds;
  final bool autoAdvance;
  final AppSettingsModel settings;

  const TimerBlocState({
    this.status = TimerStatus.idle,
    this.routine,
    this.currentStepIndex = 0,
    this.remainingSeconds = 0,
    this.targetEndTimestampMs = 0,
    this.totalElapsedSeconds = 0,
    this.autoAdvance = true,
    this.settings = const AppSettingsModel(),
  });

  RoutineStepModel? get currentStep {
    if (routine == null) return null;
    if (currentStepIndex < 0 || currentStepIndex >= routine!.steps.length) return null;
    return routine!.steps[currentStepIndex];
  }

  RoutineStepModel? get nextStep {
    if (routine == null) return null;
    final nextIdx = currentStepIndex + 1;
    if (nextIdx >= routine!.steps.length) return null;
    return routine!.steps[nextIdx];
  }

  double get stepProgress {
    final step = currentStep;
    if (step == null || step.clampedDurationSeconds <= 0) return 0;
    final total = step.clampedDurationSeconds;
    final done = (total - remainingSeconds).clamp(0, total);
    return done / total;
  }

  TimerBlocState copyWith({
    TimerStatus? status,
    RoutineModel? routine,
    int? currentStepIndex,
    int? remainingSeconds,
    int? targetEndTimestampMs,
    int? totalElapsedSeconds,
    bool? autoAdvance,
    AppSettingsModel? settings,
  }) {
    return TimerBlocState(
      status: status ?? this.status,
      routine: routine ?? this.routine,
      currentStepIndex: currentStepIndex ?? this.currentStepIndex,
      remainingSeconds: remainingSeconds ?? this.remainingSeconds,
      targetEndTimestampMs: targetEndTimestampMs ?? this.targetEndTimestampMs,
      totalElapsedSeconds: totalElapsedSeconds ?? this.totalElapsedSeconds,
      autoAdvance: autoAdvance ?? this.autoAdvance,
      settings: settings ?? this.settings,
    );
  }

  @override
  List<Object?> get props => [
        status,
        routine,
        currentStepIndex,
        remainingSeconds,
        targetEndTimestampMs,
        totalElapsedSeconds,
        autoAdvance,
        settings,
      ];
}

/// FR-2.1 .. FR-2.4, NFR-1.2 (±0.5s Target Timestamp) နှင့် NFR-3.3 (Crash Recovery) BLoC ဖြစ်သည်။
class TimerBloc extends Bloc<TimerEvent, TimerBlocState> {
  final LocalStorageService _storage;
  final TimerFeedbackDriver _feedback;
  final int Function() _nowMsProvider;
  Timer? _ticker;

  TimerBloc(
    this._storage, {
    TimerFeedbackDriver? feedback,
    int Function()? nowMsProvider,
  })  : _feedback = feedback ?? TimerEngineService(),
        _nowMsProvider = nowMsProvider ?? (() => DateTime.now().toUtc().millisecondsSinceEpoch),
        super(const TimerBlocState()) {
    on<StartRoutineTimerEvent>(_onStart);
    on<RestoreCrashTimerEvent>(_onRestore);
    on<PauseTimerEvent>(_onPause);
    on<ResumeTimerEvent>(_onResume);
    on<AddExtraTimeEvent>(_onAddExtraTime);
    on<SkipStepEvent>(_onSkipStep);
    on<ManualAdvanceNextEvent>(_onManualNext);
    on<ToggleAutoAdvanceEvent>(_onToggleAutoAdvance);
    on<SyncWithClockEvent>(_onSyncWithClock);
    on<CancelTimerEvent>(_onCancel);
  }

  void _startTicker() {
    _ticker?.cancel();
    // 250ms တိုင်း Target Timestamp နှင့် နှိုင်းယှဉ်စစ်ဆေးခြင်းဖြင့် ±0.5s တိကျမှုကို ထိန်းသိမ်းသည် (NFR-1.2)
    _ticker = Timer.periodic(const Duration(milliseconds: 250), (_) {
      if (!isClosed && state.status == TimerStatus.running) {
        add(const SyncWithClockEvent());
      }
    });
  }

  void _stopTicker() {
    _ticker?.cancel();
    _ticker = null;
  }

  Future<void> _persistState(TimerBlocState s) async {
    if (s.routine == null ||
        s.status == TimerStatus.idle ||
        s.status == TimerStatus.completed) {
      await _storage.clearActiveTimerState();
      return;
    }
    await _storage.saveActiveTimerState(
      ActiveTimerStateModel(
        routineId: s.routine!.clientId,
        routineName: s.routine!.name,
        stepIndex: s.currentStepIndex,
        targetEndTimestampMs: s.targetEndTimestampMs,
        remainingSecondsWhenPaused: s.status == TimerStatus.paused ? s.remainingSeconds : null,
        isPaused: s.status == TimerStatus.paused,
        autoAdvance: s.autoAdvance,
        totalElapsedSeconds: s.totalElapsedSeconds,
        awaitingManualNext: s.status == TimerStatus.awaitingManualNext,
      ),
    );
  }

  Future<void> _onStart(StartRoutineTimerEvent event, Emitter<TimerBlocState> emit) async {
    if (event.routine.steps.isEmpty) return;
    final firstStep = event.routine.steps.first;
    final duration = firstStep.clampedDurationSeconds;
    final targetMs = _nowMsProvider() + duration * 1000;

    final nextState = TimerBlocState(
      status: TimerStatus.running,
      routine: event.routine,
      currentStepIndex: 0,
      remainingSeconds: duration,
      targetEndTimestampMs: targetMs,
      totalElapsedSeconds: 0,
      autoAdvance: event.routine.autoAdvance,
      settings: event.settings,
    );
    emit(nextState);
    await _persistState(nextState);
    await _feedback.setWakeLock(true);
    await _feedback.speakStepInstruction(
      firstStep.productName,
      ttsEnabled: event.settings.ttsEnabled,
    );
    _startTicker();
  }

  /// NFR-3.3: App Crash သို့မဟုတ် ပိတ်သွားပြီး ပြန်ဖွင့်ချိန်တွင် Active Timer ကို ပြန်ဆက်ပေးသည်။
  Future<void> _onRestore(RestoreCrashTimerEvent event, Emitter<TimerBlocState> emit) async {
    final saved = event.savedState;
    if (event.routine.steps.isEmpty) return;
    final safeIdx = saved.stepIndex.clamp(0, event.routine.steps.length - 1);
    final nowMs = _nowMsProvider();
    final remaining = saved.calculateRemainingSeconds(nowMs: nowMs);

    TimerStatus status;
    if (saved.awaitingManualNext) {
      status = TimerStatus.awaitingManualNext;
    } else if (saved.isPaused) {
      status = TimerStatus.paused;
    } else if (remaining <= 0) {
      // Background တွင် ရှိနေစဉ် အဆင့်အချိန်ပြည့်သွားပါက Auto/Manual အတိုင်း ဆက်လုပ်မည်
      final restored = TimerBlocState(
        status: TimerStatus.running,
        routine: event.routine,
        currentStepIndex: safeIdx,
        remainingSeconds: 0,
        targetEndTimestampMs: saved.targetEndTimestampMs,
        totalElapsedSeconds: saved.totalElapsedSeconds,
        autoAdvance: saved.autoAdvance,
        settings: event.settings,
      );
      emit(restored);
      await _handleStepExpired(emit, restored, nowMs);
      return;
    } else {
      status = TimerStatus.running;
    }

    final restoredState = TimerBlocState(
      status: status,
      routine: event.routine,
      currentStepIndex: safeIdx,
      remainingSeconds: remaining,
      targetEndTimestampMs: saved.targetEndTimestampMs,
      totalElapsedSeconds: saved.totalElapsedSeconds,
      autoAdvance: saved.autoAdvance,
      settings: event.settings,
    );
    emit(restoredState);
    if (status == TimerStatus.running) {
      await _feedback.setWakeLock(true);
      _startTicker();
    }
  }

  Future<void> _onPause(PauseTimerEvent event, Emitter<TimerBlocState> emit) async {
    if (state.status != TimerStatus.running) return;
    _stopTicker();
    final nowMs = _nowMsProvider();
    final diffMs = state.targetEndTimestampMs - nowMs;
    final remaining = diffMs > 0 ? (diffMs / 1000.0).ceil() : 0;

    final nextState = state.copyWith(
      status: TimerStatus.paused,
      remainingSeconds: remaining,
    );
    emit(nextState);
    await _persistState(nextState);
    await _feedback.setWakeLock(false);
  }

  Future<void> _onResume(ResumeTimerEvent event, Emitter<TimerBlocState> emit) async {
    if (state.status != TimerStatus.paused) return;
    final targetMs = _nowMsProvider() + state.remainingSeconds * 1000;
    final nextState = state.copyWith(
      status: TimerStatus.running,
      targetEndTimestampMs: targetMs,
    );
    emit(nextState);
    await _persistState(nextState);
    await _feedback.setWakeLock(true);
    _startTicker();
  }

  /// FR-2.2: +30s / +1m အချိန်ထပ်တိုးခြင်း။
  Future<void> _onAddExtraTime(AddExtraTimeEvent event, Emitter<TimerBlocState> emit) async {
    if (state.routine == null) return;
    if (state.status == TimerStatus.running) {
      final newTarget = state.targetEndTimestampMs + event.extraSeconds * 1000;
      final remaining = ((newTarget - _nowMsProvider()) / 1000.0).ceil().clamp(0, 86400);
      final nextState = state.copyWith(
        targetEndTimestampMs: newTarget,
        remainingSeconds: remaining,
      );
      emit(nextState);
      await _persistState(nextState);
    } else if (state.status == TimerStatus.paused ||
        state.status == TimerStatus.awaitingManualNext) {
      final nextRemaining = (state.remainingSeconds + event.extraSeconds).clamp(0, 86400);
      final nextState = state.copyWith(
        status: TimerStatus.paused,
        remainingSeconds: nextRemaining,
      );
      emit(nextState);
      await _persistState(nextState);
    }
  }

  Future<void> _onSkipStep(SkipStepEvent event, Emitter<TimerBlocState> emit) async {
    if (state.routine == null) return;
    final step = state.currentStep;
    final spent = step == null
        ? 0
        : (step.clampedDurationSeconds - state.remainingSeconds).clamp(0, step.clampedDurationSeconds);
    await _advanceToNextStepOrComplete(emit, spentSeconds: spent);
  }

  Future<void> _onManualNext(ManualAdvanceNextEvent event, Emitter<TimerBlocState> emit) async {
    if (state.status != TimerStatus.awaitingManualNext) return;
    await _advanceToNextStepOrComplete(emit, spentSeconds: 0);
  }

  Future<void> _onToggleAutoAdvance(
    ToggleAutoAdvanceEvent event,
    Emitter<TimerBlocState> emit,
  ) async {
    final nextState = state.copyWith(autoAdvance: event.autoAdvance);
    emit(nextState);
    await _persistState(nextState);
  }

  Future<void> _onSyncWithClock(SyncWithClockEvent event, Emitter<TimerBlocState> emit) async {
    if (state.status != TimerStatus.running || state.routine == null) return;
    final nowMs = event.nowMsOverride ?? _nowMsProvider();
    final diffMs = state.targetEndTimestampMs - nowMs;
    if (diffMs > 0) {
      final remaining = (diffMs / 1000.0).ceil();
      if (remaining != state.remainingSeconds) {
        emit(state.copyWith(remainingSeconds: remaining));
      }
      return;
    }
    await _handleStepExpired(emit, state, nowMs);
  }

  Future<void> _handleStepExpired(
    Emitter<TimerBlocState> emit,
    TimerBlocState currentState,
    int nowMs,
  ) async {
    final step = currentState.currentStep;
    final stepDuration = step?.clampedDurationSeconds ?? 0;

    await _feedback.notifyStepComplete(
      stepName: step?.productName ?? 'Step',
      soundEnabled: currentState.settings.soundEnabled,
      ttsEnabled: currentState.settings.ttsEnabled,
      vibrationEnabled: currentState.settings.vibrationEnabled,
    );

    final isLastStep = currentState.routine == null ||
        currentState.currentStepIndex >= currentState.routine!.steps.length - 1;

    if (isLastStep) {
      await _finishRoutine(emit, currentState, stepDuration);
      return;
    }

    if (currentState.autoAdvance) {
      await _advanceToNextStepOrComplete(emit, spentSeconds: stepDuration, baseTimeMs: nowMs);
    } else {
      _stopTicker();
      final waitingState = currentState.copyWith(
        status: TimerStatus.awaitingManualNext,
        remainingSeconds: 0,
        totalElapsedSeconds: currentState.totalElapsedSeconds + stepDuration,
      );
      emit(waitingState);
      await _persistState(waitingState);
    }
  }

  Future<void> _advanceToNextStepOrComplete(
    Emitter<TimerBlocState> emit, {
    required int spentSeconds,
    int? baseTimeMs,
  }) async {
    final routine = state.routine;
    if (routine == null) return;
    final nextIdx = state.currentStepIndex + 1;
    if (nextIdx >= routine.steps.length) {
      await _finishRoutine(emit, state, spentSeconds);
      return;
    }

    final nextStep = routine.steps[nextIdx];
    final nextDuration = nextStep.clampedDurationSeconds;
    final nowMs = baseTimeMs ?? _nowMsProvider();
    final nextTargetMs = nowMs + nextDuration * 1000;

    final nextState = state.copyWith(
      status: TimerStatus.running,
      currentStepIndex: nextIdx,
      remainingSeconds: nextDuration,
      targetEndTimestampMs: nextTargetMs,
      totalElapsedSeconds: state.totalElapsedSeconds + spentSeconds,
    );
    emit(nextState);
    await _persistState(nextState);
    await _feedback.setWakeLock(true);
    await _feedback.speakStepInstruction(
      nextStep.productName,
      ttsEnabled: state.settings.ttsEnabled,
    );
    _startTicker();
  }

  Future<void> _finishRoutine(
    Emitter<TimerBlocState> emit,
    TimerBlocState currentState,
    int lastStepSpentSeconds,
  ) async {
    _stopTicker();
    await _feedback.setWakeLock(false);
    await _feedback.notifyRoutineComplete(
      routineName: currentState.routine?.name ?? '',
      soundEnabled: currentState.settings.soundEnabled,
      ttsEnabled: currentState.settings.ttsEnabled,
      vibrationEnabled: currentState.settings.vibrationEnabled,
    );

    final completed = currentState.copyWith(
      status: TimerStatus.completed,
      remainingSeconds: 0,
      totalElapsedSeconds: currentState.totalElapsedSeconds + lastStepSpentSeconds,
    );
    emit(completed);
    await _storage.clearActiveTimerState();
  }

  Future<void> _onCancel(CancelTimerEvent event, Emitter<TimerBlocState> emit) async {
    _stopTicker();
    await _feedback.setWakeLock(false);
    await _storage.clearActiveTimerState();
    emit(const TimerBlocState(status: TimerStatus.idle));
  }

  @override
  Future<void> close() {
    _stopTicker();
    return super.close();
  }
}
