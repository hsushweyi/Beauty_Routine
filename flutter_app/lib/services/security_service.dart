import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../constants/api_endpoints.dart';

/// NFR-4.1: 4-digit PIN (SHA-256 Hash) နှင့် Biometric (Fingerprint/FaceID)
/// App Lock ကို စီမံခန့်ခွဲပေးသည့် Security Service ဖြစ်သည်။
class SecurityService {
  final SharedPreferences _prefs;
  final LocalAuthentication _localAuth;

  SecurityService(this._prefs, {LocalAuthentication? localAuth})
      : _localAuth = localAuth ?? LocalAuthentication();

  static String hashPin(String pin) {
    final bytes = utf8.encode('beauty_routine_salt_v1:$pin');
    return sha256.convert(bytes).toString();
  }

  bool hasPinConfigured() {
    final hash = _prefs.getString(StorageKeys.pinHash);
    return hash != null && hash.isNotEmpty;
  }

  /// ဂဏန်း ၄ လုံးပါ PIN ကို Hash လုပ်၍ သိမ်းဆည်းသည်။
  Future<void> setPin(String pin) async {
    if (!RegExp(r'^\d{4}$').hasMatch(pin)) {
      throw ArgumentError('PIN သည် ဂဏန်း ၄ လုံး ဖြစ်ရပါမည်။');
    }
    await _prefs.setString(StorageKeys.pinHash, hashPin(pin));
  }

  /// ထည့်သွင်းသော PIN မှန်/မမှန် စစ်ဆေးသည်။
  bool verifyPin(String pin) {
    final stored = _prefs.getString(StorageKeys.pinHash);
    if (stored == null || stored.isEmpty) return false;
    return stored == hashPin(pin);
  }

  Future<void> clearPin() async {
    await _prefs.remove(StorageKeys.pinHash);
  }

  Future<bool> isBiometricAvailable() async {
    try {
      final canCheck = await _localAuth.canCheckBiometrics;
      final isSupported = await _localAuth.isDeviceSupported();
      return canCheck && isSupported;
    } catch (_) {
      return false;
    }
  }

  Future<bool> authenticateWithBiometric() async {
    try {
      return await _localAuth.authenticate(
        localizedReason: 'သင့် Skincare မှတ်တမ်းများကို ဖွင့်ရန် အတည်ပြုပါ',
        options: const AuthenticationOptions(
          biometricOnly: true,
          stickyAuth: true,
        ),
      );
    } catch (_) {
      return false;
    }
  }
}
