import 'package:bh_hub/logic/utility_calculator.dart';
import 'package:bh_hub/models/room.dart';
import 'package:bh_hub/models/utility.dart';
import 'package:flutter_test/flutter_test.dart';

Room _room(String id, String name) => Room(
      id: id,
      ownerId: 'owner',
      name: name,
      tenantName: 'Tenant',
      tenantEmail: null,
      monthlyRent: 2000,
      moveInDate: DateTime(2026, 10, 1),
      dueDate: DateTime(2026, 11, 1),
      balance: 2000,
    );

void main() {
  test('splits the bill by usage', () {
    final result = splitUtilityBill(
      readings: [
        RoomReading(room: _room('a', 'Room 101'), previous: 1200, current: 1260),
        RoomReading(room: _room('b', 'Room 102'), previous: 800, current: 840),
        RoomReading(room: _room('c', 'Room 104'), previous: 500, current: 550),
      ],
      totalBill: 3000,
    )!;

    expect(result.totalUsage, 150);
    expect(result.ratePerUnit, 20);
    expect(result.shares.map((s) => s.share).toList(), [1200, 800, 1000]);
  });

  test('returns null when total usage is zero', () {
    final result = splitUtilityBill(
      readings: [
        RoomReading(room: _room('a', 'Room 101'), previous: 100, current: 100),
      ],
      totalBill: 500,
    );
    expect(result, isNull);
  });

  test('returns null when the bill is not above zero', () {
    final result = splitUtilityBill(
      readings: [
        RoomReading(room: _room('a', 'Room 101'), previous: 100, current: 150),
      ],
      totalBill: 0,
    );
    expect(result, isNull);
  });

  test('shares always add up to the total bill after rounding', () {
    final result = splitUtilityBill(
      readings: [
        RoomReading(room: _room('a', 'Room 101'), previous: 0, current: 1),
        RoomReading(room: _room('b', 'Room 102'), previous: 0, current: 1),
        RoomReading(room: _room('c', 'Room 103'), previous: 0, current: 1),
      ],
      totalBill: 1000,
    )!;

    final total = result.shares.fold<double>(0, (sum, s) => sum + s.share);
    expect(total.toStringAsFixed(2), '1000.00');
  });
}
