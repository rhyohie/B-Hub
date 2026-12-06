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

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key, required this.user, required this.repo});

  final AppUser user;
  final RoomRepository repo;

  void _openRoomForm(BuildContext context) {
    final controller = context.read<RoomsController>();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            RoomFormScreen(user: user, repo: repo, controller: controller),
      ),
    );
  }

  String _dueLabel(Room room, DateTime now) {
    if (room.statusAt(now) == RoomStatus.overdue) return 'Overdue';
    final days = dateOnly(room.dueDate).difference(dateOnly(now)).inDays;
    if (days == 0) return 'Due today';
    return days == 1 ? 'Due in 1 day' : 'Due in $days days';
  }

  Widget _stat(String title, String value, IconData icon) {
    return Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: AppTheme.softBlue,
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(icon, color: AppTheme.blue, size: 21),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: AppTheme.muted,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: const TextStyle(
                  color: AppTheme.ink,
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                ),
              ),
            ],
          ),
        ),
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
                      child: _stat(
                        'Rooms',
                        '${c.occupiedCount} occupied',
                        Icons.meeting_room_outlined,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: InfoCard(
                      child: _stat(
                        'Balances',
                        '${c.paidCount(now)} paid · ${c.unpaidCount(now)} due',
                        Icons.account_balance_wallet_outlined,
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
                    'Needs attention',
                    style: TextStyle(
                      color: AppTheme.ink,
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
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
                          Expanded(
                            child: Text('${room.name} - ${room.tenantName}'),
                          ),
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
            const SectionTitle('Quick actions'),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => _openRoomForm(context),
                    icon: const Icon(Icons.add_home_outlined),
                    label: const Text('Add room'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => startRecordPayment(context),
                    icon: const Icon(Icons.payments_outlined),
                    label: const Text('Payment'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => nav.setLandlordTab(2),
              icon: const Icon(Icons.speed_outlined),
              label: const Text('Log meter readings'),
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
