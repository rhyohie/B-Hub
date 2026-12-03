/// A payment reminder sent by the landlord (Wireframes 9 and 11).
/// Mock data in this milestone; Milestone 4 stores it in `reminders`.
class ReminderLog {
  const ReminderLog({
    required this.roomId,
    required this.roomName,
    required this.tenantName,
    required this.amountDue,
    required this.dueDate,
    required this.sentAt,
  });

  final String roomId;
  final String roomName;
  final String tenantName;
  final double amountDue;
  final DateTime dueDate;
  final DateTime sentAt;
}
