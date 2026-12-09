import 'dart:async';

import 'package:bh_hub/controllers/rooms_controller.dart';
import 'package:bh_hub/models/room.dart';
import 'package:flutter_test/flutter_test.dart';

Room _room(double balance) => Room(
  id: 'r1',
  ownerId: 'owner',
  name: 'Room 1',
  tenantName: 'Ana',
  tenantEmail: null,
  monthlyRent: 5000,
  moveInDate: DateTime(2026, 10, 1),
  dueDate: DateTime(2026, 11, 1),
  balance: balance,
  rentBalance: balance,
  nextRentChargeDate: DateTime(2027, 1, 1),
);

void main() {
  test(
    'legacy rent schedules are checked even when the next date is future',
    () async {
      var chargeAttempts = 0;
      final room = _room(5000);
      final controller = RoomsController(
        Stream.value([room]),
        chargeRent: (_) async {
          chargeAttempts++;
        },
      );
      addTearDown(controller.dispose);

      await Future<void>.delayed(Duration.zero);

      expect(chargeAttempts, 1);
    },
  );

  test('failed rent updates are exposed to the UI', () async {
    final controller = RoomsController(
      Stream.value([_room(5000)]),
      chargeRent: (_) async => throw StateError('permission denied'),
    );
    addTearDown(controller.dispose);

    await Future<void>.delayed(Duration.zero);

    expect(controller.rentError, contains('Firestore rules'));
  });

  test('reload waits for and publishes the latest room snapshot', () async {
    final stream = StreamController<List<Room>>.broadcast(sync: true);
    final controller = RoomsController(stream.stream);
    addTearDown(controller.dispose);
    addTearDown(stream.close);

    stream.add([_room(5000)]);
    expect(controller.rooms.single.balance, 5000);

    final reloading = controller.reload();
    await Future<void>.delayed(Duration.zero);
    stream.add([_room(15000)]);
    await reloading;

    expect(controller.rooms.single.balance, 15000);
  });
}
