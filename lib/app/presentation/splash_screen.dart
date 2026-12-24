import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Continue the native launch screen until the router resolves sign-in.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: const Color(0xFF103B46),
        body: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: SizedBox.square(
              dimension: 320,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Image.asset(
                    'assets/brand/logo.png',
                    width: 192,
                    height: 192,
                    excludeFromSemantics: true,
                  ),
                  const Positioned(
                    top: 252,
                    left: 16,
                    right: 16,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text.rich(
                        TextSpan(
                          text: 'Speed ',
                          children: [
                            TextSpan(
                              text: 'Dial',
                              style: TextStyle(color: Color(0xFF6AF5B2)),
                            ),
                          ],
                        ),
                        style: TextStyle(
                          fontSize: 34,
                          height: 1.1,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -1,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
