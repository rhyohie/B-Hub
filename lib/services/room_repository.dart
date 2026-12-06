import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/room.dart';
import '../models/room_balance.dart';

/// Reads and writes the `rooms` collection.
class RoomRepository {
  RoomRepository({FirebaseFirestore? firestore})
    : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _rooms =>
      _db.collection('rooms');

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
      final balances = RoomBalance.fromData(data)
          .adjustRent(room.monthlyRent - previousRent);
      transaction.update(roomRef, room.toEditMap(balances: balances));
    });
  }
}
