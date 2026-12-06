import 'package:bh_hub/controllers/app_navigation.dart';
import 'package:bh_hub/models/room.dart';
import 'package:flutter_test/flutter_test.dart';

Room _room({required double balance, required DateTime due}) => Room(
  id: 'r1',
  ownerId: 'owner',
  name: 'Room 101',
  tenantName: 'Ana Cruz',
  tenantEmail: null,
  monthlyRent: 2500,
  moveInDate: DateTime(2026, 10, 25),
  dueDate: due,
  balance: balance,
);

void main() {
  final now = DateTime(2026, 11, 25, 10);

  test('returning home resets both tab selections', () {
    final navigation = AppNavigation();
    navigation.setLandlordTab(2);
    navigation.setTenantTab(1);

    navigation.returnToHomeTab();

    expect(navigation.landlordTab, 0);
    expect(navigation.tenantTab, 0);
    expect(navigation.canReturnToHome, isFalse);
  });

  group('Room status', () {
    test('is paid when the balance is zero', () {
      final room = _room(balance: 0, due: DateTime(2026, 11, 20));
      expect(room.statusAt(now), RoomStatus.paid);
    });

    test('is unpaid before and on the due date', () {
      expect(
        _room(balance: 2500, due: DateTime(2026, 11, 28)).statusAt(now),
        RoomStatus.unpaid,
      );
      expect(
        _room(balance: 2500, due: DateTime(2026, 11, 25)).statusAt(now),
        RoomStatus.unpaid,
      );
    });

    test('is overdue after the due date', () {
      expect(
        _room(balance: 2500, due: DateTime(2026, 11, 24)).statusAt(now),
        RoomStatus.overdue,
      );
    });
  });

  group('Due soon', () {
    test('is true within three days', () {
      expect(
        _room(balance: 2500, due: DateTime(2026, 11, 28)).isDueSoon(now),
        isTrue,
      );
    });

    test('is false after three days, when overdue, or when paid', () {
      expect(
        _room(balance: 2500, due: DateTime(2026, 11, 29)).isDueSoon(now),
        isFalse,
      );
      expect(
        _room(balance: 2500, due: DateTime(2026, 11, 24)).isDueSoon(now),
        isFalse,
      );
      expect(
        _room(balance: 0, due: DateTime(2026, 11, 26)).isDueSoon(now),
        isFalse,
      );
    });
  });

  test('first due date is one month after move-in', () {
    expect(Room.firstDueDate(DateTime(2026, 10, 25)), DateTime(2026, 11, 25));
    expect(Room.firstDueDate(DateTime(2026, 12, 5)), DateTime(2027, 1, 5));
  });

  group('Move-in date changes', () {
    test('recalculate due date when move-in date changes', () {
      expect(
        Room.dueDateAfterMoveInChange(
          previousMoveIn: DateTime(2026, 10, 25),
          currentDueDate: DateTime(2026, 11, 25),
          newMoveIn: DateTime(2026, 12, 5),
        ),
        DateTime(2027, 1, 5),
      );
    });

    test('preserve due date when move-in date is unchanged', () {
      expect(
        Room.dueDateAfterMoveInChange(
          previousMoveIn: DateTime(2026, 10, 25),
          currentDueDate: DateTime(2027, 1, 15),
          newMoveIn: DateTime(2026, 10, 25),
        ),
        DateTime(2027, 1, 15),
      );
    });
  });

  test('room names sort by number', () {
    final names = ['Room 10', 'Room 2', 'Room 1'];
    names.sort(compareRoomNames);
    expect(names, ['Room 1', 'Room 2', 'Room 10']);
  });
}
