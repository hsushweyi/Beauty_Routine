import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:vibration/vibration.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

/// FR-2.3: Timer အလုပ်လုပ်နေစဉ် Screen WakeLock ဖွင့်ထားခြင်းနှင့်
/// အချိန်ပြည့်ချိန်တွင် Voice Prompt (TTS) / Sound / Vibration ဖြင့် အသိပေးသည့် Service ဖြစ်သည်။
abstract class TimerFeedbackDriver {
  Future<void> setWakeLock(bool enabled);
  Future<void> notifyStepComplete({
    required String stepName,
    required bool soundEnabled,
    required bool ttsEnabled,
    required bool vibrationEnabled,
  });
  Future<void> notifyRoutineComplete({
    required String routineName,
    required bool soundEnabled,
    required bool ttsEnabled,
    required bool vibrationEnabled,
  });
  Future<void> speakStepInstruction(String text, {required bool ttsEnabled});
}

class TimerEngineService implements TimerFeedbackDriver {
  final FlutterTts _tts = FlutterTts();
  bool _ttsInitialized = false;

  Future<void> _ensureTts() async {
    if (_ttsInitialized) return;
    try {
      await _tts.setLanguage('en-US');
      await _tts.setSpeechRate(0.48);
      await _tts.setPitch(1.0);
      _ttsInitialized = true;
    } catch (_) {
      // Headless/Test Environment တွင် Plugin မရှိပါက Ignore လုပ်သည်
    }
  }

  @override
  Future<void> setWakeLock(bool enabled) async {
    try {
      if (enabled) {
        await WakelockPlus.enable();
      } else {
        await WakelockPlus.disable();
      }
    } catch (_) {}
  }

  @override
  Future<void> speakStepInstruction(String text, {required bool ttsEnabled}) async {
    if (!ttsEnabled || text.trim().isEmpty) return;
    try {
      await _ensureTts();
      await _tts.speak(text);
    } catch (_) {}
  }

  @override
  Future<void> notifyStepComplete({
    required String stepName,
    required bool soundEnabled,
    required bool ttsEnabled,
    required bool vibrationEnabled,
  }) async {
    if (soundEnabled) {
      try {
        await SystemSound.play(SystemSoundType.alert);
      } catch (_) {}
    }
    if (vibrationEnabled) {
      try {
        final hasVibrator = await Vibration.hasVibrator();
        if (hasVibrator == true) {
          await Vibration.vibrate(duration: 350);
        } else {
          await HapticFeedback.mediumImpact();
        }
      } catch (_) {}
    }
    if (ttsEnabled) {
      await speakStepInstruction('$stepName completed', ttsEnabled: true);
    }
  }

  @override
  Future<void> notifyRoutineComplete({
    required String routineName,
    required bool soundEnabled,
    required bool ttsEnabled,
    required bool vibrationEnabled,
  }) async {
    if (soundEnabled) {
      try {
        await SystemSound.play(SystemSoundType.alert);
      } catch (_) {}
    }
    if (vibrationEnabled) {
      try {
        final hasVibrator = await Vibration.hasVibrator();
        if (hasVibrator == true) {
          await Vibration.vibrate(pattern: [0, 250, 120, 400]);
        } else {
          await HapticFeedback.heavyImpact();
        }
      } catch (_) {}
    }
    if (ttsEnabled) {
      await speakStepInstruction('Great job! Routine finished.', ttsEnabled: true);
    }
  }
}
