import 'package:flutter/foundation.dart';

import 'package:speed_dial/features/speed_dial/domain/contact_label.dart';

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

  Map<String, dynamic> toMap() =>
      {'label': label, 'number': number, 'normalized': normalized};

  factory ContactPhone.fromMap(Map<String, dynamic> map) => ContactPhone(
        label: (map['label'] as String?) ?? 'phone',
        number: (map['number'] as String?) ?? '',
        normalized: (map['normalized'] as String?) ?? '',
      );

  @override
  bool operator ==(Object other) =>
      other is ContactPhone && other.normalized == normalized && other.label == label;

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
    this.labels = const {},
    this.notes,
    this.isFavorite = false,
    this.callCount = 0,
    this.lastCalledAt,
    this.createdAt,
    this.updatedAt,
  });

  /// Client-generated UUID — device contact IDs do not survive across devices.
  final String id;

  final String displayName;
  final String? nickname;
  final List<ContactPhone> phoneNumbers;

  /// Normalized form of the number dialed on tap. Always one of
  /// [phoneNumbers]' normalized values.
  final String preferredNumber;

  final Set<ContactLabel> labels;
  final String? notes;
  final bool isFavorite;
  final int callCount;
  final DateTime? lastCalledAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// Name shown on cards: nickname wins when set.
  String get shownName =>
      (nickname != null && nickname!.trim().isNotEmpty) ? nickname! : displayName;

  ContactPhone get preferredPhone => phoneNumbers.firstWhere(
        (p) => p.normalized == preferredNumber,
        orElse: () => phoneNumbers.first,
      );

  SpeedDialContact copyWith({
    String? displayName,
    String? nickname,
    List<ContactPhone>? phoneNumbers,
    String? preferredNumber,
    Set<ContactLabel>? labels,
    String? notes,
    bool? isFavorite,
    int? callCount,
    DateTime? lastCalledAt,
  }) {
    return SpeedDialContact(
      id: id,
      displayName: displayName ?? this.displayName,
      nickname: nickname ?? this.nickname,
      phoneNumbers: phoneNumbers ?? this.phoneNumbers,
      preferredNumber: preferredNumber ?? this.preferredNumber,
      labels: labels ?? this.labels,
      notes: notes ?? this.notes,
      isFavorite: isFavorite ?? this.isFavorite,
      callCount: callCount ?? this.callCount,
      lastCalledAt: lastCalledAt ?? this.lastCalledAt,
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
        'labels': labels.map((l) => l.id).toList(),
        'notes': notes,
        'isFavorite': isFavorite,
        'callCount': callCount,
        'lastCalledAt': lastCalledAt,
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
      preferredNumber: (map['preferredNumber'] as String?) ??
          (phones.isNotEmpty ? phones.first.normalized : ''),
      labels: ((map['labels'] as List?) ?? const [])
          .whereType<String>()
          .map(ContactLabel.fromId)
          .whereType<ContactLabel>()
          .toSet(),
      notes: map['notes'] as String?,
      isFavorite: (map['isFavorite'] as bool?) ?? false,
      callCount: (map['callCount'] as num?)?.toInt() ?? 0,
      lastCalledAt: _toDate(map['lastCalledAt']),
      createdAt: _toDate(map['createdAt']),
      updatedAt: _toDate(map['updatedAt']),
    );
  }

  static DateTime? _toDate(Object? value) {
    // Firestore returns Timestamp (duck-typed through toDate() to keep
    // cloud_firestore out of the domain layer); JSON backups use ISO-8601.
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
