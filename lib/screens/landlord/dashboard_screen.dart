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
///
/// Reading order: how much is still to be collected, which rooms need
/// attention, then the actions the landlord takes most often.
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
    final days = dateOnly(room.nextDueDate).difference(dateOnly(now)).inDays;
    if (days == 0) return 'Due today';
    return days == 1 ? 'Due in 1 day' : 'Due in $days days';
  }

  Widget _collectCard(
    BuildContext context,
    RoomsController c,
    AppNavigation nav,
    DateTime now,
  ) {
    final total = c.rooms.length;
    final paid = c.paidCount(now);
    final overdue = c.overdueAmount(now);
    const soft = Color(0xFFD6E4F0);

    return HeroCard(
      onTap: () => nav.openRooms(RoomsFilter.unpaid),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Still to collect', style: TextStyle(color: soft)),
          const SizedBox(height: 2),
          Text(
            peso(c.totalOutstanding),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 32,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: total == 0 ? 0 : paid / total,
              minHeight: 8,
              backgroundColor: const Color(0x33FFFFFF),
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  total == 0
                      ? 'Add a room to start tracking payments.'
                      : '$paid of $total rooms fully paid',
                  style: const TextStyle(color: soft, fontSize: 12.5),
                ),
              ),
              if (overdue > 0)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      size: 16,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${peso(overdue)} overdue',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _roomRow(Room room, DateTime now) {
    final overdue = room.statusAt(now) == RoomStatus.overdue;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          AvatarBadge(room.tenantName, size: 40),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  room.tenantName,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Text(
                  '${roomLabel(room.name)}  |  ${peso(room.balance)}',
                  style: const TextStyle(color: AppTheme.muted, fontSize: 12.5),
                ),
              ],
            ),
          ),
          StatusChip(
            overdue ? RoomStatus.overdue : RoomStatus.unpaid,
            label: _dueLabel(room, now),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<RoomsController>();
    final nav = context.read<AppNavigation>();
    final now = DateTime.now();
    final attention = c.needingAttention(now);
    // When nothing is due soon, show what is coming next instead of an empty
    // message, so the landlord still sees the next rooms to collect from.
    final listed = attention.isNotEmpty ? attention : c.upcoming();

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
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
            ),
            if (c.rentError != null) ...[
              const SizedBox(height: 8),
              MessageView(c.rentError!, icon: Icons.error_outline),
            ],
            const SizedBox(height: 12),
            _collectCard(context, c, nav, now),
            const SizedBox(height: 12),
            // IntrinsicHeight gives the three tiles the same height. A stretched
            // Row inside a ListView needs it because the list has unbounded height.
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: StatTile(
                      icon: Icons.meeting_room_outlined,
                      value: '${c.occupiedCount}',
                      valueSuffix: 'Rooms',
                      label: 'Occupied',
                      onTap: nav.openRooms,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: StatTile(
                      icon: Icons.check_circle_outline,
                      value: '${c.paidCount(now)}',
                      valueSuffix: 'Rooms',
                      label: 'Paid',
                      color: AppTheme.paid,
                      background: AppTheme.paidLight,
                      onTap: () => nav.openRooms(RoomsFilter.paid),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: StatTile(
                      icon: Icons.hourglass_top_outlined,
                      value: '${c.unpaidCount(now)}',
                      valueSuffix: 'Rooms',
                      label: 'Unpaid',
                      color: AppTheme.unpaid,
                      background: AppTheme.unpaidLight,
                      onTap: () => nav.openRooms(RoomsFilter.unpaid),
                    ),
                  ),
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
                      icon: Icons.payments_outlined,
                      label: 'Record Payment',
                      primary: true,
                      onTap: () => startRecordPayment(context),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ActionTile(
                      icon: Icons.add_home_outlined,
                      label: 'Add Room',
                      onTap: () => _openRoomForm(context),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ActionTile(
                      icon: Icons.speed_outlined,
                      label: 'Meter Readings',
                      color: AppTheme.accent,
                      background: AppTheme.accentLight,
                      onTap: () => nav.setLandlordTab(2),
                    ),
                  ),
                ],
              ),
            ),
            SectionTitle(
              attention.isNotEmpty ? 'Due soon / overdue' : 'Coming up',
              trailing: listed.isNotEmpty
                  ? TextButton(
                      onPressed: () => nav.openRooms(RoomsFilter.unpaid),
                      child: const Text('View unpaid'),
                    )
                  : null,
            ),
            InfoCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: listed.isEmpty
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
                              'All caught up. Every room is fully paid.',
                              style: TextStyle(color: AppTheme.muted),
                            ),
                          ),
                        ],
                      ),
                    )
                  : Column(
                      children: [
                        for (var i = 0; i < listed.length; i++) ...[
                          if (i > 0) const Divider(),
                          _roomRow(listed[i], now),
                        ],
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
        'Dashboard',
        subtitle: shortDate(now),
        showSignOut: true,
      ),
      body: body,
    );
  }
}
