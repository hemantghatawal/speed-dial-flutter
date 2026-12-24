import 'package:flutter/foundation.dart';

/// One phone number belonging to a speed dial contact.
@immutable
class ContactPhone {
  const ContactPhone({
    required this.label,
    required this.number,
    required this.normalized,
  });

  /// Device-provided label ("mobile", "home", ...). Free text.
  final String label;

  /// Number as the user sees it.
  final String number;

  /// Canonical digits form used for equality, search and wa.me.
  final String normalized;

  Map<String, dynamic> toMap() => {
    'label': label,
    'number': number,
    'normalized': normalized,
  };

  factory ContactPhone.fromMap(Map<String, dynamic> map) => ContactPhone(
    label: (map['label'] as String?) ?? 'phone',
    number: (map['number'] as String?) ?? '',
    normalized: (map['normalized'] as String?) ?? '',
  );

  @override
  bool operator ==(Object other) =>
      other is ContactPhone &&
      other.normalized == normalized &&
      other.label == label;

  @override
  int get hashCode => Object.hash(label, normalized);
}

/// A cloud-synced speed dial entry. This is the only contact data that ever
/// leaves the device — always a single, explicitly user-selected contact.
@immutable
class SpeedDialContact {
  const SpeedDialContact({
    required this.id,
    required this.displayName,
    required this.phoneNumbers,
    required this.preferredNumber,
    this.nickname,
    this.restoredPhoto,
    this.customPhoto,
    this.notes,
    this.isFavorite = false,
    this.createdAt,
    this.updatedAt,
  });

  /// Client-generated UUID — device contact IDs do not survive across devices.
  final String id;

  final String displayName;
  final String? nickname;
  final Uint8List? restoredPhoto;

  /// A portrait explicitly chosen in Shighra Sampark, separate from device contacts.
  final Uint8List? customPhoto;

  Uint8List? portrait(Uint8List? devicePhoto) =>
      customPhoto ?? devicePhoto ?? restoredPhoto;
  final List<ContactPhone> phoneNumbers;

  /// Normalized form of the number dialed on tap. Always one of
  /// [phoneNumbers]' normalized values.
  final String preferredNumber;

  final String? notes;
  final bool isFavorite;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// Name shown on cards: nickname wins when set.
  String get shownName => (nickname != null && nickname!.trim().isNotEmpty)
      ? nickname!
      : displayName;

  ContactPhone get preferredPhone => phoneNumbers.firstWhere(
    (p) => p.normalized == preferredNumber,
    orElse: () => phoneNumbers.first,
  );

  SpeedDialContact copyWith({
    String? displayName,
    String? nickname,
    Uint8List? restoredPhoto,
    Uint8List? Function()? customPhoto,
    List<ContactPhone>? phoneNumbers,
    String? preferredNumber,
    String? notes,
    bool? isFavorite,
  }) {
    return SpeedDialContact(
      id: id,
      displayName: displayName ?? this.displayName,
      nickname: nickname ?? this.nickname,
      restoredPhoto: restoredPhoto ?? this.restoredPhoto,
      customPhoto: customPhoto == null ? this.customPhoto : customPhoto(),
      phoneNumbers: phoneNumbers ?? this.phoneNumbers,
      preferredNumber: preferredNumber ?? this.preferredNumber,
      notes: notes ?? this.notes,
      isFavorite: isFavorite ?? this.isFavorite,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  /// Firestore payload. Timestamps (`createdAt`/`updatedAt`) are set by the
  /// repository with server timestamps, not serialized here.
  Map<String, dynamic> toMap() => {
    'displayName': displayName,
    'nickname': nickname,
    'phoneNumbers': phoneNumbers.map((p) => p.toMap()).toList(),
    'preferredNumber': preferredNumber,
    'notes': notes,
    'isFavorite': isFavorite,
  };

  factory SpeedDialContact.fromMap(String id, Map<String, dynamic> map) {
    final phones = ((map['phoneNumbers'] as List?) ?? const [])
        .whereType<Map>()
        .map((m) => ContactPhone.fromMap(Map<String, dynamic>.from(m)))
        .where((p) => p.normalized.isNotEmpty)
        .toList();
    return SpeedDialContact(
      id: id,
      displayName: (map['displayName'] as String?) ?? 'Unknown',
      nickname: map['nickname'] as String?,
      phoneNumbers: phones,
      preferredNumber:
          (map['preferredNumber'] as String?) ??
          (phones.isNotEmpty ? phones.first.normalized : ''),
      notes: map['notes'] as String?,
      isFavorite: (map['isFavorite'] as bool?) ?? false,
      createdAt: _toDate(map['createdAt']),
      updatedAt: _toDate(map['updatedAt']),
    );
  }

  static DateTime? _toDate(Object? value) {
    // Firestore returns Timestamp (duck-typed through toDate() to keep
    // cloud_firestore out of the domain layer).
    if (value == null) return null;
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    try {
      return (value as dynamic).toDate() as DateTime?;
    } catch (_) {
      return null;
    }
  }
}
