import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// True when the device reports no network. Drives the offline banner —
/// the app itself keeps working from the Firestore cache.
final isOfflineProvider = StreamProvider<bool>((ref) {
  return Connectivity().onConnectivityChanged.map(
        (results) =>
            results.isEmpty ||
            results.every((r) => r == ConnectivityResult.none),
      );
});
