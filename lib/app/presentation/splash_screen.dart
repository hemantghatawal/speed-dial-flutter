import 'package:flutter/material.dart';

/// Shown only while the first auth event is in flight (usually <100 ms).
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: CircularProgressIndicator()),
    );
  }
}
