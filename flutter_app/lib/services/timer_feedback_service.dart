import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:vibration/vibration.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

/// FR-2.3: Timer လုပ်ဆောင်နေစဉ် Screen Wake Lock ထိန်းသိမ်းခြင်း၊
/// အချိန်ပြည့်ချိန်တွင် Sound, Voice Prompt (TTS) နှင့် Vibration ပေးသည့် Service။
abstract class TimerFeedbackBase {
  Future<void> setWakeLock(bool enabled);
  Future<void> notifyStepComplete({
    required String completedProduct,
    String? nextProduct,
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
  Future<void> dispose();
}

class TimerFeedbackService implements TimerFeedbackBase {
  final FlutterTts _tts = FlutterTts();
  final AudioPlayer _audioPlayer = AudioPlayer();
  bool _ttsInitialized = false;

  Future<void> _ensureTtsInit() async {
    if (_ttsInitialized) return;
    try {
      await _tts.setSpeechRate(0.48);
      await _tts.setPitch(1.0);
      _ttsInitialized = true;
    } catch (_) {
      // Test သို့မဟုတ် Platform မပံ့ပိုးသည့် အခြေအနေတွင် ကျော်သွားမည်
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
    } catch (_) {
      // Headless/Test ပတ်ဝန်းကျင်တွင် Error မတက်စေရန် ကိုင်တွယ်ခြင်း
    }
  }

  Future<void> _playAlertTone() async {
    try {
      await SystemSound.play(SystemSoundType.alert);
      await _audioPlayer.stop();
    } catch (_) {
      // Fallback silent
    }
  }

  Future<void> _triggerVibration({int durationMs = 450}) async {
    try {
      final hasVibrator = await Vibration.hasVibrator();
      if (hasVibrator == true) {
        await Vibration.vibrate(duration: durationMs);
      } else {
        await HapticFeedback.mediumImpact();
      }
    } catch (_) {
      // Ignore on unsupported platforms
    }
  }

  Future<void> _speak(String message) async {
    try {
      await _ensureTtsInit();
      await _tts.stop();
      await _tts.speak(message);
    } catch (_) {
      // Ignore on unsupported platforms
    }
  }

  @override
  Future<void> notifyStepComplete({
    required String completedProduct,
    String? nextProduct,
    required bool soundEnabled,
    required bool ttsEnabled,
    required bool vibrationEnabled,
  }) async {
    if (soundEnabled) {
      await _playAlertTone();
    }
    if (vibrationEnabled) {
      await _triggerVibration(durationMs: 350);
    }
    if (ttsEnabled) {
      final prompt = nextProduct != null
          ? '$completedProduct ပြီးပါပြီ။ နောက်တစ်ဆင့် $nextProduct ကို စတင်ပါ။'
          : '$completedProduct အဆင့် ပြီးဆုံးပါပြီ။';
      await _speak(prompt);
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
      await _playAlertTone();
    }
    if (vibrationEnabled) {
      await _triggerVibration(durationMs: 650);
    }
    if (ttsEnabled) {
      await _speak('$routineName Routine အောင်မြင်စွာ ပြီးဆုံးပါပြီ။');
    }
  }

  @override
  Future<void> dispose() async {
    try {
      await WakelockPlus.disable();
      await _tts.stop();
      await _audioPlayer.dispose();
    } catch (_) {
      // Ignore cleanup failures
    }
  }
}
