import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/room.dart';

/// Holds the live list of rooms so that every screen shares one Firestore
/// listener (this keeps the number of document reads low).
class RoomsController extends ChangeNotifier {
  RoomsController(Stream<List<Room>> stream) {
    _subscription = stream.listen(
      (rooms) {
        _stored = rooms;
        _loading = false;
        _error = null;
        notifyListeners();
      },
      onError: (Object error) {
        _loading = false;
        _error = 'Could not load rooms. Check your connection and permissions.';
        notifyListeners();
      },
    );
  }

  late final StreamSubscription<List<Room>> _subscription;
  List<Room> _stored = const [];
  bool _loading = true;
  String? _error;

  List<Room> get rooms => _stored;

  bool get loading => _loading;
  String? get error => _error;

  int get occupiedCount => rooms.where((r) => r.tenantName.isNotEmpty).length;

  int paidCount(DateTime now) =>
      rooms.where((r) => r.statusAt(now) == RoomStatus.paid).length;

  int unpaidCount(DateTime now) => rooms.length - paidCount(now);

  /// Rooms that are due soon or already overdue.
  List<Room> needingAttention(DateTime now) => rooms
      .where((r) => r.isDueSoon(now) || r.statusAt(now) == RoomStatus.overdue)
      .toList();

  bool nameExists(String name, {String? exceptId}) {
    final wanted = name.trim().toLowerCase();
    return _stored.any(
      (r) => r.id != exceptId && r.name.trim().toLowerCase() == wanted,
    );
  }

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
