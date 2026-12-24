import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:quick_actions/quick_actions.dart';

import 'package:speed_dial/app/router/app_router.dart';
import 'package:speed_dial/features/speed_dial/application/speed_dial_providers.dart';

const _prefix = 'contact-';

final quickActionsSyncProvider = Provider<void>((ref) {
  const quickActions = QuickActions();

  quickActions.initialize((type) {
    if (type.startsWith(_prefix)) {
      final id = type.substring(_prefix.length);
      ref.read(routerProvider).push('/speed-dial/$id');
    }
  });

  final ordered = ref.watch(orderedContactsProvider).value ?? const [];
  final top = ordered.take(4);
  if (top.isEmpty) {
    quickActions.clearShortcutItems();
    return;
  }
  quickActions.setShortcutItems([
    for (final contact in top)
      ShortcutItem(
        type: '$_prefix${contact.id}',
        localizedTitle: contact.shownName,
      ),
  ]);
});
