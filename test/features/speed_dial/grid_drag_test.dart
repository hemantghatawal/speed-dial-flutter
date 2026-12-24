import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:speed_dial/features/auth/application/auth_providers.dart';
import 'package:speed_dial/features/speed_dial/application/speed_dial_actions.dart';
import 'package:speed_dial/features/speed_dial/application/speed_dial_providers.dart';
import 'package:speed_dial/features/speed_dial/domain/speed_dial_contact.dart';
import 'package:speed_dial/features/speed_dial/domain/speed_dial_repository.dart';
import 'package:speed_dial/features/speed_dial/presentation/draggable_contact.dart';

class _Order implements OrderingRepository {
  final writes = <List<String>>[];
  @override
  Future<void> setOrder(String uid, List<String> ids) async => writes.add(ids);
  @override
  Stream<List<String>> watchOrder(String uid) => Stream.value([]);
}

void main() {
  test(
    'moving an ID inserts it at the target index with a single write',
    () async {
      final order = _Order();
      final container = ProviderContainer(
        overrides: [
          currentUidProvider.overrideWithValue('test'),
          orderingRepositoryProvider.overrideWithValue(order),
          orderedContactsProvider.overrideWithValue(
            AsyncData([
              for (final id in ['a', 'b', 'c'])
                SpeedDialContact(
                  id: id,
                  displayName: id,
                  phoneNumbers: const [],
                  preferredNumber: '',
                ),
            ]),
          ),
        ],
      );
      addTearDown(container.dispose);
      final actions = container.read(speedDialActionsProvider);
      await actions.move('a', 'c');
      await actions.move('a', 'a');
      await actions.move('gone', 'b');
      expect(order.writes, [
        ['b', 'c', 'a'],
      ]);
      await actions.move('c', 'a');
      expect(order.writes.last, ['c', 'a', 'b']);
    },
  );
  for (final columns in [1, 2, 3]) {
    testWidgets('tap, hold, drag and edge scrolling in $columns columns', (
      tester,
    ) async {
      final moves = <String>[];
      var taps = 0;
      var options = 0;
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 300,
              height: 520,
              child: GridView.builder(
                controller: controller,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                ),
                itemCount: 40,
                itemBuilder: (_, i) => DraggableContact(
                  id: '$i',
                  onMove: (from, to) => moves.add('$from-$to'),
                  onOptions: () => options++,
                  child: Material(
                    child: InkWell(
                      onTap: () => taps++,
                      child: Center(child: Text('$i')),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      final start = tester.getCenter(find.text('0'));
      final end = tester.getCenter(find.text('1'));
      await tester.tapAt(start);
      await tester.longPressAt(start);
      await tester.pumpAndSettle();
      expect(taps, 1);
      expect(options, 1);
      final drag = await tester.startGesture(start);
      await tester.pump(const Duration(milliseconds: 600));
      await drag.moveTo(end);
      await tester.pump();
      await drag.up();
      await tester.pumpAndSettle();
      expect(moves, ['0-1']);
      final scroll = await tester.startGesture(start);
      await tester.pump(const Duration(milliseconds: 600));
      await scroll.moveTo(const Offset(50, 516));
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(controller.offset, greaterThan(0));
      await scroll.moveTo(const Offset(50, 320));
      await tester.pump();
      await scroll.up();
      await tester.pumpAndSettle();
      expect(moves.length, 2);
      expect(options, 1);
      expect(taps, 1);
    });
  }
}
