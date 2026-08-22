import 'package:flutter/foundation.dart';

/// A read-only view of a device contact, used only inside the picker.
/// Never persisted and never uploaded.
@immutable
class DeviceContact {
  const DeviceContact({
    required this.id,
    required this.displayName,
    required this.phones,
    this.thumbnail,
  });

  final String id;
  final String displayName;
  final List<DevicePhone> phones;
  final Uint8List? thumbnail;
}

@immutable
class DevicePhone {
  const DevicePhone({required this.label, required this.number});

  final String label;
  final String number;
}
