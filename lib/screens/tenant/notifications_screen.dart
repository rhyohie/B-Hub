import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/rooms_controller.dart';
import '../../models/reminder_log.dart';
import '../../services/backend_repository.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/common.dart';
import '../../widgets/ui_kit.dart';

/// Wireframe 11: Notifications (tenant). The tenant only reads own reminders.
class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key, required this.email});

  final String email;

  @override
  Widget build(BuildContext context) {
    final rooms = context.watch<RoomsController>();
    final reminderStream = context
        .read<BackendRepository>()
        .watchRemindersForTenant(email);
    final room = rooms.rooms.isEmpty ? null : rooms.rooms.first;

    Widget body;
    if (rooms.loading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (rooms.error != null) {
      body = MessageView(rooms.error!, icon: Icons.error_outline);
    } else if (room == null) {
      body = const MessageView(
        'No room is linked to this account. Please contact your landlord.',
        icon: Icons.link_off,
        title: 'No room linked',
      );
    } else {
      body = StreamBuilder<List<ReminderLog>>(
        stream: reminderStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return MessageView(
              backendErrorMessage(
                snapshot.error!,
                fallback: 'Could not load notifications. Check your connection and permissions.',
              ),
              icon: Icons.error_outline,
            );
          }
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final reminders = snapshot.data ?? const <ReminderLog>[];
          return ContentWidth(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 28),
              children: [
                if (reminders.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 40),
                    child: MessageView(
                      'When your landlord sends a payment reminder, it will appear here.',
                      icon: Icons.notifications_none_rounded,
                      title: 'No reminders yet',
                    ),
                  ),
                for (final reminder in reminders)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: InfoCard(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const IconCircle(
                            Icons.notifications_active_rounded,
                            color: AppTheme.accent,
                            background: AppTheme.accentLight,
                            size: 44,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Expanded(
                                      child: Text(
                                        'Payment reminder',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                    if (DateTime.now()
                                            .difference(reminder.sentAt)
                                            .inHours <
                                        24)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 9,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppTheme.accent,
                                          borderRadius: BorderRadius.circular(
                                            20,
                                          ),
                                        ),
                                        child: const Text(
                                          'New',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Your balance of ${peso(reminder.amountDue)} is due on ${shortDate(reminder.dueDate)}.',
                                  style: const TextStyle(height: 1.35),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  shortDateTime(reminder.sentAt),
                                  style: const TextStyle(
                                    color: AppTheme.muted,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                if (reminders.isNotEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 6),
                    child: Center(
                      child: Text(
                        'These reminders are for your reference only.',
                        style: TextStyle(color: AppTheme.muted, fontSize: 12.5),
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
        'Notifications',
        subtitle: 'Reminders from your landlord',
        showSignOut: true,
      ),
      body: body,
    );
  }
}
