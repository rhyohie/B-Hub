/// A payment receipt (Wireframe 6). Mock data in this milestone: it is kept
/// in memory by MockStore. Milestone 4 stores it in the `receipts` collection.
class Receipt {
  const Receipt({
    required this.number,
    required this.roomId,
    required this.roomName,
    required this.tenantName,
    required this.paymentDate,
    required this.amountPaid,
    required this.remainingBalance,
  });

  final String number;
  final String roomId;
  final String roomName;
  final String tenantName;
  final DateTime paymentDate;
  final double amountPaid;
  final double remainingBalance;
}
