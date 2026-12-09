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
import 'room_detail_screen.dart';
import 'room_form_screen.dart';

/// Wireframe 3: Rooms Screen, with a search box and status filters.
class RoomsScreen extends StatefulWidget {
  const RoomsScreen({super.key, required this.user, required this.repo});

  final AppUser user;
  final RoomRepository repo;

  @override
  State<RoomsScreen> createState() => _RoomsScreenState();
}

class _RoomsScreenState extends State<RoomsScreen> {
  String _query = '';

  static const Map<RoomsFilter, String> _filterLabels = {
    RoomsFilter.all: 'All',
    RoomsFilter.unpaid: 'Unpaid',
    RoomsFilter.overdue: 'Overdue',
    RoomsFilter.paid: 'Paid',
  };

  /// "Unpaid" means every room that still has a balance (late rooms
  /// included), so it matches the Unpaid count on the dashboard.
  bool _statusMatches(Room room, DateTime now, RoomsFilter filter) {
    final status = room.statusAt(now);
    return filter == RoomsFilter.all ||
        (filter == RoomsFilter.paid && status == RoomStatus.paid) ||
        (filter == RoomsFilter.unpaid && status != RoomStatus.paid) ||
        (filter == RoomsFilter.overdue && status == RoomStatus.overdue);
  }

  bool _matches(Room room, DateTime now, RoomsFilter filter) {
    final statusOk = _statusMatches(room, now, filter);
    final q = _query.trim().toLowerCase();
    final queryOk =
        q.isEmpty ||
        room.name.toLowerCase().contains(q) ||
        room.tenantName.toLowerCase().contains(q);
    return statusOk && queryOk;
  }

  void _openForm(BuildContext context, Room? room) {
    final controller = context.read<RoomsController>();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RoomFormScreen(
          user: widget.user,
          repo: widget.repo,
          controller: controller,
          room: room,
        ),
      ),
    );
  }

  void _openDetail(BuildContext context, Room room) {
    final controller = context.read<RoomsController>();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RoomDetailScreen(
          roomId: room.id,
          user: widget.user,
          repo: widget.repo,
          controller: controller,
        ),
      ),
    );
  }

  Widget _roomCard(BuildContext context, Room room, DateTime now) {
    final status = room.statusAt(now);
    return InfoCard(
      onTap: () => _openDetail(context, room),
      padding: const EdgeInsets.fromLTRB(18, 18, 10, 12),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: Row(
              children: [
                AvatarBadge(room.tenantName, size: 44),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        roomLabel(room.name),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        room.tenantName,
                        style: const TextStyle(color: AppTheme.muted),
                      ),
                    ],
                  ),
                ),
                StatusChip(status),
              ],
            ),
          ),
          const Divider(height: 30),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Balance',
                      style: TextStyle(color: AppTheme.muted, fontSize: 12.5),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      peso(room.balance),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    room.balance > 0 ? 'Next due' : 'Paid up',
                    style: const TextStyle(
                      color: AppTheme.muted,
                      fontSize: 12.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    room.balance > 0
                        ? shortDate(room.nextDueDate)
                        : 'Nothing due',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
              IconButton(
                tooltip: 'Edit room',
                icon: const Icon(
                  Icons.edit_outlined,
                  size: 20,
                  color: AppTheme.muted,
                ),
                onPressed: () => _openForm(context, room),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<RoomsController>();
    final nav = context.watch<AppNavigation>();
    final filter = nav.roomsFilter;
    final now = DateTime.now();

    Widget body;
    if (c.loading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (c.error != null) {
      body = MessageView(c.error!, icon: Icons.error_outline);
    } else if (c.rooms.isEmpty) {
      body = const MessageView(
        'Tap the Add Room button to add your first room and tenant.',
        icon: Icons.meeting_room_outlined,
        title: 'No rooms yet',
      );
    } else {
      final visible = c.rooms.where((r) => _matches(r, now, filter)).toList();
      // Rooms per filter (ignoring the search box), shown on the chips.
      int countFor(RoomsFilter f) =>
          c.rooms.where((r) => _statusMatches(r, now, f)).length;
      body = ContentWidth(
        child: Column(
          children: [
            if (c.rentError != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: MessageView(c.rentError!, icon: Icons.error_outline),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: TextField(
                onChanged: (value) => setState(() => _query = value),
                decoration: fieldDecoration(
                  'Search room or tenant',
                  icon: Icons.search,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${c.rooms.length} room${c.rooms.length == 1 ? '' : 's'}  |  '
                      '${peso(c.totalOutstanding)} to collect',
                      style: const TextStyle(color: AppTheme.muted),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(
              // Scales with the user's text size so the chips are never clipped.
              height: MediaQuery.textScalerOf(context).scale(44),
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  for (final entry in _filterLabels.entries)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text('${entry.value}  ${countFor(entry.key)}'),
                        selected: filter == entry.key,
                        showCheckmark: false,
                        selectedColor: AppTheme.blueLight,
                        backgroundColor: Colors.white,
                        side: BorderSide(
                          color: filter == entry.key
                              ? AppTheme.blue
                              : AppTheme.border,
                        ),
                        labelStyle: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: filter == entry.key
                              ? AppTheme.blue
                              : AppTheme.muted,
                        ),
                        onSelected: (_) => nav.setRoomsFilter(entry.key),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: visible.isEmpty
                  ? const MessageView(
                      'Try a different search or filter.',
                      icon: Icons.search_off,
                      title: 'No rooms match',
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                      itemCount: visible.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(height: 12),
                      itemBuilder: (context, i) =>
                          _roomCard(context, visible[i], now),
                    ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: bhAppBar(
        context,
        'Rooms',
        subtitle: 'Manage rooms and assigned tenants',
        showSignOut: true,
      ),
      body: body,
      floatingActionButton: FloatingActionButton.extended(
        tooltip: 'Add Room',
        onPressed: () => _openForm(context, null),
        icon: const Icon(Icons.add),
        label: const Text('Add Room'),
      ),
    );
  }
}
