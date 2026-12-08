import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../logic/log_bloc.dart';
import '../../logic/timer_bloc.dart';
import '../../models/completion_log_model.dart';
import '../../repositories/log_repository.dart';
import '../widgets/completion_log_modal.dart';

/// UI/UX Screen 3: Active Timer Screen
/// FR-2.1..FR-2.4, NFR-1.2 (Lifecycle Sync), NFR-2.1 (အောက်ခြေတွင် 48x48 dp ခလုတ်ကြီးများ)
class ActiveTimerScreen extends StatefulWidget {
  const ActiveTimerScreen({super.key});

  @override
  State<ActiveTimerScreen> createState() => _ActiveTimerScreenState();
}

class _ActiveTimerScreenState extends State<ActiveTimerScreen> with WidgetsBindingObserver {
  bool _completionModalShown = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// NFR-1.2: ဖုန်း Sleep Mode / Background မှ ပြန်ဖွင့်ချိန်တွင် Target Timestamp ဖြင့် ချက်ချင်း Sync လုပ်သည်။
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      context.read<TimerBloc>().add(const SyncWithClockEvent());
    }
  }

  String _formatDuration(int seconds) {
    final m = (seconds ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  Future<void> _showCompletionModal(TimerBlocState state) async {
    if (_completionModalShown || state.routine == null) return;
    _completionModalShown = true;

    final log = await showModalBottomSheet<CompletionLogModel>(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      builder: (_) => CompletionLogModal(
        routine: state.routine!,
        totalElapsedSeconds: state.totalElapsedSeconds,
        logRepository: context.read<LogRepository>(),
      ),
    );

    if (!mounted) return;
    if (log != null) {
      context.read<LogBloc>().add(AddCompletionLogEvent(log));
    }
    context.read<TimerBloc>().add(const CancelTimerEvent());
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<TimerBloc, TimerBlocState>(
      listener: (context, state) {
        if (state.status == TimerStatus.completed) {
          _showCompletionModal(state);
        }
      },
      builder: (context, state) {
        final routine = state.routine;
        final step = state.currentStep;
        if (routine == null || step == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Active Routine')),
            body: const Center(child: Text('No active routine right now.')),
          );
        }

        final next = state.nextStep;
        final isPaused = state.status == TimerStatus.paused;
        final isWaitingManual = state.status == TimerStatus.awaitingManualNext;

        return Scaffold(
          appBar: AppBar(
            title: Text(routine.name),
            actions: [
              Row(
                children: [
                  const Text('Auto', style: TextStyle(fontSize: 12)),
                  Switch(
                    value: state.autoAdvance,
                    onChanged: (v) => context.read<TimerBloc>().add(ToggleAutoAdvanceEvent(v)),
                  ),
                ],
              ),
            ],
          ),
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Text(
                    'Step ${state.currentStepIndex + 1} / ${routine.steps.length} • ${step.category.apiValue}',
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    step.productName,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const Spacer(),
                  // Circular Countdown Timer
                  SizedBox(
                    width: 220,
                    height: 220,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox(
                          width: 220,
                          height: 220,
                          child: CircularProgressIndicator(
                            value: 1.0 - state.stepProgress,
                            strokeWidth: 14,
                            strokeCap: StrokeCap.round,
                            backgroundColor:
                                Theme.of(context).colorScheme.primary.withValues(alpha: 0.15),
                          ),
                        ),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _formatDuration(state.remainingSeconds),
                              style: Theme.of(context).textTheme.displayMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    fontFeatures: const [FontFeature.tabularFigures()],
                                  ),
                            ),
                            if (isWaitingManual)
                              const Text(
                                'Step complete',
                                style: TextStyle(fontWeight: FontWeight.w600),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  if (step.instructions.isNotEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.surface,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        step.instructions,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ),
                  const SizedBox(height: 12),
                  if (next != null)
                    Text(
                      'Next: ${next.productName} (${next.clampedDurationSeconds}s)',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  const Spacer(),
                  // NFR-2.1: လက်တစ်ဖက်တည်းဖြင့် လွယ်ကူစွာ နှိပ်နိုင်ရန် 48x48 dp ထက်ကြီးသော အောက်ခြေခလုတ်များ
                  Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 54,
                          child: OutlinedButton(
                            onPressed: () => context.read<TimerBloc>().add(const AddExtraTimeEvent(30)),
                            child: const Text('+30s'),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: SizedBox(
                          height: 54,
                          child: OutlinedButton(
                            onPressed: () => context.read<TimerBloc>().add(const AddExtraTimeEvent(60)),
                            child: const Text('+1m'),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: SizedBox(
                          height: 58,
                          child: isWaitingManual
                              ? ElevatedButton.icon(
                                  onPressed: () =>
                                      context.read<TimerBloc>().add(const ManualAdvanceNextEvent()),
                                  icon: const Icon(Icons.arrow_forward),
                                  label: const Text('Next Step'),
                                )
                              : ElevatedButton.icon(
                                  onPressed: () {
                                    context.read<TimerBloc>().add(
                                          isPaused ? const ResumeTimerEvent() : const PauseTimerEvent(),
                                        );
                                  },
                                  icon: Icon(isPaused ? Icons.play_arrow : Icons.pause),
                                  label: Text(isPaused ? 'Resume' : 'Pause'),
                                ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: SizedBox(
                          height: 58,
                          child: OutlinedButton.icon(
                            onPressed: () => context.read<TimerBloc>().add(const SkipStepEvent()),
                            icon: const Icon(Icons.skip_next),
                            label: const Text('Skip'),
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
      },
    );
  }
}
