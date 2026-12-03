import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/rooms_controller.dart';
import '../../mock/mock_store.dart';
import '../../models/app_user.dart';
import '../../services/room_repository.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/common.dart';
import '../shared/receipt_screen.dart';
import 'payment_flow.dart';
import 'room_form_screen.dart';

/// Room details opened from the Rooms screen. Shows the stored room (real
/// Firestore data) and gives access to Record Payment, Send Reminder, and Edit.
class RoomDetailScreen extends StatelessWidget {
  const RoomDetailScreen({
    super.key,
    required this.roomId,
    required this.user,
    required this.repo,
    required this.controller,
  });

  final String roomId;
  final AppUser user;
  final RoomRepository repo;
  final RoomsController controller;

  @override
  Widget build(BuildContext context) {
    // Rebuilds when the room changes (edited, paid, or charged).
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final matches = controller.rooms.where((r) => r.id == roomId);
        final room = matches.isEmpty ? null : matches.first;
        final store = context.watch<MockStore>();
        final now = DateTime.now();

        return Scaffold(
          appBar: bhAppBar(context, room?.name ?? 'Room', subtitle: 'Room details'),
          body: room == null
              ? const MessageView('This room could not be found.', icon: Icons.search_off)
              : ContentWidth(
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      InfoCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    room.name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 18,
                                    ),
                                  ),
                                ),
                                StatusChip(room.statusAt(now)),
                              ],
                            ),
                            const SizedBox(height: 6),
                            KeyValueRow('Tenant', room.tenantName),
                            KeyValueRow('Tenant email', room.tenantEmail ?? 'Not linked'),
                            KeyValueRow('Monthly rent', peso(room.monthlyRent)),
                            KeyValueRow('Balance', peso(room.balance)),
                            KeyValueRow('Due date', shortDate(room.dueDate)),
                            KeyValueRow('Move-in date', shortDate(room.moveInDate)),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: room.balance > 0
                            ? () => startRecordPayment(context, room: room)
                            : null,
                        style: FilledButton.styleFrom(
                          backgroundColor: AppTheme.blue,
                          minimumSize: const Size.fromHeight(48),
                        ),
                        child: const Text('Record Payment'),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton(
                        onPressed: () {
                          final messenger = ScaffoldMessenger.of(context);
                          if (room.balance <= 0) {
                            messenger.showSnackBar(const SnackBar(
                              content: Text(
                                'The balance is already paid, so no reminder was sent.',
                              ),
                            ));
                            return;
                          }
                          store.sendReminder(room);
                          messenger.showSnackBar(
                            SnackBar(content: Text('Reminder sent to ${room.tenantName}.')),
                          );
                        },
                        style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                        child: const Text('Send Reminder'),
                      ),
                      const SizedBox(height: 10),
                      TextButton(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => RoomFormScreen(
                              user: user,
                              repo: repo,
                              controller: controller,
                              room: room,
                            ),
                          ),
                        ),
                        child: const Text('Edit Room'),
                      ),
                      const SectionTitle('Receipts for this room'),
                      const MockNotice(
                        'Receipts and reminders are kept on this device only until Milestone 4.',
                      ),
                      const SizedBox(height: 10),
                      if (store.receiptsForRoom(room.id).isEmpty)
                        const InfoCard(
                          child: Text(
                            'No receipts yet.',
                            style: TextStyle(color: AppTheme.muted),
                          ),
                        ),
                      for (final receipt in store.receiptsForRoom(room.id))
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: InfoCard(
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => ReceiptScreen(receipt: receipt),
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${receipt.number}  |  ${shortDate(receipt.paymentDate)}',
                                  ),
                                ),
                                Text(
                                  peso(receipt.amountPaid),
                                  style: const TextStyle(fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
        );
      },
    );
  }
}
