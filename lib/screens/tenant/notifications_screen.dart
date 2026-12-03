import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/app_navigation.dart';
import '../../controllers/rooms_controller.dart';
import '../../mock/mock_store.dart';
import '../../models/reminder_log.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/common.dart';

/// Wireframe 11: Notifications (tenant). The tenant only reads reminders.
///
/// The room link is real. The reminders come from MockStore, so a reminder
/// sent by the landlord appears here during the same app session.
class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final rooms = context.watch<RoomsController>();
    final store = context.watch<MockStore>();
    final nav = context.read<AppNavigation>();
    final room = rooms.rooms.isEmpty ? null : rooms.rooms.first;
    final List<ReminderLog> reminders =
        room == null ? const <ReminderLog>[] : store.remindersForRoom(room.id);

    Widget body;
    if (rooms.loading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (rooms.error != null) {
      body = MessageView(rooms.error!, icon: Icons.error_outline);
    } else if (room == null) {
      body = const MessageView(
        'No room is linked to this account. Please contact your landlord.',
        icon: Icons.link_off,
      );
    } else {
      body = ContentWidth(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const MockNotice(
              'Reminders sent by the landlord on this device appear here. Saving to Firebase is added in Milestone 4.',
            ),
            const SizedBox(height: 12),
            if (reminders.isEmpty)
              const InfoCard(
                child: Text('No reminders yet.', style: TextStyle(color: AppTheme.muted)),
              ),
            for (final reminder in reminders)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: InfoCard(
                  onTap: () => nav.setTenantTab(0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Payment reminder',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                          if (DateTime.now().difference(reminder.sentAt).inHours < 24)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                              decoration: BoxDecoration(
                                color: AppTheme.accent,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Text(
                                'New',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Your balance of ${peso(reminder.amountDue)} is due on ${shortDate(reminder.dueDate)}.',
                      ),
                      const SizedBox(height: 6),
                      Text(
                        shortDateTime(reminder.sentAt),
                        style: const TextStyle(color: AppTheme.muted, fontSize: 12.5),
                      ),
                    ],
                  ),
                ),
              ),
            if (reminders.isNotEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 4),
                child: Text(
                  'Tap a reminder to open My Balance.',
                  style: TextStyle(color: AppTheme.muted, fontSize: 12.5),
                ),
              ),
          ],
        ),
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
