import 'package:cloud_firestore/cloud_firestore.dart';

/// A payment receipt (Wireframe 6), persisted in the `receipts` collection.
class Receipt {
  const Receipt({
    required this.id,
    required this.number,
    required this.paymentId,
    required this.roomId,
    required this.ownerId,
    required this.tenantEmail,
    required this.roomName,
    required this.tenantName,
    required this.paymentDate,
    required this.amountPaid,
    required this.remainingBalance,
    required this.rentAmount,
    this.electricAmount = 0,
    this.waterAmount = 0,
  });

  final String id;
  final String number;
  final String paymentId;
  final String roomId;
  final String ownerId;
  final String? tenantEmail;
  final String roomName;
  final String tenantName;
  final DateTime paymentDate;
  final double amountPaid;
  final double remainingBalance;
  final double rentAmount;
  final double electricAmount;
  final double waterAmount;

  String get paymentFor {
    final categories = <String>[
      if (rentAmount > 0) 'Rent',
      if (electricAmount > 0) 'Electricity',
      if (waterAmount > 0) 'Water',
    ];
    return categories.isEmpty ? 'Payment' : categories.join(' + ');
  }

  factory Receipt.fromDoc(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    return Receipt(
      id: doc.id,
      number: data['number'] as String,
      paymentId: data['paymentId'] as String,
      roomId: data['roomId'] as String,
      ownerId: data['ownerId'] as String,
      tenantEmail: data['tenantEmail'] as String?,
      roomName: data['roomName'] as String,
      tenantName: data['tenantName'] as String,
      paymentDate: (data['paymentDate'] as Timestamp).toDate(),
      amountPaid: (data['amountPaid'] as num).toDouble(),
      remainingBalance: (data['remainingBalance'] as num).toDouble(),
      rentAmount: ((data['rentAmount'] ?? 0) as num).toDouble(),
      electricAmount: ((data['electricAmount'] ?? 0) as num).toDouble(),
      waterAmount: ((data['waterAmount'] ?? 0) as num).toDouble(),
    );
  }
}
