import 'package:cloud_firestore/cloud_firestore.dart';

import '../logic/rent_calculator.dart';
import '../models/room.dart';
import '../models/room_balance.dart';

/// Reads and writes the `rooms` collection.
class RoomRepository {
  RoomRepository({FirebaseFirestore? firestore})
    : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _rooms =>
      _db.collection('rooms');
  CollectionReference<Map<String, dynamic>> get _payments =>
      _db.collection('payments');

  /// Rooms owned by a landlord.
  Stream<List<Room>> watchOwnerRooms(String ownerId) =>
      _watch(_rooms.where('ownerId', isEqualTo: ownerId));

  /// Rooms linked to a tenant by email.
  Stream<List<Room>> watchTenantRooms(String email) => _watch(
    _rooms.where('tenantEmail', isEqualTo: email.trim().toLowerCase()),
  );

  // Sorting is done on the device so that no composite index is needed.
  Stream<List<Room>> _watch(Query<Map<String, dynamic>> query) {
    return query.snapshots().map((snap) {
      final rooms = snap.docs.map(Room.fromDoc).toList();
      rooms.sort((a, b) => compareRoomNames(a.name, b.name));
      return rooms;
    });
  }

  Future<void> addRoom(Room room) => _rooms.add(room.toNewMap());

  Future<void> updateRoom(Room room) async {
    final roomRef = _rooms.doc(room.id);
    await _db.runTransaction((transaction) async {
      final snapshot = await transaction.get(roomRef);
      final data = snapshot.data();
      if (!snapshot.exists || data == null) {
        throw StateError('The room no longer exists.');
      }

      final previousRent = ((data['monthlyRent'] ?? 0) as num).toDouble();
      final originalBalances = RoomBalance.fromData(data);
      var balances = originalBalances.adjustRent(
        room.monthlyRent - previousRent,
      );
      final storedMoveIn = data['moveInDate'];
      final moveInChanged =
          storedMoveIn is! Timestamp ||
          dateOnly(storedMoveIn.toDate()) != dateOnly(room.moveInDate);
      final rentChanged = room.monthlyRent != previousRent;
      var dueDate = room.dueDate;
      DateTime? nextRentChargeDate;
      var updateRentScheduleVersion = false;
      if (storedMoveIn is Timestamp &&
          (moveInChanged || rentChanged) &&
          room.monthlyRent > 0) {
        final payments = await _payments
            .where('roomId', isEqualTo: room.id)
            .where('ownerId', isEqualTo: room.ownerId)
            .get();
        final rentPaid = payments.docs.fold<double>(0, (total, payment) {
          final amount = payment.data()['rentAmount'];
          return total + (amount is num ? amount.toDouble() : 0);
        });
        final schedule = reconcileRentSchedule(
          balances: originalBalances,
          monthlyRent: room.monthlyRent,
          rentPaid: rentPaid,
          moveInDate: room.moveInDate,
          throughDate: DateTime.now(),
        );
        balances = schedule.balances;
        dueDate = schedule.dueDate;
        nextRentChargeDate = schedule.nextRentChargeDate;
        updateRentScheduleVersion = true;
      } else if (moveInChanged) {
        nextRentChargeDate = Room.nextAnniversary(
          room.moveInDate,
          DateTime.now(),
        );
        updateRentScheduleVersion = true;
      }
      final update = room.toEditMap(
        balances: balances,
        dueDate: dueDate,
        nextRentChargeDate: nextRentChargeDate,
      );
      if (updateRentScheduleVersion) {
        update['rentScheduleVersion'] = Room.currentRentScheduleVersion;
      }
      transaction.update(roomRef, update);
    });
  }

  /// Deletes the room and its tenant link. Monthly rent stops with it.
  Future<void> deleteRoom(String roomId) => _rooms.doc(roomId).delete();
}
