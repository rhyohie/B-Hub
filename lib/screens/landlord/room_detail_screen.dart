import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/rooms_controller.dart';
import '../../models/app_user.dart';
import '../../models/receipt.dart';
import '../../services/room_repository.dart';
import '../../services/backend_repository.dart';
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
        final backend = context.read<BackendRepository>();
        final now = DateTime.now();

        return Scaffold(
          appBar: bhAppBar(
            context,
            room?.name ?? 'Room',
            subtitle: 'Room details',
          ),
          body: room == null
              ? const MessageView(
                  'This room could not be found.',
                  icon: Icons.search_off,
                )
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
                            KeyValueRow(
                              'Tenant email',
                              room.tenantEmail ?? 'Not linked',
                            ),
                            KeyValueRow('Monthly rent', peso(room.monthlyRent)),
                            KeyValueRow(
                              'Rent outstanding',
                              peso(room.rentBalance),
                            ),
                            KeyValueRow(
                              'Utilities outstanding',
                              peso(room.utilityBalance),
                            ),
                            if (room.unallocatedBalance > 0)
                              KeyValueRow(
                                'Previous unallocated balance',
                                peso(room.unallocatedBalance),
                              ),
                            KeyValueRow(
                              'Utilities charged (to date)',
                              peso(room.utilityCharges),
                            ),
                            KeyValueRow(
                              'Total balance due',
                              peso(room.balance),
                            ),
                            const Padding(
                              padding: EdgeInsets.only(top: 4),
                              child: Text(
                                'Total due is the sum of remaining balances. Payments reduce the categories selected on each payment.',
                                style: TextStyle(
                                  color: AppTheme.muted,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            KeyValueRow('Due date', shortDate(room.dueDate)),
                            KeyValueRow(
                              'Move-in date',
                              shortDate(room.moveInDate),
                            ),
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
                        onPressed: room.balance > 0 && room.tenantEmail != null
                            ? () async {
                                final messenger = ScaffoldMessenger.of(context);
                                try {
                                  await backend.sendReminder(room);
                                  if (context.mounted) {
                                    messenger.showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'Reminder sent to ${room.tenantName}.',
                                        ),
                                      ),
                                    );
                                  }
                                } catch (error) {
                                  if (context.mounted) {
                                    messenger.showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          backendErrorMessage(
                                            error,
                                            fallback: 'Could not save the reminder. Check the tenant email and try again.',
                                          ),
                                        ),
                                      ),
                                    );
                                  }
                                }
                              }
                            : null,
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                        ),
                        child: Text(
                          room.tenantEmail == null
                              ? 'Tenant email required'
                              : 'Send Reminder',
                        ),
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
                      StreamBuilder<List<Receipt>>(
                        stream: backend.watchReceiptsForRoom(
                          room.id,
                          ownerId: user.uid,
                        ),
                        builder: (context, snapshot) {
                          if (snapshot.hasError) {
                            return MessageView(
                              backendErrorMessage(
                                snapshot.error!,
                                fallback: 'Could not load receipts. Check your connection and permissions.',
                              ),
                              icon: Icons.error_outline,
                            );
                          }
                          if (snapshot.connectionState ==
                                  ConnectionState.waiting &&
                              !snapshot.hasData) {
                            return const Center(
                              child: CircularProgressIndicator(),
                            );
                          }
                          final receipts = snapshot.data ?? const <Receipt>[];
                          if (receipts.isEmpty) {
                            return const InfoCard(
                              child: Text(
                                'No receipts yet.',
                                style: TextStyle(color: AppTheme.muted),
                              ),
                            );
                          }
                          return Column(
                            children: [
                              for (final receipt in receipts)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: InfoCard(
                                    onTap: () => Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) =>
                                            ReceiptScreen(receipt: receipt),
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                '${receipt.number}  |  ${shortDate(receipt.paymentDate)}',
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                'For ${receipt.paymentFor} · Balance after: ${peso(receipt.remainingBalance)}',
                                                style: const TextStyle(
                                                  color: AppTheme.muted,
                                                  fontSize: 12,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        Text(
                                          peso(receipt.amountPaid),
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
        );
      },
    );
  }
}
