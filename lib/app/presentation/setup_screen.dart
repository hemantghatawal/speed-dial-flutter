import 'package:flutter/material.dart';

/// Shown when the app is built without a real Firebase configuration, so a
/// fresh checkout runs instead of crashing. Disappears once
/// `flutterfire configure` has generated lib/firebase_options.dart.
class SetupScreen extends StatelessWidget {
  const SetupScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Firebase setup required')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Icon(Icons.local_fire_department_outlined,
              size: 64, color: theme.colorScheme.primary),
          const SizedBox(height: 24),
          Text(
            'This build is not connected to a Firebase project yet.',
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 16),
          const Text('To finish setup:'),
          const SizedBox(height: 8),
          const _Step(1, 'Create a Firebase project at console.firebase.google.com'),
          const _Step(2, 'Enable Google sign-in under Authentication'),
          const _Step(3, 'Create a Cloud Firestore database'),
          const _Step(4, 'Run: dart pub global activate flutterfire_cli'),
          const _Step(5, 'Run: flutterfire configure'),
          const _Step(6, 'Add your debug SHA-1 to the Android app in Firebase, '
              'then rebuild'),
          const SizedBox(height: 16),
          Text(
            'See README.md for the full walkthrough.',
            style: theme.textTheme.bodyMedium
                ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step(this.number, this.text);

  final int number;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(radius: 12, child: Text('$number', style: const TextStyle(fontSize: 12))),
          const SizedBox(width: 12),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}
