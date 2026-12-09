import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/rooms_controller.dart';
import '../../models/reminder_log.dart';
import '../../models/room.dart';
import '../../services/backend_repository.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/common.dart';
import '../../widgets/ui_kit.dart';

/// Wireframe 9: Reminders (Reminders tab).
///
/// The lists use real room data and reminders are persisted in Firestore.
class RemindersScreen extends StatelessWidget {
  const RemindersScreen({super.key, required this.ownerId});

  final String ownerId;

  Future<void> _send(BuildContext context, Room room) async {
    final backend = context.read<BackendRepository>();
    final messenger = ScaffoldMessenger.of(context);
    try {
      await backend.sendReminder(room);
      if (context.mounted) {
        messenger.showSnackBar(
          SnackBar(content: Text('Reminder sent to ${room.tenantName}.')),
        );
      }
    } catch (error) {
      if (context.mounted) {
        messenger.showSnackBar(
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
  }

  Widget _roomCard(
    BuildContext context,
    Room room,
    List<ReminderLog> reminders, {
    required bool overdue,
  }) {
    final last = reminders.where((r) => r.roomId == room.id).firstOrNull;
    final hasEmail = room.tenantEmail != null;
    return InfoCard(
      accentColor: overdue ? AppTheme.overdue : AppTheme.unpaid,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AvatarBadge(room.tenantName, size: 42),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      room.tenantName,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    Text(
                      room.name,
                      style: const TextStyle(
                        color: AppTheme.muted,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    peso(room.balance),
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  Text(
                    'Due ${shortDate(room.nextDueDate)}',
                    style: const TextStyle(
                      color: AppTheme.muted,
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: last == null
                    ? Text(
                        hasEmail
                            ? 'No reminder sent yet'
                            : 'Add the tenant email to send reminders',
                        style: const TextStyle(
                          color: AppTheme.muted,
                          fontSize: 12.5,
                        ),
                      )
                    : Row(
                        children: [
                          const Icon(
                            Icons.done_all,
                            size: 16,
                            color: AppTheme.paid,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              'Sent ${shortDateTime(last.sentAt)}',
                              style: const TextStyle(
                                color: AppTheme.muted,
                                fontSize: 12.5,
                              ),
                            ),
                          ),
                        ],
                      ),
              ),
              FilledButton.icon(
                onPressed: hasEmail ? () => _send(context, room) : null,
                icon: const Icon(Icons.send_rounded, size: 18),
                label: const Text('Send Reminder'),
                style: FilledButton.styleFrom(
                  backgroundColor: overdue ? AppTheme.accent : AppTheme.blue,
                  minimumSize: const Size(0, 44),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _emptyCard(IconData icon, String text) {
    return InfoCard(
      child: Row(
        children: [
          IconCircle(
            icon,
            color: AppTheme.paid,
            background: AppTheme.paidLight,
            size: 38,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(text, style: const TextStyle(color: AppTheme.muted)),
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
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
              children: [
                SectionTitle(
                  'Due soon',
                  trailing: Text(
                    '${dueSoon.length}',
                    style: const TextStyle(
                      color: AppTheme.muted,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (dueSoon.isEmpty)
                  _emptyCard(
                    Icons.event_available_outlined,
                    'No balances are due within three days.',
                  ),
                for (final room in dueSoon)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _roomCard(context, room, reminders, overdue: false),
                  ),
                SectionTitle(
                  'Overdue',
                  trailing: Text(
                    '${overdue.length}',
                    style: const TextStyle(
                      color: AppTheme.muted,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (overdue.isEmpty)
                  _emptyCard(
                    Icons.thumb_up_alt_outlined,
                    'No balances are overdue.',
                  ),
                for (final room in overdue)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _roomCard(context, room, reminders, overdue: true),
                  ),
                const SizedBox(height: 14),
                Center(
                  child: Text(
                    last == null
                        ? 'No reminders sent yet.'
                        : 'Last sent: ${last.tenantName} - ${shortDateTime(last.sentAt)}',
                    style: const TextStyle(
                      color: AppTheme.muted,
                      fontSize: 12.5,
                    ),
                  ),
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
