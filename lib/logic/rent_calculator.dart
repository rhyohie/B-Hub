import '../models/room.dart';
import '../models/room_balance.dart';

class RentAccrual {
  const RentAccrual({
    required this.balances,
    required this.dueDate,
    required this.nextRentChargeDate,
  });

  final RoomBalance balances;
  final DateTime dueDate;
  final DateTime nextRentChargeDate;
}

class RentScheduleReconciliation {
  const RentScheduleReconciliation({
    required this.balances,
    required this.dueDate,
    required this.nextRentChargeDate,
  });

  final RoomBalance balances;
  final DateTime dueDate;
  final DateTime nextRentChargeDate;
}

RentScheduleReconciliation reconcileRentSchedule({
  required RoomBalance balances,
  required double monthlyRent,
  required double rentPaid,
  required DateTime moveInDate,
  required DateTime throughDate,
}) {
  if (!monthlyRent.isFinite || monthlyRent <= 0) {
    throw ArgumentError.value(monthlyRent, 'monthlyRent');
  }
  if (!rentPaid.isFinite || rentPaid < 0) {
    throw ArgumentError.value(rentPaid, 'rentPaid');
  }

  final today = dateOnly(throughDate);
  final firstDueDate = Room.firstDueDate(moveInDate);
  var nextCharge = firstDueDate;
  var elapsedCycles = 0;
  while (!nextCharge.isAfter(today) && elapsedCycles < 36) {
    nextCharge = Room.nextAnniversary(moveInDate, nextCharge);
    elapsedCycles++;
  }

  final periodsDue = elapsedCycles + 1;
  final totalRent = monthlyRent * periodsDue;
  final rentBalance = (totalRent - rentPaid)
      .clamp(0, double.infinity)
      .toDouble();
  final dueDate = rentBalance <= 0 ? nextCharge : firstDueDate;

  return RentScheduleReconciliation(
    balances: RoomBalance(
      rent: rentBalance,
      electric: balances.electric,
      water: balances.water,
    ),
    dueDate: dueDate,
    nextRentChargeDate: nextCharge,
  );
}

RentAccrual accrueRent({
  required RoomBalance balances,
  required double monthlyRent,
  required DateTime moveInDate,
  required DateTime dueDate,
  required DateTime nextRentChargeDate,
  required DateTime throughDate,
}) {
  var currentBalances = balances;
  var currentDueDate = dateOnly(dueDate);
  var nextCharge = dateOnly(nextRentChargeDate);
  final today = dateOnly(throughDate);
  var cycles = 0;

  while (!nextCharge.isAfter(today) && cycles < 36) {
    final nextDueDate = Room.nextAnniversary(moveInDate, nextCharge);
    if (currentBalances.rent <= 0) currentDueDate = nextDueDate;
    currentBalances = currentBalances.addRent(monthlyRent);
    nextCharge = nextDueDate;
    cycles++;
  }

  return RentAccrual(
    balances: currentBalances,
    dueDate: currentDueDate,
    nextRentChargeDate: nextCharge,
  );
}
