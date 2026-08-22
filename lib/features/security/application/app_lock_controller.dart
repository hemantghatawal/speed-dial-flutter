import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:speed_dial/core/storage/shared_preferences_provider.dart';
import 'package:speed_dial/features/auth/application/auth_providers.dart';
import 'package:speed_dial/features/security/data/biometric_service.dart';
import 'package:speed_dial/features/security/data/pin_repository.dart';

final pinRepositoryProvider =
    Provider<PinRepository>((ref) => const PinRepository());

final biometricServiceProvider =
    Provider<BiometricService>((ref) => BiometricService());

final biometricsAvailableProvider =
    FutureProvider<bool>((ref) => ref.watch(biometricServiceProvider).isAvailable());

@immutable
class AppLockState {
  const AppLockState({
    required this.enabled,
    required this.biometricEnabled,
    required this.timeoutSeconds,
    required this.locked,
  });

  final bool enabled;
  final bool biometricEnabled;

  /// How long the app may stay in the background before it relocks.
  /// 0 = immediately.
  final int timeoutSeconds;
  final bool locked;

  AppLockState copyWith({
    bool? enabled,
    bool? biometricEnabled,
    int? timeoutSeconds,
    bool? locked,
  }) =>
      AppLockState(
        enabled: enabled ?? this.enabled,
        biometricEnabled: biometricEnabled ?? this.biometricEnabled,
        timeoutSeconds: timeoutSeconds ?? this.timeoutSeconds,
        locked: locked ?? this.locked,
      );
}

/// App lock lifecycle. Flags live in SharedPreferences (they are not
/// secrets — synchronous read keeps the router redirect simple); the PIN
/// hash itself lives in secure storage. Locks on cold start and on return
/// from background after the configured timeout.
class AppLockController extends Notifier<AppLockState>
    with WidgetsBindingObserver {
  static const _enabledKey = 'appLock.enabled';
  static const _biometricKey = 'appLock.biometric';
  static const _timeoutKey = 'appLock.timeoutSeconds';

  DateTime? _backgroundedAt;

  @override
  AppLockState build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    WidgetsBinding.instance.addObserver(this);
    ref.onDispose(() => WidgetsBinding.instance.removeObserver(this));

    // Secure logout: signing out wipes the PIN and disables the lock so the
    // next account doesn't inherit it.
    ref.listen(authStateProvider, (previous, next) {
      if (previous?.value != null && next.value == null) {
        _disableInternal();
      }
    });

    final enabled = prefs.getBool(_enabledKey) ?? false;
    return AppLockState(
      enabled: enabled,
      biometricEnabled: prefs.getBool(_biometricKey) ?? false,
      timeoutSeconds: prefs.getInt(_timeoutKey) ?? 60,
      locked: enabled,
    );
  }

  @override
  // ignore: avoid_renaming_method_parameters — `state` is taken by Notifier.
  void didChangeAppLifecycleState(AppLifecycleState lifecycle) {
    if (!state.enabled) return;
    switch (lifecycle) {
      case AppLifecycleState.paused || AppLifecycleState.hidden:
        _backgroundedAt ??= DateTime.now();
      case AppLifecycleState.resumed:
        final away = _backgroundedAt;
        _backgroundedAt = null;
        if (away != null &&
            DateTime.now().difference(away).inSeconds >=
                state.timeoutSeconds) {
          state = state.copyWith(locked: true);
        }
      default:
        break;
    }
  }

  Future<bool> unlockWithPin(String pin) async {
    final ok = await ref.read(pinRepositoryProvider).verify(pin);
    if (ok) state = state.copyWith(locked: false);
    return ok;
  }

  Future<bool> unlockWithBiometrics() async {
    if (!state.biometricEnabled) return false;
    final ok = await ref.read(biometricServiceProvider).authenticate();
    if (ok) state = state.copyWith(locked: false);
    return ok;
  }

  /// Sets a new PIN and turns the lock on (does not lock the current session).
  Future<void> enable(String pin) async {
    await ref.read(pinRepositoryProvider).setPin(pin);
    _flag(_enabledKey, true);
    state = state.copyWith(enabled: true);
  }

  /// Turning the lock off requires the current PIN.
  Future<bool> disable(String pin) async {
    if (!await ref.read(pinRepositoryProvider).verify(pin)) return false;
    await _disableInternal();
    return true;
  }

  Future<void> changePin(String currentPin, String newPin) async {
    if (!await ref.read(pinRepositoryProvider).verify(currentPin)) {
      throw ArgumentError('wrong pin');
    }
    await ref.read(pinRepositoryProvider).setPin(newPin);
  }

  void setBiometric(bool enabled) {
    _flag(_biometricKey, enabled);
    state = state.copyWith(biometricEnabled: enabled);
  }

  void setTimeout(int seconds) {
    ref.read(sharedPreferencesProvider).setInt(_timeoutKey, seconds);
    state = state.copyWith(timeoutSeconds: seconds);
  }

  Future<void> _disableInternal() async {
    await ref.read(pinRepositoryProvider).clear();
    _flag(_enabledKey, false);
    _flag(_biometricKey, false);
    state = state.copyWith(
        enabled: false, biometricEnabled: false, locked: false);
  }

  void _flag(String key, bool value) =>
      ref.read(sharedPreferencesProvider).setBool(key, value);
}

final appLockProvider =
    NotifierProvider<AppLockController, AppLockState>(AppLockController.new);
