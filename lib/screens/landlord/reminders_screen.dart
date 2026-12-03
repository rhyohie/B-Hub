import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/rooms_controller.dart';
import '../../mock/mock_store.dart';
import '../../models/room.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/common.dart';

/// Wireframe 9: Reminders (Reminders tab).
///
/// The lists use real room data. Sending a reminder is MOCK (MockStore).
class RemindersScreen extends StatelessWidget {
  const RemindersScreen({super.key});

  Widget _roomCard(BuildContext context, Room room, MockStore store, {required bool overdue}) {
    final last = store.lastReminderForRoom(room.id);
    return InfoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${room.tenantName} - ${room.name}',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            '${peso(room.balance)}  |  Due ${shortDate(room.dueDate)}',
            style: const TextStyle(color: AppTheme.muted),
          ),
          if (last != null) ...[
            const SizedBox(height: 4),
            Text(
              'Last reminder: ${shortDateTime(last.sentAt)}',
              style: const TextStyle(color: AppTheme.muted, fontSize: 12.5),
            ),
          ],
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton(
              onPressed: () {
                store.sendReminder(room);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Reminder sent to ${room.tenantName}.')),
                );
              },
              style: FilledButton.styleFrom(
                backgroundColor: overdue ? AppTheme.accent : AppTheme.blue,
              ),
              child: const Text('Send Reminder'),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final rooms = context.watch<RoomsController>();
    final store = context.watch<MockStore>();
    final now = DateTime.now();

    final dueSoon = rooms.rooms.where((r) => r.isDueSoon(now)).toList();
    final overdue =
        rooms.rooms.where((r) => r.statusAt(now) == RoomStatus.overdue).toList();
    final last = store.lastReminder;

    Widget body;
    if (rooms.loading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (rooms.error != null) {
      body = MessageView(rooms.error!, icon: Icons.error_outline);
    } else {
      body = ContentWidth(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const MockNotice(
              'Reminders are kept on this device only and appear in the tenant Notifications of this app session. Saving to Firebase is added in Milestone 4.',
            ),
            const SectionTitle('Due soon'),
            if (dueSoon.isEmpty)
              const InfoCard(
                child: Text(
                  'No balances are due within three days.',
                  style: TextStyle(color: AppTheme.muted),
                ),
              ),
            for (final room in dueSoon)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _roomCard(context, room, store, overdue: false),
              ),
            const SectionTitle('Overdue'),
            if (overdue.isEmpty)
              const InfoCard(
                child: Text(
                  'No balances are overdue.',
                  style: TextStyle(color: AppTheme.muted),
                ),
              ),
            for (final room in overdue)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _roomCard(context, room, store, overdue: true),
              ),
            const SizedBox(height: 12),
            Text(
              last == null
                  ? 'No reminders sent yet.'
                  : 'Last sent: ${last.tenantName} - ${shortDateTime(last.sentAt)}',
              style: const TextStyle(color: AppTheme.muted, fontSize: 12.5),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: bhAppBar(
        context,
        'Reminders',
        subtitle: 'Review and send due-date reminders',
        showSignOut: true,
      ),
      body: body,
    );
  }
}
