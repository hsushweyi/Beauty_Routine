import 'package:flutter/material.dart';
import '../../services/security_service.dart';

/// NFR-4.1: 4-Digit PIN နှင့် Biometric (Fingerprint/FaceID) App Lock Screen ဖြစ်သည်။
class AppLockScreen extends StatefulWidget {
  final SecurityService securityService;
  final bool biometricEnabled;
  final VoidCallback onUnlocked;

  const AppLockScreen({
    super.key,
    required this.securityService,
    required this.biometricEnabled,
    required this.onUnlocked,
  });

  @override
  State<AppLockScreen> createState() => _AppLockScreenState();
}

class _AppLockScreenState extends State<AppLockScreen> {
  final _pinController = TextEditingController();
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.biometricEnabled) {
      _tryBiometric();
    }
  }

  @override
  void dispose() {
    _pinController.dispose();
    super.dispose();
  }

  Future<void> _tryBiometric() async {
    final available = await widget.securityService.isBiometricAvailable();
    if (!available) return;
    final ok = await widget.securityService.authenticateWithBiometric();
    if (ok && mounted) {
      widget.onUnlocked();
    }
  }

  void _verifyPin() {
    final pin = _pinController.text.trim();
    if (widget.securityService.verifyPin(pin)) {
      widget.onUnlocked();
    } else {
      setState(() => _error = 'PIN မမှန်ကန်ပါ။ ထပ်မံကြိုးစားပါ။');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.lock_outline_rounded, size: 64),
                const SizedBox(height: 16),
                Text(
                  'Skincare Routine App Lock',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                const Text('သင့် မှတ်တမ်းနှင့် ဓာတ်ပုံများကို ဖွင့်ရန် PIN ၄ လုံး ထည့်ပါ။'),
                const SizedBox(height: 20),
                TextField(
                  controller: _pinController,
                  keyboardType: TextInputType.number,
                  maxLength: 4,
                  obscureText: true,
                  textAlign: TextAlign.center,
                  decoration: InputDecoration(
                    labelText: '4-Digit PIN',
                    errorText: _error,
                    border: const OutlineInputBorder(),
                  ),
                  onSubmitted: (_) => _verifyPin(),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _verifyPin,
                    child: const Text('သော့ဖွင့်မည်'),
                  ),
                ),
                if (widget.biometricEnabled) ...[
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: _tryBiometric,
                    icon: const Icon(Icons.fingerprint),
                    label: const Text('Biometric ဖြင့် ဖွင့်မည်'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
