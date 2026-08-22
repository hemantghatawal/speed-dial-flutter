import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:speed_dial/features/security/application/app_lock_controller.dart';
import 'package:speed_dial/features/security/presentation/pin_pad.dart';

/// Two-step PIN creation: enter, then confirm. Used both for first-time
/// enablement and for changing the PIN ([currentPin] set = change flow).
class PinSetupScreen extends ConsumerStatefulWidget {
  const PinSetupScreen({super.key, this.currentPin});

  final String? currentPin;

  @override
  ConsumerState<PinSetupScreen> createState() => _PinSetupScreenState();
}

class _PinSetupScreenState extends ConsumerState<PinSetupScreen> {
  String? _firstEntry;

  @override
  Widget build(BuildContext context) {
    final confirming = _firstEntry != null;
    return Scaffold(
      appBar: AppBar(title: const Text('App lock')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            child: PinPad(
              key: ValueKey(confirming),
              title: confirming ? 'Confirm your PIN' : 'Choose a 4-digit PIN',
              subtitle: confirming
                  ? 'Enter the same PIN again'
                  : 'You will need it every time you open the app',
              onSubmit: _handle,
            ),
          ),
        ),
      ),
    );
  }

  Future<bool> _handle(String pin) async {
    if (_firstEntry == null) {
      setState(() => _firstEntry = pin);
      return true;
    }
    if (pin != _firstEntry) {
      setState(() => _firstEntry = null);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("PINs didn't match — try again")),
        );
      }
      return false;
    }
    final notifier = ref.read(appLockProvider.notifier);
    if (widget.currentPin != null) {
      await notifier.changePin(widget.currentPin!, pin);
    } else {
      await notifier.enable(pin);
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(widget.currentPin != null
                ? 'PIN changed'
                : 'App lock enabled')),
      );
      context.pop();
    }
    return true;
  }
}
