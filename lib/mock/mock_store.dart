import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../models/receipt.dart';
import '../models/reminder_log.dart';
import '../models/room.dart';
import '../models/utility.dart';

/// MOCK BACKEND for Milestone 3.
///
/// Payments, receipts, utility charges, meter readings, and reminders are
/// kept in memory only. They are lost when the app restarts and are not saved
/// to Firebase. Rooms and accounts are NOT mock: they are real Firestore data.
///
/// Milestone 4 replaces this class with Firestore repositories (see
/// docs/BACKEND_AND_DATABASE.md). The screens only call the methods below, so
/// they will not need to change much.
class MockStore extends ChangeNotifier {
  final List<Receipt> _receipts = [];
  final List<ReminderLog> _reminders = [];
  final Map<String, double> _lastReadings = {};
  final Map<String, double> _balanceChange = {};
  final Map<String, double> _utilityCharged = {};
  final Map<String, DateTime> _dueOverride = {};
  int _receiptCount = 0;

  /// Shows the stored room with mock payments and utility charges applied.
  Room adjust(Room room) {
    final change = _balanceChange[room.id] ?? 0;
    final due = _dueOverride[room.id];
    if (change == 0 && due == null) return room;
    return room.copyWith(
      balance: math.max(0.0, room.balance + change),
      dueDate: due,
    );
  }

  // ---- Payments and receipts (Wireframes 5 and 6) -------------------------

  /// Mock of the "record payment" backend function.
  Receipt recordPayment({
    required Room room,
    required double amount,
    required DateTime date,
  }) {
    final current = adjust(room).balance;
    final applied = math.min(amount, current);
    _balanceChange[room.id] = (_balanceChange[room.id] ?? 0) - applied;
    _receiptCount++;
    final receipt = Receipt(
      number: 'R-${date.year}-${_receiptCount.toString().padLeft(4, '0')}',
      roomId: room.id,
      roomName: room.name,
      tenantName: room.tenantName,
      paymentDate: date,
      amountPaid: amount,
      remainingBalance: current - applied,
    );
    _receipts.insert(0, receipt);
    notifyListeners();
    return receipt;
  }

  List<Receipt> receiptsForRoom(String roomId) =>
      _receipts.where((r) => r.roomId == roomId).toList();

  double paymentsMade(String roomId) =>
      receiptsForRoom(roomId).fold<double>(0, (sum, r) => sum + r.amountPaid);

  // ---- Meter readings and utility charges (Wireframes 7 and 8) ------------

  /// Mock of the "last meter reading" lookup. Rooms start from a made-up
  /// reading (for example Room 101 starts at 900) until charges are applied.
  double previousReading(Room room) =>
      _lastReadings[room.id] ?? _seedReading(room);

  double _seedReading(Room room) {
    final digits = RegExp(r'\d+').firstMatch(room.name)?.group(0);
    final n = int.tryParse(digits ?? '') ?? room.name.length;
    return 800.0 + (n % 10) * 100;
  }

  /// Mock of the "apply utility charges" backend function. Adds each room's
  /// share to its balance, saves the new reading, and sets a due date seven
  /// days from today when the current due date is earlier.
  void applyUtilityCharges(UtilityResult result) {
    final today = DateTime.now();
    final newDue = DateTime(today.year, today.month, today.day + 7);
    for (final s in result.shares) {
      _lastReadings[s.room.id] = s.current;
      _balanceChange[s.room.id] = (_balanceChange[s.room.id] ?? 0) + s.share;
      _utilityCharged[s.room.id] = (_utilityCharged[s.room.id] ?? 0) + s.share;
      if (dateOnly(s.room.dueDate).isBefore(newDue)) {
        _dueOverride[s.room.id] = newDue;
      }
    }
    notifyListeners();
  }

  double utilityCharged(String roomId) => _utilityCharged[roomId] ?? 0;

  // ---- Reminders (Wireframes 9 and 11) -------------------------------------

  /// Mock of the "send reminder" backend function.
  ReminderLog sendReminder(Room room) {
    final log = ReminderLog(
      roomId: room.id,
      roomName: room.name,
      tenantName: room.tenantName,
      amountDue: room.balance,
      dueDate: room.dueDate,
      sentAt: DateTime.now(),
    );
    _reminders.insert(0, log);
    notifyListeners();
    return log;
  }

  List<ReminderLog> remindersForRoom(String roomId) =>
      _reminders.where((r) => r.roomId == roomId).toList();

  ReminderLog? get lastReminder => _reminders.isEmpty ? null : _reminders.first;

  ReminderLog? lastReminderForRoom(String roomId) {
    final list = remindersForRoom(roomId);
    return list.isEmpty ? null : list.first;
  }
}
