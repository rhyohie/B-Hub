import 'package:cloud_firestore/cloud_firestore.dart';

import 'room_balance.dart';
import 'utility_type.dart';

enum RoomStatus { paid, unpaid, overdue }

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// Adds whole months, keeping the day of the month when it exists and using the
/// last day of the month otherwise (Jan 31 plus one month is Feb 28).
DateTime addMonths(DateTime d, int months) {
  final target = DateTime(d.year, d.month + months, 1);
  final lastDay = DateTime(target.year, target.month + 1, 0).day;
  return DateTime(target.year, target.month, d.day > lastDay ? lastDay : d.day);
}

/// Sorts room names so that "Room 2" comes before "Room 10".
int compareRoomNames(String a, String b) {
  final numA = RegExp(r'\d+').firstMatch(a);
  final numB = RegExp(r'\d+').firstMatch(b);
  if (numA != null && numB != null) {
    final x = int.parse(numA.group(0)!);
    final y = int.parse(numB.group(0)!);
    if (x != y) return x.compareTo(y);
  }
  return a.toLowerCase().compareTo(b.toLowerCase());
}

/// A room record stored in the `rooms` collection.
class Room {
  static const currentRentScheduleVersion = 2;

  const Room({
    required this.id,
    required this.ownerId,
    required this.name,
    required this.tenantName,
    required this.tenantEmail,
    required this.monthlyRent,
    required this.moveInDate,
    required this.dueDate,
    required this.balance,
    this.lastElectricReading = 0,
    this.lastWaterReading = 0,
    this.electricCharges = 0,
    this.waterCharges = 0,
    this.rentBalance = 0,
    this.electricBalance = 0,
    this.waterBalance = 0,
    this.utilityDueDate,
    this.nextRentChargeDate,
    this.rentScheduleVersion = 0,
  });

  final String id;
  final String ownerId;
  final String name;
  final String tenantName;

  /// Lowercase email used to link the tenant's account to this room.
  final String? tenantEmail;
  final double monthlyRent;
  final DateTime moveInDate;
  final DateTime dueDate;
  final double balance;
  final double lastElectricReading;
  final double lastWaterReading;

  final double electricCharges;
  final double waterCharges;
  final double rentBalance;
  final double electricBalance;
  final double waterBalance;

  /// The date the next month of rent is added automatically. Null for rooms
  /// saved before monthly rent existed; they start from their next monthly date.
  final DateTime? nextRentChargeDate;
  final int rentScheduleVersion;

  double get utilityBalance => electricBalance + waterBalance;

  double lastReadingFor(UtilityType type) =>
      type == UtilityType.electricity ? lastElectricReading : lastWaterReading;

  double balanceFor(UtilityType type) =>
      type == UtilityType.electricity ? electricBalance : waterBalance;

  double chargesFor(UtilityType type) =>
      type == UtilityType.electricity ? electricCharges : waterCharges;

  /// Due date of the unpaid utility charges. It is null for rooms saved before
  /// utilities had their own date; those use the rent due date.
  final DateTime? utilityDueDate;

  /// Due date of the unpaid utility charges.
  DateTime get utilityDue => utilityDueDate ?? dueDate;

  /// The earliest due date among the parts of the balance that are still
  /// unpaid. Rent is due on [dueDate], utilities on [utilityDue]. Falls back
  /// to [dueDate] when nothing is unpaid.
  DateTime get nextDueDate {
    final dates = <DateTime>[
      if (rentBalance > 0) dueDate,
      if (utilityBalance > 0) utilityDue,
    ]..sort();
    return dates.isEmpty ? dueDate : dates.first;
  }

  RoomBalance get balanceBreakdown => RoomBalance(
    rent: rentBalance,
    electric: electricBalance,
    water: waterBalance,
  );

  /// The first rent due date is one month after the move-in date.
  static DateTime firstDueDate(DateTime moveIn) => addMonths(moveIn, 1);

  /// The first monthly date (move-in date plus whole months) that is after
  /// [after]. Counting from the move-in date keeps the day of the month from
  /// drifting.
  static DateTime nextAnniversary(DateTime moveIn, DateTime after) {
    final start = dateOnly(moveIn);
    final limit = dateOnly(after);
    var months = 1;
    var date = addMonths(start, months);
    while (!date.isAfter(limit)) {
      months++;
      date = addMonths(start, months);
    }
    return date;
  }

  static DateTime dueDateAfterMoveInChange({
    required DateTime previousMoveIn,
    required DateTime currentDueDate,
    required DateTime newMoveIn,
  }) {
    if (dateOnly(previousMoveIn) == dateOnly(newMoveIn)) return currentDueDate;
    return firstDueDate(newMoveIn);
  }

  RoomStatus statusAt(DateTime now) {
    if (balance <= 0) return RoomStatus.paid;
    return dateOnly(nextDueDate).isBefore(dateOnly(now))
        ? RoomStatus.overdue
        : RoomStatus.unpaid;
  }

  /// True when an unpaid balance is due within [days] days (not yet late).
  bool isDueSoon(DateTime now, {int days = 3}) {
    if (balance <= 0) return false;
    final today = dateOnly(now);
    final due = dateOnly(nextDueDate);
    if (due.isBefore(today)) return false;
    return due.difference(today).inDays <= days;
  }

  factory Room.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? <String, dynamic>{};
    final balanceBreakdown = RoomBalance.fromData(d);
    DateTime date(dynamic v) => v is Timestamp ? v.toDate() : DateTime.now();
    final email = d['tenantEmail'] as String?;
    final rentScheduleVersion = d['rentScheduleVersion'];
    return Room(
      id: doc.id,
      ownerId: (d['ownerId'] ?? '') as String,
      name: (d['name'] ?? '') as String,
      tenantName: (d['tenantName'] ?? '') as String,
      tenantEmail: (email == null || email.isEmpty) ? null : email,
      monthlyRent: ((d['monthlyRent'] ?? 0) as num).toDouble(),
      moveInDate: date(d['moveInDate']),
      dueDate: date(d['dueDate']),
      balance: balanceBreakdown.total,
      // Older rooms stored one meter reading; it was the electric meter.
      lastElectricReading:
          ((d['lastElectricReading'] ?? d['lastMeterReading'] ?? 0) as num)
              .toDouble(),
      lastWaterReading: ((d['lastWaterReading'] ?? 0) as num).toDouble(),
      electricCharges: ((d['electricCharges'] ?? 0) as num).toDouble(),
      waterCharges: ((d['waterCharges'] ?? 0) as num).toDouble(),
      rentBalance: balanceBreakdown.rent,
      electricBalance: balanceBreakdown.electric,
      waterBalance: balanceBreakdown.water,
      nextRentChargeDate: d['nextRentChargeDate'] is Timestamp
          ? (d['nextRentChargeDate'] as Timestamp).toDate()
          : null,
      rentScheduleVersion: rentScheduleVersion is num
          ? rentScheduleVersion.toInt()
          : 0,
      utilityDueDate: d['utilityDueDate'] is Timestamp
          ? (d['utilityDueDate'] as Timestamp).toDate()
          : null,
    );
  }

  /// Data written when a room is created.
  Map<String, dynamic> toNewMap() => {
    'ownerId': ownerId,
    'name': name,
    'tenantName': tenantName,
    'tenantEmail': tenantEmail,
    'monthlyRent': monthlyRent,
    'moveInDate': Timestamp.fromDate(moveInDate),
    'dueDate': Timestamp.fromDate(dueDate),
    'lastElectricReading': lastElectricReading,
    'lastWaterReading': lastWaterReading,
    'electricCharges': electricCharges,
    'waterCharges': waterCharges,
    'nextRentChargeDate': Timestamp.fromDate(
      nextRentChargeDate ?? firstDueDate(moveInDate),
    ),
    'rentScheduleVersion': currentRentScheduleVersion,
    ...balanceBreakdown.toFirestore(),
    'createdAt': FieldValue.serverTimestamp(),
  };

  /// Data written when a room is edited.
  Map<String, dynamic> toEditMap({
    required RoomBalance balances,
    DateTime? nextRentChargeDate,
    DateTime? dueDate,
  }) => {
    'name': name,
    'tenantName': tenantName,
    'tenantEmail': tenantEmail,
    'monthlyRent': monthlyRent,
    'moveInDate': Timestamp.fromDate(moveInDate),
    'dueDate': Timestamp.fromDate(dueDate ?? this.dueDate),
    if (nextRentChargeDate != null)
      'nextRentChargeDate': Timestamp.fromDate(nextRentChargeDate),
    ...balances.toFirestore(),
  };
}
