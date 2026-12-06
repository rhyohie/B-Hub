import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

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

enum _RoomFilter { all, unpaid, overdue, paid }

/// Wireframe 3: Rooms Screen, with a search box and status filters.
class RoomsScreen extends StatefulWidget {
  const RoomsScreen({super.key, required this.user, required this.repo});

  final AppUser user;
  final RoomRepository repo;

  @override
  State<RoomsScreen> createState() => _RoomsScreenState();
}

class _RoomsScreenState extends State<RoomsScreen> {
  _RoomFilter _filter = _RoomFilter.all;
  String _query = '';

  static const Map<_RoomFilter, String> _filterLabels = {
    _RoomFilter.all: 'All',
    _RoomFilter.unpaid: 'Unpaid',
    _RoomFilter.overdue: 'Overdue',
    _RoomFilter.paid: 'Paid',
  };

  bool _matches(Room room, DateTime now) {
    final status = room.statusAt(now);
    final statusOk =
        _filter == _RoomFilter.all ||
        (_filter == _RoomFilter.paid && status == RoomStatus.paid) ||
        (_filter == _RoomFilter.unpaid && status == RoomStatus.unpaid) ||
        (_filter == _RoomFilter.overdue && status == RoomStatus.overdue);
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
      accentColor: statusColor(status),
      onTap: () => _openDetail(context, room),
      padding: const EdgeInsets.fromLTRB(14, 14, 6, 14),
      child: Row(
        children: [
          AvatarBadge(room.tenantName, size: 48),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  room.name,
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
                const SizedBox(height: 8),
                Text(
                  peso(room.balance),
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
                Text(
                  'Due ${shortDate(room.dueDate)}',
                  style: const TextStyle(color: AppTheme.muted, fontSize: 12.5),
                ),
              ],
            ),
          ),
          Column(
            children: [
              StatusChip(status),
              const SizedBox(height: 6),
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
      final visible = c.rooms.where((r) => _matches(r, now)).toList();
      body = ContentWidth(
        child: Column(
          children: [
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
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  for (final entry in _filterLabels.entries)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(entry.value),
                        selected: _filter == entry.key,
                        showCheckmark: false,
                        selectedColor: AppTheme.blueLight,
                        backgroundColor: Colors.white,
                        side: BorderSide(
                          color: _filter == entry.key
                              ? AppTheme.blue
                              : AppTheme.border,
                        ),
                        labelStyle: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: _filter == entry.key
                              ? AppTheme.blue
                              : AppTheme.muted,
                        ),
                        onSelected: (_) => setState(() => _filter = entry.key),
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
