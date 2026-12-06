import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/rooms_controller.dart';
import '../../models/app_user.dart';
import '../../models/receipt.dart';
import '../../services/backend_repository.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/common.dart';
import '../../widgets/ui_kit.dart';
import '../shared/receipt_screen.dart';

/// Wireframe 10: My Balance (tenant). Read-only.
///
/// The room, balance, due date, utility charges, and receipts use Firestore.
class MyBalanceScreen extends StatelessWidget {
  const MyBalanceScreen({super.key, required this.user});

  final AppUser user;

  Widget _breakdownRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          IconCircle(icon, size: 36),
          const SizedBox(width: 12),
          Expanded(
            child: Text(label, style: const TextStyle(color: AppTheme.muted)),
          ),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w800)),
        ],
      ),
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
        title: 'No room linked',
      );
    } else {
      final receiptStream = backend.watchReceiptsForRoom(
        room.id,
        tenantEmail: user.email,
      );
      body = ContentWidth(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 28),
          children: [
            HeroCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${room.name}  |  ${user.name}',
                          style: const TextStyle(color: Color(0xFFD6E4F0)),
                        ),
                      ),
                      StatusChip(room.statusAt(now)),
                    ],
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Current balance',
                    style: TextStyle(color: Color(0xFFD6E4F0)),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    peso(room.balance),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 36,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0x26FFFFFF),
                      borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.event_outlined,
                          size: 18,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Due ${shortDate(room.dueDate)}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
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
                    const SectionTitle('Balance breakdown'),
                    InfoCard(
                      child: Column(
                        children: [
                          _breakdownRow(
                            Icons.home_outlined,
                            'Monthly rent',
                            peso(room.monthlyRent),
                          ),
                          const Divider(),
                          _breakdownRow(
                            Icons.home_work_outlined,
                            'Rent outstanding',
                            peso(room.rentBalance),
                          ),
                          const Divider(),
                          _breakdownRow(
                            Icons.bolt_outlined,
                            'Utilities outstanding',
                            peso(room.utilityBalance),
                          ),
                          if (room.unallocatedBalance > 0) ...[
                            const Divider(),
                            _breakdownRow(
                              Icons.account_balance_wallet_outlined,
                              'Previous unallocated balance',
                              peso(room.unallocatedBalance),
                            ),
                          ],
                          const Divider(),
                          _breakdownRow(
                            Icons.bolt_outlined,
                            'Utilities charged (to date)',
                            peso(room.utilityCharges),
                          ),
                          const Divider(),
                          _breakdownRow(
                            Icons.payments_outlined,
                            'Payments made',
                            receiptSnapshot.hasError
                                ? 'Unavailable'
                                : peso(paymentsMade),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    const BillingHelpCard(forTenant: true),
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
                        child: Row(
                          children: [
                            IconCircle(Icons.receipt_long_outlined, size: 38),
                            SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'No receipts yet.',
                                style: TextStyle(color: AppTheme.muted),
                              ),
                            ),
                          ],
                        ),
                      ),
                    for (final receipt in receipts)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: InfoCard(
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => ReceiptScreen(receipt: receipt),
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
                                  crossAxisAlignment: CrossAxisAlignment.start,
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
