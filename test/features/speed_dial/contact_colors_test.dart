import 'package:flutter_test/flutter_test.dart';
import 'package:speed_dial/features/speed_dial/presentation/contact_colors.dart';

void main() {
  test('colors stay distinct, readable and stable when reordered', () {
    // Aa and BB intentionally generate the same initial seed.
    final ids = ['Aa', 'BB', for (var i = 0; i < 500; i++) 'contact-$i'];
    final colors = contactColors(ids);
    expect(
      colors.values.map((c) => c.toARGB32()).toSet(),
      hasLength(ids.length),
    );
    expect(colors, contactColors(ids.reversed));
    for (final color in colors.values) {
      expect(
        1.05 / (color.computeLuminance() + 0.05),
        greaterThanOrEqualTo(4.5),
      );
    }
  });
}
