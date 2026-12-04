import 'package:cloud_firestore/cloud_firestore.dart';

/// A payment reminder sent by the landlord (Wireframes 9 and 11).
/// Stored in the `reminders` collection for the landlord and linked tenant.
class ReminderLog {
  const ReminderLog({
    required this.id,
    required this.roomId,
    required this.ownerId,
    required this.tenantEmail,
    required this.roomName,
    required this.tenantName,
    required this.amountDue,
    required this.dueDate,
    required this.sentAt,
  });

  final String id;
  final String roomId;
  final String ownerId;
  final String tenantEmail;
  final String roomName;
  final String tenantName;
  final double amountDue;
  final DateTime dueDate;
  final DateTime sentAt;

  factory ReminderLog.fromDoc(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    return ReminderLog(
      id: doc.id,
      roomId: data['roomId'] as String,
      ownerId: data['ownerId'] as String,
      tenantEmail: data['tenantEmail'] as String,
      roomName: data['roomName'] as String,
      tenantName: data['tenantName'] as String,
      amountDue: (data['amountDue'] as num).toDouble(),
      dueDate: (data['dueDate'] as Timestamp).toDate(),
      sentAt: (data['sentAt'] as Timestamp).toDate(),
    );
  }
}
