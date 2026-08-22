import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:quick_actions/quick_actions.dart';

import 'package:speed_dial/app/router/app_router.dart';
import 'package:speed_dial/features/history/application/history_providers.dart';
import 'package:speed_dial/features/speed_dial/application/speed_dial_providers.dart';
import 'package:speed_dial/features/speed_dial/domain/speed_dial_contact.dart';

const _prefix = 'contact-';

/// Long-press-app-icon shortcuts for the top contacts (most called, falling
/// back to grid order). Watched from the app root; re-publishes whenever the
/// underlying data changes. Tapping a shortcut deep-links to the contact,
/// still honoring the app lock via the normal router redirect.
final quickActionsSyncProvider = Provider<void>((ref) {
  const quickActions = QuickActions();

  quickActions.initialize((type) {
    if (type.startsWith(_prefix)) {
      final id = type.substring(_prefix.length);
      ref.read(routerProvider).push('/speed-dial/$id');
    }
  });

  final mostCalled = ref.watch(mostCalledProvider).value ?? const [];
  final ordered = ref.watch(orderedContactsProvider).value ?? const [];
  final top = <SpeedDialContact>[
    ...mostCalled,
    ...ordered.where((c) => !mostCalled.contains(c)),
  ].take(4).toList();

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
