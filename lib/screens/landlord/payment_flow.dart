import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/rooms_controller.dart';
import '../../models/room.dart';
import '../../utils/transitions.dart';
import '../../widgets/room_picker.dart';
import 'record_payment_screen.dart';

/// Starts the Record Payment flow. When no [room] is given, the landlord first
/// chooses a room that still has a balance (used by the dashboard button).
Future<void> startRecordPayment(BuildContext context, {Room? room}) async {
  final navigator = Navigator.of(context);
  final messenger = ScaffoldMessenger.of(context);

  var target = room;
  // A room chosen from the bottom sheet opens the next screen by sliding up.
  final fromSheet = target == null;
  if (target == null) {
    final candidates = context
        .read<RoomsController>()
        .rooms
        .where((r) => r.balance > 0)
        .toList();
    if (candidates.isEmpty) {
      messenger.showSnackBar(
        const SnackBar(content: Text('No room has an outstanding balance.')),
      );
      return;
    }
    target = await pickRoom(context, candidates);
  }

  final selected = target;
  if (selected == null) return;
  Widget build(BuildContext _) => RecordPaymentScreen(room: selected);
  navigator.push(
    fromSheet
        ? slideUpRoute<void>(build)
        : MaterialPageRoute<void>(builder: build),
  );
}
