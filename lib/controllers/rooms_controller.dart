import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/room.dart';

/// Holds the live list of rooms so that every screen shares one Firestore
/// listener (this keeps the number of document reads low).
class RoomsController extends ChangeNotifier {
  /// [chargeRent] adds a month of rent to a room whose monthly date has
  /// arrived. Only the landlord's controller passes it.
  RoomsController(
    Stream<List<Room>> stream, {
    Future<void> Function(Room room)? chargeRent,
  }) : _stream = stream,
       _chargeRent = chargeRent {
    _listen();
    _timer = chargeRent == null
        ? null
        : Timer.periodic(const Duration(hours: 1), (_) => _chargeDueRent());
  }

  final Stream<List<Room>> _stream;
  final Future<void> Function(Room room)? _chargeRent;

  // Checks again every hour so a landlord who leaves the app open over a
  // monthly date still gets the charge.
  late final Timer? _timer;

  // Each room and date is tried once per session so a failure cannot loop.
  final Set<String> _attempted = {};

  late StreamSubscription<List<Room>> _subscription;
  List<Room> _stored = const [];
  bool _loading = true;
  String? _error;
  String? _rentError;

  void _listen({Completer<void>? firstSnapshot}) {
    _subscription = _stream.listen(
      (rooms) {
        _stored = rooms;
        _loading = false;
        _error = null;
        notifyListeners();
        _chargeDueRent();
        if (firstSnapshot != null && !firstSnapshot.isCompleted) {
          firstSnapshot.complete();
        }
      },
      onError: (Object error, StackTrace stackTrace) {
        _loading = false;
        _error = 'Could not load rooms. Check your connection and permissions.';
        notifyListeners();
        if (firstSnapshot != null && !firstSnapshot.isCompleted) {
          firstSnapshot.completeError(error, stackTrace);
        }
      },
    );
  }

  List<Room> get rooms => _stored;

  bool get loading => _loading;
  String? get error => _error;
  String? get rentError => _rentError;

  /// Reopens the room stream and waits for its latest snapshot.
  Future<void> reload() async {
    await _subscription.cancel();
    _attempted.clear();
    final firstSnapshot = Completer<void>();
    _listen(firstSnapshot: firstSnapshot);
    await firstSnapshot.future;
  }

  int get occupiedCount => rooms.where((r) => r.tenantName.isNotEmpty).length;

  int paidCount(DateTime now) =>
      rooms.where((r) => r.statusAt(now) == RoomStatus.paid).length;

  int unpaidCount(DateTime now) => rooms.length - paidCount(now);

  /// Everything still owed across all rooms.
  double get totalOutstanding => rooms.fold(0.0, (sum, r) => sum + r.balance);

  /// The part of the outstanding total that is already past its due date.
  double overdueAmount(DateTime now) => rooms
      .where((r) => r.statusAt(now) == RoomStatus.overdue)
      .fold(0.0, (sum, r) => sum + r.balance);

  /// Rooms that still owe something, earliest due date first.
  List<Room> upcoming({int limit = 3}) {
    final owing = rooms.where((r) => r.balance > 0).toList()
      ..sort((a, b) => a.nextDueDate.compareTo(b.nextDueDate));
    return owing.take(limit).toList();
  }

  /// Rooms that are due soon or already overdue.
  List<Room> needingAttention(DateTime now) => rooms
      .where((r) => r.isDueSoon(now) || r.statusAt(now) == RoomStatus.overdue)
      .toList();

  void _chargeDueRent() {
    final charge = _chargeRent;
    if (charge == null) return;
    final today = dateOnly(DateTime.now());
    for (final room in _stored) {
      if (room.tenantName.isEmpty) continue;
      final next = room.nextRentChargeDate;
      final due =
          room.rentScheduleVersion < Room.currentRentScheduleVersion ||
          next == null ||
          !dateOnly(next).isAfter(today);
      if (!due) continue;
      final key = '${room.id}:${next?.millisecondsSinceEpoch}';
      if (!_attempted.add(key)) continue;
      unawaited(_chargeAndReport(charge, room, key));
    }
  }

  Future<void> _chargeAndReport(
    Future<void> Function(Room) charge,
    Room room,
    String key,
  ) async {
    try {
      await charge(room);
      if (_rentError != null) {
        _rentError = null;
        notifyListeners();
      }
    } catch (error) {
      _attempted.remove(key);
      _rentError = 'Automatic rent update failed. Check your connection and Firestore rules.';
      debugPrint('Automatic rent update failed: $error');
      notifyListeners();
    }
  }

  bool nameExists(String name, {String? exceptId}) {
    final wanted = name.trim().toLowerCase();
    return _stored.any(
      (r) => r.id != exceptId && r.name.trim().toLowerCase() == wanted,
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _subscription.cancel();
    super.dispose();
  }
}
