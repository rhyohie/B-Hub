import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/app_navigation.dart';
import '../../controllers/rooms_controller.dart';
import '../../models/app_user.dart';
import '../../models/room.dart';
import '../../services/room_repository.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import 'payment_flow.dart';
import 'room_form_screen.dart';

/// Wireframe 2: Landlord Dashboard.
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key, required this.user, required this.repo});

  final AppUser user;
  final RoomRepository repo;

  void _openRoomForm(BuildContext context) {
    final controller = context.read<RoomsController>();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RoomFormScreen(user: user, repo: repo, controller: controller),
      ),
    );
  }

  String _dueLabel(Room room, DateTime now) {
    if (room.statusAt(now) == RoomStatus.overdue) return 'Overdue';
    final days = dateOnly(room.dueDate).difference(dateOnly(now)).inDays;
    if (days == 0) return 'Due today';
    return days == 1 ? 'Due in 1 day' : 'Due in $days days';
  }

  Widget _stat(String title, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        const SizedBox(height: 6),
        Text(value, style: const TextStyle(color: AppTheme.muted)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<RoomsController>();
    final nav = context.read<AppNavigation>();
    final now = DateTime.now();
    final attention = c.needingAttention(now);

    Widget body;
    if (c.loading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (c.error != null) {
      body = MessageView(c.error!, icon: Icons.error_outline);
    } else {
      body = ContentWidth(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // IntrinsicHeight gives both cards the same height. A stretched Row
            // inside a ListView needs it because the list has unbounded height.
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: InfoCard(
                      onTap: () => nav.setLandlordTab(1),
                      child: _stat('Rooms', '${c.occupiedCount} occupied rooms'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: InfoCard(
                      child: _stat(
                        'Balances',
                        '${c.paidCount(now)} paid | ${c.unpaidCount(now)} unpaid',
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            InfoCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Due soon / overdue',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  const SizedBox(height: 10),
                  if (attention.isEmpty)
                    const Text(
                      'No rooms are due soon or overdue.',
                      style: TextStyle(color: AppTheme.muted),
                    ),
                  for (final room in attention)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Expanded(child: Text('${room.name} - ${room.tenantName}')),
                          StatusChip(
                            room.statusAt(now) == RoomStatus.overdue
                                ? RoomStatus.overdue
                                : RoomStatus.unpaid,
                            label: _dueLabel(room, now),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const Text('Quick actions', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: AppTheme.blue),
                    onPressed: () => _openRoomForm(context),
                    child: const Text('Add Room'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: AppTheme.blue),
                    onPressed: () => startRecordPayment(context),
                    child: const Text('Record Payment'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () => nav.setLandlordTab(2),
              child: const Text('Log Meter Readings'),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: bhAppBar(
        context,
        'Landlord Dashboard',
        subtitle: 'Overview of rooms, balances, and actions',
        showSignOut: true,
      ),
      body: body,
    );
  }
}
