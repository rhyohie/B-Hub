import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/app_navigation.dart';
import '../../controllers/rooms_controller.dart';
import '../../models/app_user.dart';
import '../../models/room.dart';
import '../../services/room_repository.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/common.dart';
import '../../widgets/ui_kit.dart';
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

  @override
  Widget build(BuildContext context) {
    final c = context.watch<RoomsController>();
    final nav = context.read<AppNavigation>();
    final now = DateTime.now();
    final attention = c.needingAttention(now);
    final total = c.rooms.length;
    final paid = c.paidCount(now);

    Widget body;
    if (c.loading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (c.error != null) {
      body = MessageView(c.error!, icon: Icons.error_outline);
    } else {
      body = ContentWidth(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 28),
          children: [
            Text(
              'Hello, ${firstName(user.name)}',
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 2),
            Text(
              '${shortDate(now)}  |  Here is your boarding house today.',
              style: const TextStyle(color: AppTheme.muted),
            ),
            const SizedBox(height: 18),
            // IntrinsicHeight gives the three tiles the same height. A stretched
            // Row inside a ListView needs it because the list has unbounded height.
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: StatTile(
                      icon: Icons.meeting_room_rounded,
                      value: '${c.occupiedCount}',
                      label: 'Occupied rooms',
                      onTap: () => nav.setLandlordTab(1),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: StatTile(
                      icon: Icons.check_circle_rounded,
                      value: '$paid',
                      label: 'Paid',
                      color: AppTheme.paid,
                      background: AppTheme.paidLight,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: StatTile(
                      icon: Icons.hourglass_top_rounded,
                      value: '${c.unpaidCount(now)}',
                      label: 'Unpaid',
                      color: AppTheme.unpaid,
                      background: AppTheme.unpaidLight,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            ProgressCard(
              title: 'Collection status',
              caption: total == 0
                  ? 'Add a room to start tracking payments.'
                  : '$paid of $total rooms are fully paid.',
              value: total == 0 ? 0 : paid / total,
            ),
            SectionTitle(
              'Due soon / overdue',
              trailing: attention.isEmpty
                  ? null
                  : Text(
                      '${attention.length} room${attention.length == 1 ? '' : 's'}',
                      style: const TextStyle(color: AppTheme.muted),
                    ),
            ),
            InfoCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: attention.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.symmetric(vertical: 10),
                      child: Row(
                        children: [
                          IconCircle(
                            Icons.celebration_outlined,
                            color: AppTheme.paid,
                            background: AppTheme.paidLight,
                            size: 38,
                          ),
                          SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'All caught up. No rooms are due soon or overdue.',
                              style: TextStyle(color: AppTheme.muted),
                            ),
                          ),
                        ],
                      ),
                    )
                  : Column(
                      children: [
                        for (var i = 0; i < attention.length; i++) ...[
                          if (i > 0) const Divider(),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            child: Row(
                              children: [
                                AvatarBadge(attention[i].tenantName, size: 40),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        attention[i].tenantName,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      Text(
                                        '${attention[i].name}  |  ${peso(attention[i].balance)}',
                                        style: const TextStyle(
                                          color: AppTheme.muted,
                                          fontSize: 12.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                StatusChip(
                                  attention[i].statusAt(now) ==
                                          RoomStatus.overdue
                                      ? RoomStatus.overdue
                                      : RoomStatus.unpaid,
                                  label: _dueLabel(attention[i], now),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
            ),
            const SectionTitle('Quick actions'),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: ActionTile(
                      icon: Icons.add_home_rounded,
                      label: 'Add Room',
                      onTap: () => _openRoomForm(context),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ActionTile(
                      icon: Icons.payments_rounded,
                      label: 'Record Payment',
                      color: AppTheme.paid,
                      background: AppTheme.paidLight,
                      onTap: () => startRecordPayment(context),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ActionTile(
                      icon: Icons.speed_rounded,
                      label: 'Meter Readings',
                      color: AppTheme.accent,
                      background: AppTheme.accentLight,
                      onTap: () => nav.setLandlordTab(2),
                    ),
                  ),
                ],
              ),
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
