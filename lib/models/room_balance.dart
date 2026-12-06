class RoomBalance {
  const RoomBalance({
    required this.rent,
    required this.utilities,
    required this.unallocated,
  });

  final double rent;
  final double utilities;
  final double unallocated;

  double get total => rent + utilities + unallocated;

  factory RoomBalance.fromData(Map<String, dynamic> data) {
    final hasBreakdown =
        data['rentBalance'] is num &&
        data['utilityBalance'] is num &&
        data['unallocatedBalance'] is num;
    if (!hasBreakdown) {
      return RoomBalance(
        rent: 0,
        utilities: 0,
        unallocated: _amount(data['balance']),
      );
    }

    return RoomBalance(
      rent: _amount(data['rentBalance']),
      utilities: _amount(data['utilityBalance']),
      unallocated: _amount(data['unallocatedBalance']),
    );
  }

  RoomBalance adjustRent(double difference) {
    if (!difference.isFinite) {
      throw ArgumentError.value(difference, 'difference');
    }
    return RoomBalance(
      rent: (rent + difference).clamp(0, double.infinity).toDouble(),
      utilities: utilities,
      unallocated: unallocated,
    );
  }

  RoomBalance addUtilities(double amount) {
    if (!amount.isFinite || amount < 0) {
      throw ArgumentError.value(amount, 'amount');
    }
    return RoomBalance(
      rent: rent,
      utilities: utilities + amount,
      unallocated: unallocated,
    );
  }

  RoomBalance applyPayment(BalanceAllocation allocation) {
    if (!allocation.isValid || allocation.total <= 0) {
      throw ArgumentError(
        'Payment allocations must be valid and greater than zero.',
      );
    }
    if (allocation.rent > rent ||
        allocation.utilities > utilities ||
        allocation.unallocated > unallocated) {
      throw StateError('A payment allocation exceeds its outstanding balance.');
    }
    return RoomBalance(
      rent: rent - allocation.rent,
      utilities: utilities - allocation.utilities,
      unallocated: unallocated - allocation.unallocated,
    );
  }

  Map<String, double> toFirestore() => {
    'balance': total,
    'rentBalance': rent,
    'utilityBalance': utilities,
    'unallocatedBalance': unallocated,
  };

  static double _amount(dynamic value) => value is num ? value.toDouble() : 0;
}

class BalanceAllocation {
  const BalanceAllocation({
    this.rent = 0,
    this.utilities = 0,
    this.unallocated = 0,
  });

  final double rent;
  final double utilities;
  final double unallocated;

  double get total => rent + utilities + unallocated;

  bool get isValid =>
      rent.isFinite &&
      utilities.isFinite &&
      unallocated.isFinite &&
      rent >= 0 &&
      utilities >= 0 &&
      unallocated >= 0 &&
      total.isFinite;

  Map<String, double> toFirestore() => {
    'rentAmount': rent,
    'utilityAmount': utilities,
    'unallocatedAmount': unallocated,
  };
}
