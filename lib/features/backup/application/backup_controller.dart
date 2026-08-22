import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

import 'package:speed_dial/core/error/app_exception.dart';
import 'package:speed_dial/features/auth/application/auth_providers.dart';
import 'package:speed_dial/features/backup/data/backup_codec.dart';
import 'package:speed_dial/features/settings/application/preferences_providers.dart';
import 'package:speed_dial/features/speed_dial/application/speed_dial_providers.dart';

final backupCodecProvider = Provider<BackupCodec>((ref) => const BackupCodec());

/// Export via the system share sheet, import via the system file picker.
class BackupController {
  BackupController(this._ref);

  final Ref _ref;

  /// Serializes the current speed dial + preferences and opens the share
  /// sheet. Returns the number of contacts exported.
  Future<int> export() async {
    final contacts = _ref.read(orderedContactsProvider).value ?? const [];
    if (contacts.isEmpty) {
      throw const ValidationException('Nothing to export yet');
    }
    final json = _ref.read(backupCodecProvider).encode(
          BackupData(
            contacts: contacts,
            order: contacts.map((c) => c.id).toList(),
            preferences: _ref.read(preferencesProvider),
          ),
        );
    final stamp = DateFormat('yyyy-MM-dd').format(DateTime.now());
    await SharePlus.instance.share(
      ShareParams(
        files: [
          XFile.fromData(
            utf8.encode(json),
            mimeType: 'application/json',
          ),
        ],
        fileNameOverrides: ['speed_dial_backup_$stamp.json'],
        subject: 'Speed Dial backup',
      ),
    );
    return contacts.length;
  }

  /// Lets the user pick a backup file and returns its parsed content for
  /// preview. Null when the picker is dismissed.
  Future<BackupData?> pickAndParse() async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
    );
    final path = result?.files.single.path;
    if (path == null) return null;
    final source = await File(path).readAsString();
    return _ref.read(backupCodecProvider).decode(source);
  }

  /// Applies a parsed backup. [replace] wipes entries not in the file;
  /// merge keeps them. Restores ordering and (when present) preferences.
  Future<void> apply(BackupData data, {required bool replace}) async {
    final uid = _ref.read(currentUidProvider);
    if (uid == null) throw const AuthException('Not signed in');

    await _ref
        .read(speedDialRepositoryProvider)
        .importContacts(uid, data.contacts, replace: replace);

    if (replace || data.order.isNotEmpty) {
      final existingOrder = _ref.read(contactOrderProvider).value ?? const [];
      final restored = replace
          ? data.order
          : [
              ...existingOrder,
              ...data.order.where((id) => !existingOrder.contains(id)),
            ];
      await _ref.read(orderingRepositoryProvider).setOrder(uid, restored);
    }

    final prefs = data.preferences;
    if (prefs != null && replace) {
      _ref.read(preferencesProvider.notifier).update((_) => prefs);
    }
  }
}

final backupControllerProvider =
    Provider<BackupController>(BackupController.new);
