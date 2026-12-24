import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:speed_dial/core/error/app_exception.dart';
import 'package:speed_dial/features/auth/application/auth_providers.dart';
import 'package:speed_dial/features/backup/data/cloud_backup_repository.dart';
import 'package:speed_dial/features/contacts/application/contact_photos.dart';
import 'package:speed_dial/features/contacts/application/contact_picker_providers.dart';
import 'package:speed_dial/features/settings/application/preferences_providers.dart';
import 'package:speed_dial/features/speed_dial/application/speed_dial_providers.dart';

final backupRepositoryProvider = Provider<CloudBackupRepository>((ref) {
  final uid = ref.watch(currentUidProvider);
  if (uid == null) throw const AuthException('Sign in to use cloud backup.');
  return CloudBackupRepository(ref.watch(firestoreProvider), uid);
});

final backupStatusProvider = StreamProvider.autoDispose<BackupStatus?>(
  (ref) => ref.watch(backupRepositoryProvider).watchStatus(),
);

final backupControllerProvider = Provider<BackupController>(
  BackupController.new,
);

class BackupController {
  BackupController(this.ref);
  final Ref ref;

  Future<CloudBackup> capture() async {
    final devices = await ref.refresh(deviceContactsProvider.future);
    final contacts = await ref.read(speedDialContactsProvider.future);
    final order = await ref.read(contactOrderProvider.future);
    return CloudBackup.capture(
      reconcileOrder(contacts, order),
      ref.read(preferencesProvider),
      indexContactPhotos(devices),
    );
  }

  Future<void> commit(
    CloudBackupRepository repo,
    CloudBackup backup, {
    required bool restore,
  }) async {
    if (!identical(repo, ref.read(backupRepositoryProvider))) {
      throw const AuthException('Account changed. Please try again.');
    }
    if (!restore) return repo.save(backup);
    await repo.restore(backup);
    if (ref.mounted && ref.read(currentUidProvider) == repo.user.id) {
      ref.read(preferencesProvider.notifier).applyRestored(backup.preferences);
    }
  }
}
