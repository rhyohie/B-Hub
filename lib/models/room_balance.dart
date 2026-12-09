import 'utility_type.dart';

/// What a room still owes, split into rent, electricity, and water.
class RoomBalance {
  const RoomBalance({this.rent = 0, this.electric = 0, this.water = 0});

  final double rent;
  final double electric;
  final double water;

  /// Electricity and water together.
  double get utilities => electric + water;

  double get total => rent + electric + water;

  double utility(UtilityType type) =>
      type == UtilityType.electricity ? electric : water;

  factory RoomBalance.fromData(Map<String, dynamic> data) {
    return RoomBalance(
      rent: _amount(data['rentBalance']),
      electric: _amount(data['electricBalance']),
      water: _amount(data['waterBalance']),
    );
  }

  RoomBalance _copy({double? rent, double? electric, double? water}) =>
      RoomBalance(
        rent: rent ?? this.rent,
        electric: electric ?? this.electric,
        water: water ?? this.water,
      );

  RoomBalance adjustRent(double difference) {
    if (!difference.isFinite) {
      throw ArgumentError.value(difference, 'difference');
    }
    return _copy(
      rent: (rent + difference).clamp(0, double.infinity).toDouble(),
    );
  }

  /// Adds one month of rent.
  RoomBalance addRent(double amount) {
    if (!amount.isFinite || amount < 0) {
      throw ArgumentError.value(amount, 'amount');
    }
    return _copy(rent: rent + amount);
  }

  RoomBalance addUtility(UtilityType type, double amount) {
    if (!amount.isFinite || amount < 0) {
      throw ArgumentError.value(amount, 'amount');
    }
    return type == UtilityType.electricity
        ? _copy(electric: electric + amount)
        : _copy(water: water + amount);
  }

  RoomBalance applyPayment(BalanceAllocation allocation) {
    if (!allocation.isValid || allocation.total <= 0) {
      throw ArgumentError(
        'Payment allocations must be valid and greater than zero.',
      );
    }
    if (allocation.rent > rent ||
        allocation.electric > electric ||
        allocation.water > water) {
      throw StateError('A payment allocation exceeds its outstanding balance.');
    }
    return RoomBalance(
      rent: rent - allocation.rent,
      electric: electric - allocation.electric,
      water: water - allocation.water,
    );
  }

  Map<String, double> toFirestore() => {
    'balance': total,
    'rentBalance': rent,
    'electricBalance': electric,
    'waterBalance': water,
  };

  static double _amount(dynamic value) => value is num ? value.toDouble() : 0;
}

class BalanceAllocation {
  const BalanceAllocation({this.rent = 0, this.electric = 0, this.water = 0});

  final double rent;
  final double electric;
  final double water;

  double get total => rent + electric + water;

  bool get isValid =>
      rent.isFinite &&
      electric.isFinite &&
      water.isFinite &&
      rent >= 0 &&
      electric >= 0 &&
      water >= 0 &&
      total.isFinite;

  Map<String, double> toFirestore() => {
    'rentAmount': rent,
    'electricAmount': electric,
    'waterAmount': water,
  };
}
