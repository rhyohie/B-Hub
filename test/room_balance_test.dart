import 'package:bh_hub/models/room_balance.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('keeps a legacy total as unallocated balance', () {
    final balance = RoomBalance.fromData({'balance': 3000});

    expect(balance.rent, 0);
    expect(balance.utilities, 0);
    expect(balance.unallocated, 3000);
    expect(balance.total, 3000);
  });

  test('adds new utility charges without reclassifying the legacy total', () {
    final balance = RoomBalance.fromData({'balance': 3000}).addUtilities(500);

    expect(balance.rent, 0);
    expect(balance.utilities, 500);
    expect(balance.unallocated, 3000);
    expect(balance.total, 3500);
  });

  test('applies new rent changes separately from the legacy balance', () {
    final balance = RoomBalance.fromData({'balance': 3000}).adjustRent(2000);

    expect(balance.rent, 2000);
    expect(balance.unallocated, 3000);
    expect(balance.total, 5000);
  });

  test('applies a split payment only to its selected categories', () {
    const balance = RoomBalance(rent: 2000, utilities: 500, unallocated: 3000);
    final remaining = balance.applyPayment(
      const BalanceAllocation(rent: 1000, utilities: 250, unallocated: 500),
    );

    expect(remaining.rent, 1000);
    expect(remaining.utilities, 250);
    expect(remaining.unallocated, 2500);
    expect(remaining.total, 3750);
  });

  test('rejects payments larger than the selected category balance', () {
    const balance = RoomBalance(rent: 1000, utilities: 0, unallocated: 0);

    expect(
      () => balance.applyPayment(const BalanceAllocation(rent: 1000.01)),
      throwsA(isA<StateError>()),
    );
  });
}
