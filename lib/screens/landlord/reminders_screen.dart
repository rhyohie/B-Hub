import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/rooms_controller.dart';
import '../../models/reminder_log.dart';
import '../../models/room.dart';
import '../../services/backend_repository.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/common.dart';

/// Wireframe 9: Reminders (Reminders tab).
///
/// The lists use real room data and reminders are persisted in Firestore.
class RemindersScreen extends StatelessWidget {
  const RemindersScreen({super.key, required this.ownerId});

  final String ownerId;

  Widget _roomCard(
    BuildContext context,
    Room room,
    List<ReminderLog> reminders, {
    required bool overdue,
  }) {
    final last = reminders.where((r) => r.roomId == room.id).firstOrNull;
    final backend = context.read<BackendRepository>();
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
              onPressed: room.tenantEmail == null
                  ? null
                  : () async {
                      try {
                        await backend.sendReminder(room);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Reminder sent to ${room.tenantName}.',
                              ),
                            ),
                          );
                        }
                      } catch (error) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                backendErrorMessage(
                                  error,
                                  fallback: 'Could not save the reminder. Check the tenant email and try again.',
                                ),
                              ),
                            ),
                          );
                        }
                      }
                    },
              style: FilledButton.styleFrom(
                backgroundColor: overdue ? AppTheme.accent : AppTheme.blue,
              ),
              child: Text(
                room.tenantEmail == null
                    ? 'Tenant email required'
                    : 'Send Reminder',
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final rooms = context.watch<RoomsController>();
    final reminderStream = context
        .read<BackendRepository>()
        .watchRemindersForOwner(ownerId);
    final now = DateTime.now();

    final dueSoon = rooms.rooms.where((r) => r.isDueSoon(now)).toList();
    final overdue = rooms.rooms
        .where((r) => r.statusAt(now) == RoomStatus.overdue)
        .toList();

    Widget body;
    if (rooms.loading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (rooms.error != null) {
      body = MessageView(rooms.error!, icon: Icons.error_outline);
    } else {
      body = StreamBuilder<List<ReminderLog>>(
        stream: reminderStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return MessageView(
              backendErrorMessage(
                snapshot.error!,
                fallback: 'Could not load reminders. Check your connection and permissions.',
              ),
              icon: Icons.error_outline,
            );
          }
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final reminders = snapshot.data ?? const <ReminderLog>[];
          final last = reminders.isEmpty ? null : reminders.first;
          return ContentWidth(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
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
                    child: _roomCard(context, room, reminders, overdue: false),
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
                    child: _roomCard(context, room, reminders, overdue: true),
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
        },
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
