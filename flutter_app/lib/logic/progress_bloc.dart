import 'dart:io';
import 'dart:typed_data';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../models/completion_log_model.dart';
import '../models/product_model.dart';
import '../models/routine_model.dart';
import '../repositories/log_repository.dart';
import '../services/export_service.dart';
import '../services/streak_service.dart';
import 'domain_engines.dart';

// -----------------------------------------------------------------------------
// Events
// -----------------------------------------------------------------------------

abstract class ProgressEvent extends Equatable {
  const ProgressEvent();

  @override
  List<Object?> get props => [];
}

class LoadProgressEvent extends ProgressEvent {
  const LoadProgressEvent();
}

class SaveCompletionLogEvent extends ProgressEvent {
  final CompletionLogModel log;
  final Uint8List? plainPhotoBytes;

  const SaveCompletionLogEvent({
    required this.log,
    this.plainPhotoBytes,
  });

  @override
  List<Object?> get props => [log, plainPhotoBytes];
}

class DeleteCompletionLogEvent extends ProgressEvent {
  final String clientId;
  const DeleteCompletionLogEvent(this.clientId);

  @override
  List<Object?> get props => [clientId];
}

class ExportCsvEvent extends ProgressEvent {
  final List<RoutineModel> routines;
  final List<ProductModel> products;
  const ExportCsvEvent({required this.routines, required this.products});
}

class ExportPdfEvent extends ProgressEvent {
  final List<RoutineModel> routines;
  final List<ProductModel> products;
  const ExportPdfEvent({required this.routines, required this.products});
}

class ClearExportMessageEvent extends ProgressEvent {
  const ClearExportMessageEvent();
}

// -----------------------------------------------------------------------------
// State
// -----------------------------------------------------------------------------

class ProgressState extends Equatable {
  final List<CompletionLogModel> logs;
  final StreakStats streakSummary;
  final Map<DateTime, List<CompletionLogModel>> logsByDay;
  final bool isLoading;
  final File? lastExportedFile;
  final String? statusMessage;

  const ProgressState({
    this.logs = const [],
    this.streakSummary = const StreakStats(
      currentStreak: 0,
      longestStreak: 0,
      totalCompletions: 0,
      completedDayKeys: {},
    ),
    this.logsByDay = const {},
    this.isLoading = false,
    this.lastExportedFile,
    this.statusMessage,
  });

  List<CompletionLogModel> get photoLogs => logs
      .where((l) => l.photoRelativePath != null && l.photoRelativePath!.isNotEmpty)
      .toList();

  ProgressState copyWith({
    List<CompletionLogModel>? logs,
    StreakStats? streakSummary,
    Map<DateTime, List<CompletionLogModel>>? logsByDay,
    bool? isLoading,
    File? lastExportedFile,
    String? statusMessage,
    bool clearStatus = false,
  }) {
    return ProgressState(
      logs: logs ?? this.logs,
      streakSummary: streakSummary ?? this.streakSummary,
      logsByDay: logsByDay ?? this.logsByDay,
      isLoading: isLoading ?? this.isLoading,
      lastExportedFile: lastExportedFile ?? this.lastExportedFile,
      statusMessage: clearStatus ? null : (statusMessage ?? this.statusMessage),
    );
  }

  @override
  List<Object?> get props => [
        logs,
        streakSummary,
        logsByDay,
        isLoading,
        lastExportedFile,
        statusMessage,
      ];
}

// -----------------------------------------------------------------------------
// BLoC
// -----------------------------------------------------------------------------

/// FR-3.1, FR-3.2, FR-3.3, NFR-5.2:
/// Completion Logs, Calendar Streaks, Encrypted Photos နှင့် CSV/PDF Export BLoC။
class ProgressBloc extends Bloc<ProgressEvent, ProgressState> {
  final LogRepository _logRepo;
  final ExportService _exportService;

  ProgressBloc(this._logRepo, this._exportService) : super(const ProgressState()) {
    on<LoadProgressEvent>(_onLoad);
    on<SaveCompletionLogEvent>(_onSaveLog);
    on<DeleteCompletionLogEvent>(_onDeleteLog);
    on<ExportCsvEvent>(_onExportCsv);
    on<ExportPdfEvent>(_onExportPdf);
    on<ClearExportMessageEvent>(_onClearMessage);
  }

  ProgressState _stateFromLogs(List<CompletionLogModel> logs) {
    return state.copyWith(
      logs: logs,
      streakSummary: StreakCalculator.calculate(logs),
      logsByDay: StreakCalculator.groupByDay(logs),
      isLoading: false,
    );
  }

  Future<void> _onLoad(LoadProgressEvent event, Emitter<ProgressState> emit) async {
    emit(state.copyWith(isLoading: true));
    final logs = await _logRepo.getLogs();
    emit(_stateFromLogs(logs));
  }

  Future<void> _onSaveLog(
    SaveCompletionLogEvent event,
    Emitter<ProgressState> emit,
  ) async {
    var targetLog = event.log;
    if (event.plainPhotoBytes != null && event.plainPhotoBytes!.isNotEmpty) {
      final relPath = await _logRepo.saveEncryptedProgressPhotoBytes(event.plainPhotoBytes!);
      targetLog = targetLog.copyWith(photoRelativePath: relPath);
    }
    await _logRepo.addOrUpdateLog(targetLog);
    final logs = await _logRepo.getLogs();
    emit(_stateFromLogs(logs).copyWith(statusMessage: 'မှတ်တမ်းကို သိမ်းဆည်းပြီးပါပြီ။'));
  }

  Future<void> _onDeleteLog(
    DeleteCompletionLogEvent event,
    Emitter<ProgressState> emit,
  ) async {
    final all = await _logRepo.getLogs(includeDeleted: true);
    final index = all.indexWhere((l) => l.clientId == event.clientId);
    if (index >= 0) {
      await _logRepo.addOrUpdateLog(
        all[index].copyWith(
          isDeleted: true,
          updatedAt: DateTime.now().toUtc(),
        ),
      );
    }
    final logs = await _logRepo.getLogs();
    emit(_stateFromLogs(logs));
  }

  Future<void> _onExportCsv(
    ExportCsvEvent event,
    Emitter<ProgressState> emit,
  ) async {
    final file = await _exportService.exportToCsv(
      logs: state.logs,
      products: event.products,
    );
    emit(
      state.copyWith(
        lastExportedFile: file,
        statusMessage: 'CSV ဖိုင် ထုတ်ယူပြီးပါပြီ: ${file.path}',
      ),
    );
    await _exportService.shareFile(file, subject: 'Skincare Report (CSV)');
  }

  Future<void> _onExportPdf(
    ExportPdfEvent event,
    Emitter<ProgressState> emit,
  ) async {
    final file = await _exportService.exportToPdf(
      logs: state.logs,
      products: event.products,
    );
    emit(
      state.copyWith(
        lastExportedFile: file,
        statusMessage: 'PDF ဖိုင် ထုတ်ယူပြီးပါပြီ: ${file.path}',
      ),
    );
    await _exportService.shareFile(file, subject: 'Skincare Dermatologist Report (PDF)');
  }

  void _onClearMessage(
    ClearExportMessageEvent event,
    Emitter<ProgressState> emit,
  ) {
    emit(state.copyWith(clearStatus: true));
  }
}
