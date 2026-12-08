import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../models/app_settings_model.dart';
import '../models/routine_model.dart';
import '../repositories/routine_repository.dart';

/// Routine BLoC Events များ (FR-1.1 .. FR-1.4)။
abstract class RoutineEvent extends Equatable {
  const RoutineEvent();
  @override
  List<Object?> get props => [];
}

class LoadRoutinesEvent extends RoutineEvent {
  const LoadRoutinesEvent();
}

class SaveRoutineEvent extends RoutineEvent {
  final RoutineModel routine;
  const SaveRoutineEvent(this.routine);
  @override
  List<Object?> get props => [routine];
}

class DeleteRoutineEvent extends RoutineEvent {
  final String clientId;
  const DeleteRoutineEvent(this.clientId);
  @override
  List<Object?> get props => [clientId];
}

class RestoreStarterTemplatesEvent extends RoutineEvent {
  const RestoreStarterTemplatesEvent();
}

/// Routine BLoC State ဖြစ်သည်။
class RoutineState extends Equatable {
  final bool isLoading;
  final List<RoutineModel> routines;
  final Map<String, List<ConflictAlertModel>> conflictsByRoutineId;
  final String? errorMessage;

  const RoutineState({
    this.isLoading = false,
    this.routines = const [],
    this.conflictsByRoutineId = const {},
    this.errorMessage,
  });

  RoutineState copyWith({
    bool? isLoading,
    List<RoutineModel>? routines,
    Map<String, List<ConflictAlertModel>>? conflictsByRoutineId,
    String? errorMessage,
  }) {
    return RoutineState(
      isLoading: isLoading ?? this.isLoading,
      routines: routines ?? this.routines,
      conflictsByRoutineId: conflictsByRoutineId ?? this.conflictsByRoutineId,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [isLoading, routines, conflictsByRoutineId, errorMessage];
}

/// FR-1.1 .. FR-1.4: Routine စီမံခန့်ခွဲမှုနှင့် Conflict Rule Engine BLoC ဖြစ်သည်။
class RoutineBloc extends Bloc<RoutineEvent, RoutineState> {
  final RoutineRepository _repository;

  RoutineBloc(this._repository) : super(const RoutineState()) {
    on<LoadRoutinesEvent>(_onLoad);
    on<SaveRoutineEvent>(_onSave);
    on<DeleteRoutineEvent>(_onDelete);
    on<RestoreStarterTemplatesEvent>(_onRestoreTemplates);
  }

  Future<void> _onLoad(LoadRoutinesEvent event, Emitter<RoutineState> emit) async {
    emit(state.copyWith(isLoading: true));
    try {
      final list = await _repository.getRoutines();
      emit(state.copyWith(
        isLoading: false,
        routines: list,
        conflictsByRoutineId: _evaluateAll(list),
      ));
    } catch (e) {
      emit(state.copyWith(isLoading: false, errorMessage: 'Routine များ ဖတ်မရပါ: $e'));
    }
  }

  Future<void> _onSave(SaveRoutineEvent event, Emitter<RoutineState> emit) async {
    await _repository.saveRoutine(event.routine);
    final list = await _repository.getRoutines();
    emit(state.copyWith(
      routines: list,
      conflictsByRoutineId: _evaluateAll(list),
    ));
  }

  Future<void> _onDelete(DeleteRoutineEvent event, Emitter<RoutineState> emit) async {
    await _repository.deleteRoutine(event.clientId);
    final list = await _repository.getRoutines();
    emit(state.copyWith(
      routines: list,
      conflictsByRoutineId: _evaluateAll(list),
    ));
  }

  Future<void> _onRestoreTemplates(
    RestoreStarterTemplatesEvent event,
    Emitter<RoutineState> emit,
  ) async {
    final list = await _repository.resetOrRestoreTemplates();
    emit(state.copyWith(
      routines: list,
      conflictsByRoutineId: _evaluateAll(list),
    ));
  }

  Map<String, List<ConflictAlertModel>> _evaluateAll(List<RoutineModel> routines) {
    return {
      for (final r in routines) r.clientId: _repository.checkConflicts(r.steps),
    };
  }
}
