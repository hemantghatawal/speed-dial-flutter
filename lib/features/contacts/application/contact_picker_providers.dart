import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:speed_dial/features/contacts/data/device_contacts_repository.dart';
import 'package:speed_dial/features/contacts/domain/device_contact.dart';
import 'package:speed_dial/features/permissions/application/permission_providers.dart';

final deviceContactsRepositoryProvider =
    Provider<DeviceContactsRepository>((ref) => const DeviceContactsRepository());

/// Device contacts, only loaded once permission is granted. Invalidated when
/// permission state changes.
final deviceContactsProvider = FutureProvider<List<DeviceContact>>((ref) async {
  final permission = await ref.watch(contactsPermissionProvider.future);
  if (permission != ContactsPermission.granted) return const [];
  return ref.watch(deviceContactsRepositoryProvider).getContacts();
});
