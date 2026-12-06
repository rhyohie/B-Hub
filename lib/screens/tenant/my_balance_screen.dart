import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/rooms_controller.dart';
import '../../models/app_user.dart';
import '../../models/receipt.dart';
import '../../services/backend_repository.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/common.dart';
import '../shared/receipt_screen.dart';

/// Wireframe 10: My Balance (tenant). Read-only.
///
/// The room, balance, due date, utility charges, and receipts use Firestore.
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
    final backend = context.read<BackendRepository>();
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
      final receiptStream = backend.watchReceiptsForRoom(
        room.id,
        tenantEmail: user.email,
      );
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
                    child: InfoCard(
                      child: _summary('Current balance', peso(room.balance)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: InfoCard(
                      child: _summary('Due date', shortDate(room.dueDate)),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            StreamBuilder<List<Receipt>>(
              stream: receiptStream,
              builder: (context, receiptSnapshot) {
                final receipts = receiptSnapshot.data ?? const <Receipt>[];
                final paymentsMade = receipts.fold<double>(
                  0,
                  (total, receipt) => total + receipt.amountPaid,
                );
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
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
                          KeyValueRow(
                            'Monthly rent',
                            peso(room.monthlyRent),
                            bold: false,
                          ),
                          KeyValueRow(
                            'Rent outstanding',
                            peso(room.rentBalance),
                            bold: false,
                          ),
                          KeyValueRow(
                            'Utilities outstanding',
                            peso(room.utilityBalance),
                            bold: false,
                          ),
                          if (room.unallocatedBalance > 0)
                            KeyValueRow(
                              'Previous unallocated balance',
                              peso(room.unallocatedBalance),
                              bold: false,
                            ),
                          KeyValueRow(
                            'Utilities charged (to date)',
                            peso(room.utilityCharges),
                            bold: false,
                          ),
                          KeyValueRow(
                            'Payments made',
                            receiptSnapshot.hasError
                                ? 'Unavailable'
                                : peso(paymentsMade),
                            bold: false,
                          ),
                        ],
                      ),
                    ),
                    const SectionTitle('Receipts'),
                    if (receiptSnapshot.hasError)
                      MessageView(
                        backendErrorMessage(
                          receiptSnapshot.error!,
                          fallback: 'Could not load receipts. Check your connection and permissions.',
                        ),
                        icon: Icons.error_outline,
                      )
                    else if (receiptSnapshot.connectionState ==
                            ConnectionState.waiting &&
                        !receiptSnapshot.hasData)
                      const Center(child: CircularProgressIndicator())
                    else if (receipts.isEmpty)
                      const InfoCard(
                        child: Text(
                          'No receipts yet.',
                          style: TextStyle(color: AppTheme.muted),
                        ),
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
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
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
