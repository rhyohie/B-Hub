import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/room.dart';
import '../utils/format.dart';
import 'common.dart';

/// Bottom sheet that lets the landlord choose a room (used by Record Payment).
/// Returns the selected room, or null when the sheet is dismissed.
Future<Room?> pickRoom(BuildContext context, List<Room> rooms) {
  return showModalBottomSheet<Room>(
    context: context,
    showDragHandle: true,
    builder: (sheetContext) {
      final now = DateTime.now();
      final listHeight = math.min(
        rooms.length * 72.0,
        MediaQuery.sizeOf(sheetContext).height * 0.6,
      );
      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text(
                'Select a room',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ),
            SizedBox(
              height: listHeight,
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final room in rooms)
                    Material(
                      color: Theme.of(sheetContext).colorScheme.surface,
                      child: ListTile(
                        title: Text(room.name),
                        subtitle: Text(
                          '${room.tenantName} - ${peso(room.balance)}',
                        ),
                        trailing: StatusChip(room.statusAt(now)),
                        onTap: () => Navigator.of(sheetContext).pop(room),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      );
    },
  );
}
