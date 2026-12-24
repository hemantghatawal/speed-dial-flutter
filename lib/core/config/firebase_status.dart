import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Bootstrap enables Firebase only after initialization succeeds.
final firebaseReadyProvider = Provider<bool>((ref) => false);
