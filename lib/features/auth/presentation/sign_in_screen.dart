import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:speed_dial/core/error/app_exception.dart';
import 'package:speed_dial/core/widgets/error_view.dart';
import 'package:speed_dial/features/auth/application/auth_providers.dart';

class SignInScreen extends ConsumerWidget {
  const SignInScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final authAction = ref.watch(authControllerProvider);

    ref.listen(authControllerProvider, (_, next) {
      final error = next.error;
      if (error is AuthException && error.isCancelled) return;
      if (error != null) showErrorSnackBar(context, error);
    });

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            children: [
              const Spacer(),
              Container(
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.dialpad_rounded,
                  size: 64,
                  color: theme.colorScheme.onPrimaryContainer,
                ),
              ),
              const SizedBox(height: 32),
              Text('Speed Dial', style: theme.textTheme.displaySmall),
              const SizedBox(height: 12),
              Text(
                'One tap to reach the people who matter.\nYour list syncs across your devices.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
              const Spacer(),
              FilledButton.icon(
                onPressed: authAction.isLoading
                    ? null
                    : () =>
                        ref.read(authControllerProvider.notifier).signInWithGoogle(),
                icon: authAction.isLoading
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.login),
                label: Text(
                    authAction.isLoading ? 'Signing in…' : 'Continue with Google'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(56),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Only contacts you add to Speed Dial are stored in the cloud. '
                'Your full contact list never leaves this device.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
