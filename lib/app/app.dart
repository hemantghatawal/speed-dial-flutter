import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:speed_dial/app/router/app_router.dart';
import 'package:speed_dial/app/theme/app_theme.dart';
import 'package:speed_dial/features/settings/application/preferences_providers.dart';
import 'package:speed_dial/features/widgets_platform/application/quick_actions_service.dart';
import 'package:speed_dial/core/config/firebase_status.dart';

class SpeedDialApp extends ConsumerWidget {
  const SpeedDialApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    // Keep launcher shortcuts in sync with the top contacts.
    if (ref.watch(firebaseReadyProvider)) {
      ref.watch(quickActionsSyncProvider);
    }
    final themeMode =
        ref.watch(preferencesProvider.select((p) => p.themeMode));
    final accent =
        ref.watch(preferencesProvider.select((p) => p.accentColor));
    final fontScale =
        ref.watch(preferencesProvider.select((p) => p.fontScale));

    final seed = accent == null ? null : Color(accent);

    return DynamicColorBuilder(
      builder: (lightDynamic, darkDynamic) => MaterialApp.router(
        title: 'Speed Dial',
        debugShowCheckedModeBanner: false,
        themeMode: themeMode,
        theme: AppTheme.light(seed: seed, dynamicScheme: lightDynamic),
        darkTheme: AppTheme.dark(seed: seed, dynamicScheme: darkDynamic),
        routerConfig: router,
        builder: (context, child) {
          // User font-scale preference stacks on top of the OS text scaling.
          final media = MediaQuery.of(context);
          final osScale = media.textScaler.scale(1.0);
          return MediaQuery(
            data: media.copyWith(
              textScaler:
                  TextScaler.linear((osScale * fontScale).clamp(0.7, 2.2)),
            ),
            child: child ?? const SizedBox.shrink(),
          );
        },
      ),
    );
  }
}
