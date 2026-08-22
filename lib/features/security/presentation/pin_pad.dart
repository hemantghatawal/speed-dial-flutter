import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const int kPinLength = 4;

/// Reusable 4-digit PIN pad with dots, used by the lock screen and PIN
/// setup. [onSubmit] returns whether the PIN was accepted; a rejected PIN
/// shakes and clears.
class PinPad extends StatefulWidget {
  const PinPad({
    super.key,
    required this.title,
    required this.onSubmit,
    this.subtitle,
    this.onBiometric,
  });

  final String title;
  final String? subtitle;
  final Future<bool> Function(String pin) onSubmit;

  /// When set, shows a fingerprint key on the pad.
  final VoidCallback? onBiometric;

  @override
  State<PinPad> createState() => _PinPadState();
}

class _PinPadState extends State<PinPad> with SingleTickerProviderStateMixin {
  String _entered = '';
  bool _checking = false;
  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 400),
  );

  @override
  void dispose() {
    _shake.dispose();
    super.dispose();
  }

  Future<void> _append(String digit) async {
    if (_checking || _entered.length >= kPinLength) return;
    setState(() => _entered += digit);
    if (_entered.length == kPinLength) {
      setState(() => _checking = true);
      final ok = await widget.onSubmit(_entered);
      if (!mounted) return;
      if (!ok) {
        HapticFeedback.vibrate();
        await _shake.forward(from: 0);
      }
      if (mounted) {
        setState(() {
          _entered = '';
          _checking = false;
        });
      }
    }
  }

  void _backspace() {
    if (_entered.isNotEmpty) {
      setState(
          () => _entered = _entered.substring(0, _entered.length - 1));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.lock_outline, size: 40, color: theme.colorScheme.primary),
        const SizedBox(height: 16),
        Text(widget.title, style: theme.textTheme.titleLarge),
        if (widget.subtitle != null) ...[
          const SizedBox(height: 4),
          Text(
            widget.subtitle!,
            style: theme.textTheme.bodyMedium
                ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            textAlign: TextAlign.center,
          ),
        ],
        const SizedBox(height: 24),
        AnimatedBuilder(
          animation: _shake,
          builder: (context, child) {
            final t = _shake.value;
            // Damped horizontal shake on wrong PIN.
            final dx = t == 0 ? 0.0 : (1 - t) * 12 * (t * 40 % 2 == 0 ? 1 : -1);
            return Transform.translate(offset: Offset(dx, 0), child: child);
          },
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < kPinLength; i++)
                Container(
                  width: 16,
                  height: 16,
                  margin: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i < _entered.length
                        ? theme.colorScheme.primary
                        : theme.colorScheme.surfaceContainerHighest,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 32),
        for (final row in const [
          ['1', '2', '3'],
          ['4', '5', '6'],
          ['7', '8', '9'],
        ])
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [for (final d in row) _key(d)],
          ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            widget.onBiometric != null
                ? _iconKey(Icons.fingerprint, widget.onBiometric!)
                : const SizedBox(width: 88),
            _key('0'),
            _iconKey(Icons.backspace_outlined, _backspace),
          ],
        ),
      ],
    );
  }

  Widget _key(String digit) => Padding(
        padding: const EdgeInsets.all(6),
        child: SizedBox(
          width: 76,
          height: 64,
          child: FilledButton.tonal(
            onPressed: () => _append(digit),
            style: FilledButton.styleFrom(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20)),
            ),
            child: Text(digit,
                style: Theme.of(context).textTheme.headlineSmall),
          ),
        ),
      );

  Widget _iconKey(IconData icon, VoidCallback onTap) => Padding(
        padding: const EdgeInsets.all(6),
        child: SizedBox(
          width: 76,
          height: 64,
          child: TextButton(
            onPressed: onTap,
            child: Icon(icon, size: 28),
          ),
        ),
      );
}
