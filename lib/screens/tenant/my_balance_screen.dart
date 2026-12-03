import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/rooms_controller.dart';
import '../../mock/mock_store.dart';
import '../../models/app_user.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/common.dart';
import '../shared/receipt_screen.dart';

/// Wireframe 10: My Balance (tenant). Read-only.
///
/// The room, balance, and due date are real Firestore data. The breakdown
/// extras and the receipt list come from MockStore until Milestone 4.
class MyBalanceScreen extends StatelessWidget {
  const MyBalanceScreen({super.key, required this.user});

  final AppUser user;

  Widget _summary(String title, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 6),
        Text(value, style: const TextStyle(color: AppTheme.muted)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<RoomsController>();
    final store = context.watch<MockStore>();
    final room = c.rooms.isEmpty ? null : c.rooms.first;
    final now = DateTime.now();

    Widget body;
    if (c.loading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (c.error != null) {
      body = MessageView(c.error!, icon: Icons.error_outline);
    } else if (room == null) {
      body = const MessageView(
        'No room is linked to this account. Please contact your landlord.',
        icon: Icons.link_off,
      );
    } else {
      final receipts = store.receiptsForRoom(room.id);
      body = ContentWidth(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // IntrinsicHeight is needed for a stretched Row inside a ListView.
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: InfoCard(child: _summary('Current balance', peso(room.balance))),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: InfoCard(child: _summary('Due date', shortDate(room.dueDate))),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            InfoCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Balance breakdown',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      StatusChip(room.statusAt(now)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  KeyValueRow('Monthly rent', peso(room.monthlyRent), bold: false),
                  KeyValueRow(
                    'Utility charges',
                    peso(store.utilityCharged(room.id)),
                    bold: false,
                  ),
                  KeyValueRow(
                    'Payments made',
                    peso(store.paymentsMade(room.id)),
                    bold: false,
                  ),
                ],
              ),
            ),
            const SectionTitle('Receipts'),
            const MockNotice(
              'Utility charges, payments, and receipts are kept on this device only until Milestone 4.',
            ),
            const SizedBox(height: 10),
            if (receipts.isEmpty)
              const InfoCard(
                child: Text('No receipts yet.', style: TextStyle(color: AppTheme.muted)),
              ),
            for (final receipt in receipts)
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
      );
    }

    return Scaffold(
      appBar: bhAppBar(
        context,
        'My Balance',
        subtitle: room == null ? 'Your room' : '${room.name} - ${user.name}',
        showSignOut: true,
      ),
      body: body,
    );
  }
}
