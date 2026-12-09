import 'package:bh_hub/logic/rent_calculator.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:bh_hub/models/room.dart';
import 'package:bh_hub/models/room_balance.dart';
import 'package:flutter_test/flutter_test.dart';

Room _room({double rent = 0, double utilities = 0, DateTime? utilityDue}) =>
    Room(
      id: 'r1',
      ownerId: 'owner',
      name: 'Room 1',
      tenantName: 'Ana',
      tenantEmail: null,
      monthlyRent: 5000,
      moveInDate: DateTime(2026, 11, 15),
      dueDate: DateTime(2026, 12, 15),
      balance: rent + utilities,
      rentBalance: rent,
      electricBalance: utilities,
      utilityDueDate: utilityDue,
    );

void main() {
  final now = DateTime(2026, 12, 7);
  monthlyRentTests();

  test('next due date ignores a part that is already paid', () {
    final room = _room(utilities: 400, utilityDue: DateTime(2026, 12, 20));
    expect(room.nextDueDate, DateTime(2026, 12, 20));
  });

  test('next due date is the earliest unpaid due date', () {
    final room = _room(
      rent: 5000,
      utilities: 400,
      utilityDue: DateTime(2026, 12, 10),
    );
    expect(room.nextDueDate, DateTime(2026, 12, 10));
  });

  test('late rent is overdue even when utilities are due later', () {
    final room = Room(
      id: 'r1',
      ownerId: 'owner',
      name: 'Room 1',
      tenantName: 'Ana',
      tenantEmail: null,
      monthlyRent: 5000,
      moveInDate: DateTime(2026, 10, 1),
      dueDate: DateTime(2026, 12, 1),
      balance: 5400,
      rentBalance: 5000,
      electricBalance: 400,
      utilityDueDate: DateTime(2026, 12, 20),
    );
    expect(room.statusAt(now), RoomStatus.overdue);
  });

  test('a room without a utility date uses the rent due date', () {
    final room = _room(utilities: 400);
    expect(room.utilityDue, DateTime(2026, 12, 15));
  });
}

void monthlyRentTests() {
  test('new rooms schedule rent from their first monthly due date', () {
    final room = Room(
      id: 'r1',
      ownerId: 'owner',
      name: 'Room 1',
      tenantName: 'Ana',
      tenantEmail: null,
      monthlyRent: 5000,
      moveInDate: DateTime(2026, 11, 1),
      dueDate: DateTime(2026, 12, 1),
      balance: 5000,
      rentBalance: 5000,
    );

    final schedule = room.toNewMap()['nextRentChargeDate'] as Timestamp;

    expect(schedule.toDate(), DateTime(2026, 12, 1));
  });

  test(
    'catches up each rent month when a changed move-in date is past due',
    () {
      final accrual = accrueRent(
        balances: const RoomBalance(rent: 5000),
        monthlyRent: 5000,
        moveInDate: DateTime(2026, 10, 1),
        dueDate: DateTime(2026, 11, 1),
        nextRentChargeDate: DateTime(2026, 11, 1),
        throughDate: DateTime(2026, 12, 9),
      );

      expect(accrual.balances.rent, 15000);
      expect(accrual.dueDate, DateTime(2026, 11, 1));
      expect(accrual.nextRentChargeDate, DateTime(2027, 1, 1));
    },
  );

  test('moving move-in later removes rent periods that are no longer due', () {
    final schedule = reconcileRentSchedule(
      balances: const RoomBalance(rent: 20000, electric: 300),
      monthlyRent: 5000,
      rentPaid: 0,
      moveInDate: DateTime(2026, 11, 1),
      throughDate: DateTime(2026, 12, 9),
    );

    expect(schedule.balances.rent, 10000);
    expect(schedule.balances.electric, 300);
    expect(schedule.dueDate, DateTime(2026, 12, 1));
    expect(schedule.nextRentChargeDate, DateTime(2027, 1, 1));
  });

  test('rent reductions recalculate every outstanding rent period', () {
    final schedule = reconcileRentSchedule(
      balances: const RoomBalance(rent: 15000),
      monthlyRent: 4000,
      rentPaid: 5000,
      moveInDate: DateTime(2026, 10, 1),
      throughDate: DateTime(2026, 12, 9),
    );

    expect(schedule.balances.rent, 7000);
  });

  test('monthly dates count from the move-in date without drifting', () {
    final moveIn = DateTime(2026, 1, 31);

    expect(addMonths(moveIn, 1), DateTime(2026, 2, 28));
    expect(addMonths(moveIn, 2), DateTime(2026, 3, 31));
    expect(
      Room.nextAnniversary(moveIn, DateTime(2026, 2, 28)),
      DateTime(2026, 3, 31),
    );
  });

  test('the next monthly date is always after the given day', () {
    final moveIn = DateTime(2026, 10, 15);

    expect(
      Room.nextAnniversary(moveIn, DateTime(2026, 12, 7)),
      DateTime(2026, 12, 15),
    );
    expect(
      Room.nextAnniversary(moveIn, DateTime(2026, 12, 15)),
      DateTime(2027, 1, 15),
    );
  });
}
