import 'package:cloud_firestore/cloud_firestore.dart';

import '../logic/rent_calculator.dart';
import '../models/receipt.dart';
import '../models/reminder_log.dart';
import '../models/room.dart';
import '../models/room_balance.dart';
import '../models/utility.dart';
import '../models/utility_type.dart';

String backendErrorMessage(Object error, {required String fallback}) {
  if (error is! FirebaseException) return fallback;
  switch (error.code) {
    case 'permission-denied':
      return 'Firestore denied this request. Deploy the latest rules with '
          '`firebase.cmd deploy --project b-hub-718ec --only firestore` '
          'and verify the account role and tenant email.';
    case 'failed-precondition':
      return 'Firestore setup is incomplete or an index is missing. Deploy '
          'the latest rules and indexes with '
          '`firebase.cmd deploy --project b-hub-718ec --only firestore`.';
    case 'unavailable':
    case 'deadline-exceeded':
      return 'Firebase is unavailable. Check your internet connection and retry.';
    case 'unauthenticated':
      return 'Your Firebase session has expired. Sign in again.';
    default:
      return '$fallback (Firebase error: ${error.code}).';
  }
}

/// Persists payments, receipts, readings, utility charges, and reminders.
class BackendRepository {
  BackendRepository({FirebaseFirestore? firestore})
    : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _rooms =>
      _db.collection('rooms');
  CollectionReference<Map<String, dynamic>> get _payments =>
      _db.collection('payments');
  CollectionReference<Map<String, dynamic>> get _receipts =>
      _db.collection('receipts');
  CollectionReference<Map<String, dynamic>> get _meterReadings =>
      _db.collection('meterReadings');
  CollectionReference<Map<String, dynamic>> get _utilityBills =>
      _db.collection('utilityBills');
  CollectionReference<Map<String, dynamic>> get _reminders =>
      _db.collection('reminders');

  Future<Receipt> recordPayment({
    required Room room,
    required BalanceAllocation allocation,
    required DateTime date,
  }) async {
    if (!allocation.isValid || allocation.total <= 0) {
      throw ArgumentError(
        'Payment allocations must be valid and greater than zero.',
      );
    }
    if (dateOnly(date).isAfter(dateOnly(DateTime.now()))) {
      throw ArgumentError.value(date, 'date', 'Cannot be in the future.');
    }

    final paymentRef = _payments.doc();
    final receiptRef = _receipts.doc();
    return _db.runTransaction((transaction) async {
      final roomRef = _rooms.doc(room.id);
      final roomSnapshot = await transaction.get(roomRef);
      final roomData = roomSnapshot.data();
      if (!roomSnapshot.exists || roomData == null) {
        throw StateError('The selected room no longer exists.');
      }
      if (roomData['ownerId'] != room.ownerId) {
        throw StateError(
          'You are not allowed to record payment for this room.',
        );
      }

      final balances = RoomBalance.fromData(roomData);
      if (balances.total <= 0) {
        throw StateError('This room has no outstanding balance.');
      }
      final remainingBalances = balances.applyPayment(allocation);
      final amount = allocation.total;
      final paymentDate = dateOnly(date);
      final receiptNumber =
          'R-${paymentDate.year}-${receiptRef.id.substring(0, 8).toUpperCase()}';
      final roomName = roomData['name'] as String;
      final tenantName = roomData['tenantName'] as String;
      final tenantEmail = roomData['tenantEmail'] as String?;

      transaction.set(paymentRef, {
        'roomId': room.id,
        'ownerId': room.ownerId,
        'amount': amount,
        ...allocation.toFirestore(),
        'paymentDate': Timestamp.fromDate(paymentDate),
        'createdAt': FieldValue.serverTimestamp(),
      });
      transaction.set(receiptRef, {
        'number': receiptNumber,
        'paymentId': paymentRef.id,
        'roomId': room.id,
        'ownerId': room.ownerId,
        'tenantEmail': tenantEmail,
        'tenantName': tenantName,
        'roomName': roomName,
        'amountPaid': amount,
        'remainingBalance': remainingBalances.total,
        ...allocation.toFirestore(),
        'paymentDate': Timestamp.fromDate(paymentDate),
        'createdAt': FieldValue.serverTimestamp(),
      });
      transaction.update(roomRef, remainingBalances.toFirestore());

      return Receipt(
        id: receiptRef.id,
        number: receiptNumber,
        paymentId: paymentRef.id,
        roomId: room.id,
        ownerId: room.ownerId,
        tenantEmail: tenantEmail,
        roomName: roomName,
        tenantName: tenantName,
        paymentDate: paymentDate,
        amountPaid: amount,
        remainingBalance: remainingBalances.total,
        rentAmount: allocation.rent,
        electricAmount: allocation.electric,
        waterAmount: allocation.water,
      );
    });
  }

  Stream<List<Receipt>> watchReceiptsForRoom(
    String roomId, {
    String? ownerId,
    String? tenantEmail,
  }) {
    if ((ownerId == null) == (tenantEmail == null)) {
      throw ArgumentError('Provide exactly one receipt access scope.');
    }
    Query<Map<String, dynamic>> query = _receipts.where(
      'roomId',
      isEqualTo: roomId,
    );
    query = ownerId != null
        ? query.where('ownerId', isEqualTo: ownerId)
        : query.where(
            'tenantEmail',
            isEqualTo: tenantEmail!.trim().toLowerCase(),
          );
    return query.snapshots().map((snapshot) {
      final receipts = snapshot.docs.map(Receipt.fromDoc).toList();
      receipts.sort((a, b) => b.paymentDate.compareTo(a.paymentDate));
      return receipts;
    });
  }

  Future<double> previousMeterReading(
    String roomId,
    String ownerId,
    UtilityType type,
  ) async {
    final roomData = (await _rooms.doc(roomId).get()).data();
    if (type == UtilityType.water) {
      final water = roomData?['lastWaterReading'];
      return water is num ? water.toDouble() : 0;
    }
    // Older rooms kept a single reading, which was the electric meter.
    final current =
        roomData?['lastElectricReading'] ?? roomData?['lastMeterReading'];
    if (current is num) return current.toDouble();
    final snapshot = await _meterReadings
        .where('roomId', isEqualTo: roomId)
        .where('ownerId', isEqualTo: ownerId)
        .get();
    if (snapshot.docs.isEmpty) return 0;
    snapshot.docs.sort((a, b) {
      final aDate = (a.data()['readingDate'] as Timestamp).toDate();
      final bDate = (b.data()['readingDate'] as Timestamp).toDate();
      return bDate.compareTo(aDate);
    });
    return ((snapshot.docs.first.data()['currentReading'] ?? 0) as num)
        .toDouble();
  }

  Future<void> applyUtilityCharges(UtilityResult result) async {
    if (!result.totalBill.isFinite ||
        result.totalBill <= 0 ||
        result.shares.isEmpty ||
        result.totalUsage <= 0 ||
        !result.totalUsage.isFinite ||
        !result.ratePerUnit.isFinite ||
        result.shares.length > 249 ||
        result.shares.map((share) => share.room.ownerId).toSet().length != 1 ||
        result.shares.map((share) => share.room.id).toSet().length !=
            result.shares.length ||
        result.shares.any(
          (share) =>
              !share.current.isFinite ||
              !share.previous.isFinite ||
              !share.usage.isFinite ||
              !share.share.isFinite ||
              share.current < 0 ||
              share.previous < 0 ||
              share.current < share.previous ||
              share.share < 0,
        )) {
      throw ArgumentError('The utility bill or meter readings are invalid.');
    }

    final allocatedTotal = result.shares.fold<double>(
      0,
      (total, share) => total + share.share,
    );
    final allocatedUsage = result.shares.fold<double>(
      0,
      (total, share) => total + share.usage,
    );
    if ((allocatedTotal - result.totalBill).abs() > 0.01 ||
        (allocatedUsage - result.totalUsage).abs() > 0.000001) {
      throw ArgumentError('The room shares do not equal the total bill.');
    }

    final billRef = _utilityBills.doc();
    final roomRefs = result.shares
        .map((share) => _rooms.doc(share.room.id))
        .toList();
    final readingRefs = result.shares.map((_) => _meterReadings.doc()).toList();
    final readingDate = DateTime.now();
    final newDueDate = dateOnly(readingDate.add(const Duration(days: 7)));
    await _db.runTransaction((transaction) async {
      final roomSnapshots = <DocumentSnapshot<Map<String, dynamic>>>[];
      for (final roomRef in roomRefs) {
        roomSnapshots.add(await transaction.get(roomRef));
      }

      for (var i = 0; i < result.shares.length; i++) {
        final share = result.shares[i];
        final snapshot = roomSnapshots[i];
        final data = snapshot.data();
        final lastReading = result.type == UtilityType.water
            ? ((data?['lastWaterReading'] ?? 0) as num).toDouble()
            : ((data?['lastElectricReading'] ?? data?['lastMeterReading'] ?? 0)
                      as num)
                  .toDouble();
        if (!snapshot.exists ||
            data == null ||
            data['ownerId'] != share.room.ownerId ||
            lastReading != share.previous) {
          throw StateError(
            'A room or meter reading changed. Reload the readings and try again.',
          );
        }
      }

      transaction.set(billRef, {
        'ownerId': result.shares.first.room.ownerId,
        'utility': result.type.name,
        'totalBill': result.totalBill,
        'totalUsage': result.totalUsage,
        'ratePerUnit': result.ratePerUnit,
        'shares': [
          for (final share in result.shares)
            {
              'roomId': share.room.id,
              'usage': share.usage,
              'share': share.share,
            },
        ],
        'billingDate': Timestamp.fromDate(readingDate),
      });

      for (var i = 0; i < result.shares.length; i++) {
        final share = result.shares[i];
        final data = roomSnapshots[i].data()!;
        final before = RoomBalance.fromData(data);
        final isWater = result.type == UtilityType.water;
        final roomUpdate = <String, dynamic>{
          ...before.addUtility(result.type, share.share).toFirestore(),
          isWater ? 'waterCharges' : 'electricCharges': FieldValue.increment(
            share.share,
          ),
          isWater ? 'lastWaterReading' : 'lastElectricReading': share.current,
        };
        // Electricity and water share one utility due date and the rent due
        // date is left alone. When older utility charges are still unpaid,
        // their earlier due date is kept so a new bill cannot hide a late one.
        if (before.utilities <= 0) {
          roomUpdate['utilityDueDate'] = Timestamp.fromDate(newDueDate);
        }
        transaction.update(roomRefs[i], roomUpdate);
        transaction.set(readingRefs[i], {
          'roomId': share.room.id,
          'ownerId': share.room.ownerId,
          'utility': result.type.name,
          'billId': billRef.id,
          'previousReading': share.previous,
          'currentReading': share.current,
          'usage': share.usage,
          'share': share.share,
          'readingDate': Timestamp.fromDate(readingDate),
        });
      }
    });
  }

  /// Adds one month of rent for every monthly date that has arrived since the
  /// last charge. Rent keeps being charged until the landlord deletes the room.
  ///
  /// A room saved before monthly rent existed has no schedule yet; it gets one
  /// starting at its next monthly date and is never charged for past months.
  Future<void> applyMonthlyRent(String roomId, String ownerId) async {
    final roomRef = _rooms.doc(roomId);
    await _db.runTransaction((transaction) async {
      final snapshot = await transaction.get(roomRef);
      final data = snapshot.data();
      if (!snapshot.exists || data == null || data['ownerId'] != ownerId) {
        return;
      }
      if ('${data['tenantName'] ?? ''}'.trim().isEmpty) return;
      final rent = ((data['monthlyRent'] ?? 0) as num).toDouble();
      final moveInStamp = data['moveInDate'];
      final dueStamp = data['dueDate'];
      if (rent <= 0 || moveInStamp is! Timestamp || dueStamp is! Timestamp) {
        return;
      }
      final moveIn = dateOnly(moveInStamp.toDate());
      final today = dateOnly(DateTime.now());
      final balances = RoomBalance.fromData(data);
      final dueDate = dateOnly(dueStamp.toDate());
      final isLegacySchedule =
          data['rentScheduleVersion'] != Room.currentRentScheduleVersion;

      final stored = data['nextRentChargeDate'];
      if (stored is! Timestamp) {
        transaction.update(roomRef, {
          'nextRentChargeDate': Timestamp.fromDate(
            Room.nextAnniversary(moveIn, today),
          ),
          'rentScheduleVersion': Room.currentRentScheduleVersion,
        });
        return;
      }

      if (isLegacySchedule) {
        final payments = await _payments
            .where('roomId', isEqualTo: roomId)
            .where('ownerId', isEqualTo: ownerId)
            .get();
        final rentPaid = payments.docs.fold<double>(0, (total, payment) {
          final amount = payment.data()['rentAmount'];
          return total + (amount is num ? amount.toDouble() : 0);
        });
        final schedule = reconcileRentSchedule(
          balances: balances,
          monthlyRent: rent,
          rentPaid: rentPaid,
          moveInDate: moveIn,
          throughDate: today,
        );
        transaction.update(roomRef, {
          ...schedule.balances.toFirestore(),
          'dueDate': Timestamp.fromDate(schedule.dueDate),
          'nextRentChargeDate': Timestamp.fromDate(
            schedule.nextRentChargeDate,
          ),
          'rentScheduleVersion': Room.currentRentScheduleVersion,
        });
        return;
      }

      final next = dateOnly(stored.toDate());
      if (next.isAfter(today)) return;

      final accrual = accrueRent(
        balances: balances,
        monthlyRent: rent,
        moveInDate: moveIn,
        dueDate: dueDate,
        nextRentChargeDate: next,
        throughDate: today,
      );
      transaction.update(roomRef, {
        ...accrual.balances.toFirestore(),
        'dueDate': Timestamp.fromDate(accrual.dueDate),
        'nextRentChargeDate': Timestamp.fromDate(accrual.nextRentChargeDate),
        'rentScheduleVersion': Room.currentRentScheduleVersion,
      });
    });
  }

  Future<ReminderLog> sendReminder(Room room) async {
    final ref = _reminders.doc();
    return _db.runTransaction((transaction) async {
      final snapshot = await transaction.get(_rooms.doc(room.id));
      final data = snapshot.data();
      if (!snapshot.exists || data == null || data['ownerId'] != room.ownerId) {
        throw StateError(
          'You are not allowed to send a reminder for this room.',
        );
      }

      final amountDue = ((data['balance'] ?? 0) as num).toDouble();
      if (amountDue <= 0) {
        throw StateError('This room has no outstanding balance.');
      }
      final tenantEmail = data['tenantEmail'] as String?;
      if (tenantEmail == null || tenantEmail.isEmpty) {
        throw StateError(
          'Add the tenant email before sending an in-app reminder.',
        );
      }
      final now = DateTime.now();
      final balances = RoomBalance.fromData(data);
      final rentTimestamp = data['dueDate'];
      final rentDue = rentTimestamp is Timestamp
          ? rentTimestamp.toDate()
          : room.dueDate;
      final utilityTimestamp = data['utilityDueDate'];
      final utilityDue = utilityTimestamp is Timestamp
          ? utilityTimestamp.toDate()
          : rentDue;
      final dueDates = <DateTime>[
        if (balances.rent > 0) rentDue,
        if (balances.utilities > 0) utilityDue,
      ]..sort();
      final dueDate = dueDates.isEmpty ? rentDue : dueDates.first;
      final roomName = data['name'] as String;
      final tenantName = data['tenantName'] as String;
      transaction.set(ref, {
        'roomId': room.id,
        'ownerId': room.ownerId,
        'tenantEmail': tenantEmail,
        'roomName': roomName,
        'tenantName': tenantName,
        'amountDue': amountDue,
        'dueDate': Timestamp.fromDate(dueDate),
        'sentAt': Timestamp.fromDate(now),
      });
      return ReminderLog(
        id: ref.id,
        roomId: room.id,
        ownerId: room.ownerId,
        tenantEmail: tenantEmail,
        roomName: roomName,
        tenantName: tenantName,
        amountDue: amountDue,
        dueDate: dueDate,
        sentAt: now,
      );
    });
  }

  Stream<List<ReminderLog>> watchRemindersForOwner(String ownerId) => _reminders
      .where('ownerId', isEqualTo: ownerId)
      .snapshots()
      .map((snapshot) => _sortedReminders(snapshot.docs));

  Stream<List<ReminderLog>> watchRemindersForTenant(String email) => _reminders
      .where('tenantEmail', isEqualTo: email.trim().toLowerCase())
      .snapshots()
      .map((snapshot) => _sortedReminders(snapshot.docs));

  List<ReminderLog> _sortedReminders(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    final reminders = docs.map(ReminderLog.fromDoc).toList();
    reminders.sort((a, b) => b.sentAt.compareTo(a.sentAt));
    return reminders;
  }
}
