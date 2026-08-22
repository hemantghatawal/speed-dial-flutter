import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:speed_dial/features/security/application/app_lock_controller.dart';
import 'package:speed_dial/features/security/presentation/pin_pad.dart';

/// Full-screen gate shown while the app is locked. Unlocking flips the lock
/// state and the router redirect returns the user to where they were headed.
class LockScreen extends ConsumerStatefulWidget {
  const LockScreen({super.key});

  @override
  ConsumerState<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends ConsumerState<LockScreen> {
  @override
  void initState() {
    super.initState();
    // Lead with the biometric prompt when it's enabled.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (ref.read(appLockProvider).biometricEnabled) {
        ref.read(appLockProvider.notifier).unlockWithBiometrics();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final biometric = ref.watch(appLockProvider).biometricEnabled;
    return PopScope(
      canPop: false,
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              child: PinPad(
                title: 'Speed Dial is locked',
                subtitle: 'Enter your PIN to continue',
                onSubmit: (pin) =>
                    ref.read(appLockProvider.notifier).unlockWithPin(pin),
                onBiometric: biometric
                    ? () => ref
                        .read(appLockProvider.notifier)
                        .unlockWithBiometrics()
                    : null,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
