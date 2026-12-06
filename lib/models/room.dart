import 'package:cloud_firestore/cloud_firestore.dart';

import 'room_balance.dart';

enum RoomStatus { paid, unpaid, overdue }

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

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
    this.lastMeterReading = 0,
    this.utilityCharges = 0,
    this.rentBalance = 0,
    this.utilityBalance = 0,
    this.unallocatedBalance = 0,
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
  final double lastMeterReading;
  final double utilityCharges;
  final double rentBalance;
  final double utilityBalance;
  final double unallocatedBalance;

  RoomBalance get balanceBreakdown => RoomBalance(
    rent: rentBalance,
    utilities: utilityBalance,
    unallocated: unallocatedBalance,
  );

  /// The first rent due date is one month after the move-in date.
  static DateTime firstDueDate(DateTime moveIn) =>
      DateTime(moveIn.year, moveIn.month + 1, moveIn.day);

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
    return dateOnly(dueDate).isBefore(dateOnly(now))
        ? RoomStatus.overdue
        : RoomStatus.unpaid;
  }

  /// True when an unpaid balance is due within [days] days (not yet late).
  bool isDueSoon(DateTime now, {int days = 3}) {
    if (balance <= 0) return false;
    final today = dateOnly(now);
    final due = dateOnly(dueDate);
    if (due.isBefore(today)) return false;
    return due.difference(today).inDays <= days;
  }

  factory Room.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? <String, dynamic>{};
    final balanceBreakdown = RoomBalance.fromData(d);
    DateTime date(dynamic v) => v is Timestamp ? v.toDate() : DateTime.now();
    final email = d['tenantEmail'] as String?;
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
      lastMeterReading: ((d['lastMeterReading'] ?? 0) as num).toDouble(),
      utilityCharges: ((d['utilityCharges'] ?? 0) as num).toDouble(),
      rentBalance: balanceBreakdown.rent,
      utilityBalance: balanceBreakdown.utilities,
      unallocatedBalance: balanceBreakdown.unallocated,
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
    'lastMeterReading': lastMeterReading,
    'utilityCharges': utilityCharges,
    ...balanceBreakdown.toFirestore(),
    'createdAt': FieldValue.serverTimestamp(),
  };

  /// Data written when a room is edited.
  Map<String, dynamic> toEditMap({required RoomBalance balances}) => {
    'name': name,
    'tenantName': tenantName,
    'tenantEmail': tenantEmail,
    'monthlyRent': monthlyRent,
    'moveInDate': Timestamp.fromDate(moveInDate),
    'dueDate': Timestamp.fromDate(dueDate),
    ...balances.toFirestore(),
  };
}
