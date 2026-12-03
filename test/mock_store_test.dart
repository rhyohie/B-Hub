import 'package:bh_hub/logic/utility_calculator.dart';
import 'package:bh_hub/mock/mock_store.dart';
import 'package:bh_hub/models/room.dart';
import 'package:bh_hub/models/utility.dart';
import 'package:flutter_test/flutter_test.dart';

Room _room({double balance = 2500}) => Room(
      id: 'r1',
      ownerId: 'owner',
      name: 'Room 101',
      tenantName: 'Ana Cruz',
      tenantEmail: 'ana@example.com',
      monthlyRent: 2500,
      moveInDate: DateTime(2026, 10, 25),
      dueDate: DateTime(2026, 11, 25),
      balance: balance,
    );

void main() {
  test('recording a payment lowers the balance and creates a receipt', () {
    final store = MockStore();
    final room = _room();

    final receipt = store.recordPayment(
      room: room,
      amount: 1000,
      date: DateTime(2026, 11, 20),
    );

    expect(receipt.number, 'R-2026-0001');
    expect(receipt.remainingBalance, 1500);
    expect(store.adjust(room).balance, 1500);
    expect(store.receiptsForRoom('r1').length, 1);
    expect(store.paymentsMade('r1'), 1000);
  });

  test('paying the full balance makes the room paid', () {
    final store = MockStore();
    final room = _room();
    store.recordPayment(room: room, amount: 2500, date: DateTime(2026, 11, 20));
    expect(store.adjust(room).statusAt(DateTime(2026, 11, 21)), RoomStatus.paid);
  });

  test('applying utility charges adds the share to the balance', () {
    final store = MockStore();
    final room = _room(balance: 0);
    final result = splitUtilityBill(
      readings: [
        RoomReading(room: room, previous: store.previousReading(room), current: 1000),
      ],
      totalBill: 500,
    )!;

    store.applyUtilityCharges(result);

    expect(store.adjust(room).balance, 500);
    expect(store.utilityCharged('r1'), 500);
    expect(store.previousReading(room), 1000);
  });

  test('sending a reminder is stored for the room', () {
    final store = MockStore();
    store.sendReminder(_room());
    expect(store.remindersForRoom('r1').length, 1);
    expect(store.lastReminder?.tenantName, 'Ana Cruz');
  });
}
