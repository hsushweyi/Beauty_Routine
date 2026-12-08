import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../models/completion_log_model.dart';
import '../repositories/log_repository.dart';
import '../services/streak_service.dart';

/// Completion Log BLoC Events (FR-3.1, FR-3.2, FR-3.3)။
abstract class LogEvent extends Equatable {
  const LogEvent();
  @override
  List<Object?> get props => [];
}

class LoadLogsEvent extends LogEvent {
  const LoadLogsEvent();
}

class AddCompletionLogEvent extends LogEvent {
  final CompletionLogModel log;
  const AddCompletionLogEvent(this.log);
  @override
  List<Object?> get props => [log];
}

/// Completion Log & Streak State ဖြစ်သည်။
class LogState extends Equatable {
  final bool isLoading;
  final List<CompletionLogModel> logs;
  final StreakStats streakStats;

  const LogState({
    this.isLoading = false,
    this.logs = const [],
    this.streakStats = const StreakStats(
      currentStreak: 0,
      longestStreak: 0,
      totalCompletions: 0,
      completedDayKeys: {},
    ),
  });

  List<CompletionLogModel> get logsWithPhotos =>
      logs.where((l) => l.photoRelativePath != null && l.photoRelativePath!.isNotEmpty).toList();

  LogState copyWith({
    bool? isLoading,
    List<CompletionLogModel>? logs,
    StreakStats? streakStats,
  }) {
    return LogState(
      isLoading: isLoading ?? this.isLoading,
      logs: logs ?? this.logs,
      streakStats: streakStats ?? this.streakStats,
    );
  }

  @override
  List<Object?> get props => [isLoading, logs, streakStats];
}

/// FR-3.1, FR-3.2, FR-3.3: ပြီးမြောက်မှု မှတ်တမ်းနှင့် Streak BLoC ဖြစ်သည်။
class LogBloc extends Bloc<LogEvent, LogState> {
  final LogRepository _repository;

  LogBloc(this._repository) : super(const LogState()) {
    on<LoadLogsEvent>(_onLoad);
    on<AddCompletionLogEvent>(_onAdd);
  }

  Future<void> _onLoad(LoadLogsEvent event, Emitter<LogState> emit) async {
    emit(state.copyWith(isLoading: true));
    final list = await _repository.getLogs();
    final stats = _repository.calculateStreakStats(list);
    emit(state.copyWith(isLoading: false, logs: list, streakStats: stats));
  }

  Future<void> _onAdd(AddCompletionLogEvent event, Emitter<LogState> emit) async {
    await _repository.addOrUpdateLog(event.log);
    final list = await _repository.getLogs();
    final stats = _repository.calculateStreakStats(list);
    emit(state.copyWith(logs: list, streakStats: stats));
  }
}
