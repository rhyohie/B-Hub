import 'dart:async';

import 'package:flutter/foundation.dart';

import '../mock/mock_store.dart';
import '../models/room.dart';

/// Holds the live list of rooms so that every screen shares one Firestore
/// listener (this keeps the number of document reads low).
///
/// When a [MockStore] is given, mock payments and utility charges are applied
/// on top of the stored rooms, so balances and statuses react to them.
class RoomsController extends ChangeNotifier {
  RoomsController(Stream<List<Room>> stream, {MockStore? mock}) : _mock = mock {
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
    _mock?.addListener(notifyListeners);
  }

  final MockStore? _mock;
  late final StreamSubscription<List<Room>> _subscription;
  List<Room> _stored = const [];
  bool _loading = true;
  String? _error;

  /// Rooms as shown in the app (stored data plus mock adjustments).
  List<Room> get rooms {
    final mock = _mock;
    if (mock == null) return _stored;
    return _stored.map(mock.adjust).toList(growable: false);
  }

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
    _mock?.removeListener(notifyListeners);
    _subscription.cancel();
    super.dispose();
  }
}
