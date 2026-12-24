import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:speed_dial/app/presentation/splash_screen.dart';

void main() {
  testWidgets('launch logo remains centered on short and tall screens', (
    tester,
  ) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    for (final size in [const Size(360, 800), const Size(640, 280)]) {
      await tester.binding.setSurfaceSize(size);
      await tester.pumpWidget(const MaterialApp(home: SplashScreen()));
      await tester.pumpAndSettle();
      expect(find.text('Speed Dial'), findsOneWidget);
      expect(tester.getCenter(find.byType(Image)), size.center(Offset.zero));
      expect(tester.takeException(), isNull);
    }
  });
}
