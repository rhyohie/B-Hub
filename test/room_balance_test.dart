import 'package:bh_hub/models/room_balance.dart';
import 'package:bh_hub/models/utility_type.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('reads rent, electricity, and water balances independently', () {
    final balance = RoomBalance.fromData({
      'rentBalance': 1000,
      'electricBalance': 200,
      'waterBalance': 50,
    });

    expect(balance.rent, 1000);
    expect(balance.electric, 200);
    expect(balance.water, 50);
    expect(balance.total, 1250);
  });

  test('adds a utility charge to its own balance category', () {
    const balance = RoomBalance(rent: 3000);
    final updated = balance.addUtility(UtilityType.water, 500);

    expect(updated.rent, 3000);
    expect(updated.electric, 0);
    expect(updated.water, 500);
    expect(updated.total, 3500);
  });

  test('adjusts rent without changing electricity or water balances', () {
    const balance = RoomBalance(rent: 3000, electric: 200, water: 50);
    final updated = balance.adjustRent(500);

    expect(updated.rent, 3500);
    expect(updated.electric, 200);
    expect(updated.water, 50);
    expect(updated.total, 3750);
  });

  test('applies a split payment only to its selected categories', () {
    const balance = RoomBalance(rent: 2000, electric: 300, water: 200);
    final remaining = balance.applyPayment(
      const BalanceAllocation(rent: 1000, electric: 100, water: 150),
    );

    expect(remaining.rent, 1000);
    expect(remaining.electric, 200);
    expect(remaining.water, 50);
    expect(remaining.total, 1250);
  });

  test('rejects payments larger than the selected category balance', () {
    const balance = RoomBalance(rent: 1000);

    expect(
      () => balance.applyPayment(const BalanceAllocation(rent: 1000.01)),
      throwsA(isA<StateError>()),
    );
  });

  test('adds a month of rent to the rent balance only', () {
    const balance = RoomBalance(rent: 500, electric: 100, water: 50);
    final next = balance.addRent(2500);

    expect(next.rent, 3000);
    expect(next.electric, 100);
    expect(next.water, 50);
    expect(next.total, 3150);
  });

  test('stores only the three balance categories and their total', () {
    const balance = RoomBalance(rent: 1000, electric: 200, water: 50);
    final data = balance.toFirestore();

    expect(data['balance'], 1250);
    expect(data['rentBalance'], 1000);
    expect(data['electricBalance'], 200);
    expect(data['waterBalance'], 50);
    expect(data.containsKey('unallocatedBalance'), isFalse);
  });

  test('stores payments by rent, electricity, and water', () {
    const allocation = BalanceAllocation(rent: 1000, electric: 200, water: 50);

    expect(allocation.toFirestore(), {
      'rentAmount': 1000,
      'electricAmount': 200,
      'waterAmount': 50,
    });
  });
}
