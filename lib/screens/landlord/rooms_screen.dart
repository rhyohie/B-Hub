import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/rooms_controller.dart';
import '../../models/app_user.dart';
import '../../models/room.dart';
import '../../services/room_repository.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/common.dart';
import 'room_detail_screen.dart';
import 'room_form_screen.dart';

/// Wireframe 3: Rooms Screen.
class RoomsScreen extends StatelessWidget {
  const RoomsScreen({super.key, required this.user, required this.repo});

  final AppUser user;
  final RoomRepository repo;

  void _openForm(BuildContext context, Room? room) {
    final controller = context.read<RoomsController>();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RoomFormScreen(
          user: user,
          repo: repo,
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
          user: user,
          repo: repo,
          controller: controller,
        ),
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
        'No rooms yet. Tap the + button to add your first room.',
        icon: Icons.meeting_room_outlined,
      );
    } else {
      body = ContentWidth(
        child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
        itemCount: c.rooms.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, i) {
          final room = c.rooms[i];
          return InfoCard(
            onTap: () => _openDetail(context, room),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        room.name,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                    ),
                    StatusChip(room.statusAt(now)),
                    IconButton(
                      tooltip: 'Edit room',
                      icon: const Icon(Icons.edit_outlined, size: 20),
                      onPressed: () => _openForm(context, room),
                    ),
                  ],
                ),
                Text(
                  'Tenant: ${room.tenantName}',
                  style: const TextStyle(color: AppTheme.muted),
                ),
                const SizedBox(height: 4),
                Text(
                  'Balance: ${peso(room.balance)}   Due: ${shortDate(room.dueDate)}',
                  style: const TextStyle(color: AppTheme.muted),
                ),
              ],
            ),
          );
        },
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
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppTheme.accent,
        foregroundColor: Colors.white,
        tooltip: 'Add Room',
        onPressed: () => _openForm(context, null),
        child: const Icon(Icons.add),
      ),
    );
  }
}
