import 'package:cloud_firestore/cloud_firestore.dart';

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

  /// The first rent due date is one month after the move-in date.
  static DateTime firstDueDate(DateTime moveIn) =>
      DateTime(moveIn.year, moveIn.month + 1, moveIn.day);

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

  /// Copy of this room with a different balance or due date. Used by the
  /// mock layer to show payments and utility charges on top of stored data.
  Room copyWith({double? balance, DateTime? dueDate}) => Room(
        id: id,
        ownerId: ownerId,
        name: name,
        tenantName: tenantName,
        tenantEmail: tenantEmail,
        monthlyRent: monthlyRent,
        moveInDate: moveInDate,
        dueDate: dueDate ?? this.dueDate,
        balance: balance ?? this.balance,
      );

  factory Room.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? <String, dynamic>{};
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
      balance: ((d['balance'] ?? 0) as num).toDouble(),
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
        'balance': balance,
        'createdAt': FieldValue.serverTimestamp(),
      };

  /// Data written when a room is edited. Balance and due date are not
  /// changed here because payments and utility charges manage them.
  Map<String, dynamic> toEditMap() => {
        'name': name,
        'tenantName': tenantName,
        'tenantEmail': tenantEmail,
        'monthlyRent': monthlyRent,
        'moveInDate': Timestamp.fromDate(moveInDate),
      };
}
