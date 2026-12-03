import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/room.dart';

/// Reads and writes the `rooms` collection.
class RoomRepository {
  RoomRepository({FirebaseFirestore? firestore})
      : _rooms = (firestore ?? FirebaseFirestore.instance).collection('rooms');

  final CollectionReference<Map<String, dynamic>> _rooms;

  /// Rooms owned by a landlord.
  Stream<List<Room>> watchOwnerRooms(String ownerId) =>
      _watch(_rooms.where('ownerId', isEqualTo: ownerId));

  /// Rooms linked to a tenant by email.
  Stream<List<Room>> watchTenantRooms(String email) =>
      _watch(_rooms.where('tenantEmail', isEqualTo: email.trim().toLowerCase()));

  // Sorting is done on the device so that no composite index is needed.
  Stream<List<Room>> _watch(Query<Map<String, dynamic>> query) {
    return query.snapshots().map((snap) {
      final rooms = snap.docs.map(Room.fromDoc).toList();
      rooms.sort((a, b) => compareRoomNames(a.name, b.name));
      return rooms;
    });
  }

  Future<void> addRoom(Room room) => _rooms.add(room.toNewMap());

  Future<void> updateRoom(Room room) =>
      _rooms.doc(room.id).update(room.toEditMap());
}
