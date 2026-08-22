import 'dart:async';

/// Coalesces rapid successive calls into one, used to keep Firestore writes
/// flat during drag-reorders and slider changes.
class Debouncer {
  Debouncer(this.duration);

  final Duration duration;
  Timer? _timer;

  void call(void Function() action) {
    _timer?.cancel();
    _timer = Timer(duration, action);
  }

  /// Runs any pending action immediately (e.g. before sign-out).
  void flush(void Function() action) {
    if (_timer?.isActive ?? false) {
      _timer!.cancel();
      action();
    }
  }

  void dispose() => _timer?.cancel();
}
