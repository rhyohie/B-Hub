import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/rooms_controller.dart';
import '../../models/app_user.dart';
import '../../models/receipt.dart';
import '../../models/room.dart';
import '../../services/backend_repository.dart';
import '../../services/room_repository.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/common.dart';
import '../../widgets/ui_kit.dart';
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

  /// Deleting a room removes the tenant from it and stops the monthly rent.
  Future<void> _confirmDeleteRoom(BuildContext context, Room room) async {
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Delete ${room.name}?'),
        content: Text(
          room.balance > 0
              ? '${room.tenantName} still has an unpaid balance of '
                    '${peso(room.balance)}. Deleting the room removes the '
                    'tenant and stops monthly rent. This cannot be undone.'
              : 'Deleting the room removes the tenant and stops monthly rent. '
                    'This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.overdue),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await repo.deleteRoom(room.id);
      navigator.pop();
      messenger.showSnackBar(
        SnackBar(content: Text('${room.name} was deleted.')),
      );
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            backendErrorMessage(
              error,
              fallback: 'Could not delete the room. Check your connection and try again.',
            ),
          ),
        ),
      );
    }
  }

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
                    padding: const EdgeInsets.fromLTRB(16, 20, 16, 28),
                    children: [
                      if (controller.rentError != null) ...[
                        MessageView(
                          controller.rentError!,
                          icon: Icons.error_outline,
                        ),
                        const SizedBox(height: 12),
                      ],
                      HeroCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                AvatarBadge(room.tenantName, size: 48),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        room.tenantName,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 18,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      Text(
                                        room.tenantEmail ?? 'No email linked',
                                        style: const TextStyle(
                                          color: Color(0xFFD6E4F0),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                StatusChip(room.statusAt(now)),
                              ],
                            ),
                            const SizedBox(height: 20),
                            const Text(
                              'Current balance',
                              style: TextStyle(color: Color(0xFFD6E4F0)),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              peso(room.balance),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 32,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Due ${shortDate(room.nextDueDate)}',
                              style: const TextStyle(color: Color(0xFFD6E4F0)),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: room.balance > 0
                                  ? () =>
                                        startRecordPayment(context, room: room)
                                  : null,
                              icon: const Icon(Icons.payments_rounded),
                              label: const Text('Record Payment'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed:
                                  room.balance > 0 && room.tenantEmail != null
                                  ? () async {
                                      final messenger = ScaffoldMessenger.of(
                                        context,
                                      );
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
                              icon: const Icon(
                                Icons.notifications_active_outlined,
                              ),
                              label: Text(
                                room.tenantEmail == null
                                    ? 'Email needed'
                                    : 'Send Reminder',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SectionTitle('Room information'),
                      InfoCard(
                        child: Column(
                          children: [
                            KeyValueRow('Monthly rent', peso(room.monthlyRent)),
                            const Divider(),
                            KeyValueRow('Rent unpaid', peso(room.rentBalance)),
                            const Divider(),
                            KeyValueRow(
                              'Electricity unpaid',
                              peso(room.electricBalance),
                            ),
                            const Divider(),
                            KeyValueRow(
                              'Water unpaid',
                              peso(room.waterBalance),
                            ),
                            const Divider(),
                            KeyValueRow(
                              'Electricity charged so far',
                              peso(room.electricCharges),
                            ),
                            const Divider(),
                            KeyValueRow(
                              'Water charged so far',
                              peso(room.waterCharges),
                            ),
                            const Divider(),
                            KeyValueRow(
                              'Move-in date',
                              shortDate(room.moveInDate),
                            ),
                            const Divider(),
                            KeyValueRow(
                              'Rent due date',
                              shortDate(room.dueDate),
                            ),
                            if (room.utilityBalance > 0) ...[
                              const Divider(),
                              KeyValueRow(
                                'Electricity and water due date',
                                shortDate(room.utilityDue),
                              ),
                            ],
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                TextButton.icon(
                                  onPressed: () =>
                                      _confirmDeleteRoom(context, room),
                                  style: TextButton.styleFrom(
                                    foregroundColor: AppTheme.overdue,
                                  ),
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    size: 18,
                                  ),
                                  label: const Text('Delete room'),
                                ),
                                const Spacer(),
                                TextButton.icon(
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
                                  icon: const Icon(
                                    Icons.edit_outlined,
                                    size: 18,
                                  ),
                                  label: const Text('Edit Room'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      const BillingHelpCard(),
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
                              child: Row(
                                children: [
                                  IconCircle(
                                    Icons.receipt_long_outlined,
                                    size: 38,
                                  ),
                                  SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      'No receipts yet.',
                                      style: TextStyle(color: AppTheme.muted),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }
                          return Column(
                            children: [
                              for (final receipt in receipts)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: InfoCard(
                                    onTap: () => Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) =>
                                            ReceiptScreen(receipt: receipt),
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        const IconCircle(
                                          Icons.receipt_long_rounded,
                                          color: AppTheme.paid,
                                          background: AppTheme.paidLight,
                                          size: 40,
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                receipt.number,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                              Text(
                                                shortDate(receipt.paymentDate),
                                                style: const TextStyle(
                                                  color: AppTheme.muted,
                                                  fontSize: 12.5,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        Text(
                                          peso(receipt.amountPaid),
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        const Icon(
                                          Icons.chevron_right,
                                          color: AppTheme.muted,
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
