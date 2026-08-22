import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';

enum ContactsPermission { granted, denied, permanentlyDenied }

/// Contacts permission state. Screens call [refresh] after returning from
/// the system dialog or app settings.
class ContactsPermissionNotifier
    extends AsyncNotifier<ContactsPermission> {
  @override
  Future<ContactsPermission> build() async =>
      _map(await Permission.contacts.status);

  Future<ContactsPermission> request() async {
    final result = _map(await Permission.contacts.request());
    state = AsyncData(result);
    return result;
  }

  Future<void> refresh() async {
    state = AsyncData(_map(await Permission.contacts.status));
  }

  Future<void> openSettings() => openAppSettings();

  ContactsPermission _map(PermissionStatus status) => switch (status) {
        PermissionStatus.granted || PermissionStatus.limited =>
          ContactsPermission.granted,
        PermissionStatus.permanentlyDenied =>
          ContactsPermission.permanentlyDenied,
        _ => ContactsPermission.denied,
      };
}

final contactsPermissionProvider =
    AsyncNotifierProvider<ContactsPermissionNotifier, ContactsPermission>(
        ContactsPermissionNotifier.new);
