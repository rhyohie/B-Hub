import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/app_navigation.dart';
import '../../models/receipt.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/common.dart';

/// Wireframe 6: Receipt Detail. Read-only. Used by the landlord right after a
/// payment is saved and by the tenant from the receipt list in My Balance.
class ReceiptScreen extends StatelessWidget {
  const ReceiptScreen({
    super.key,
    required this.receipt,
    this.afterPayment = false,
  });

  final Receipt receipt;

  /// True when opened right after the landlord saved the payment.
  final bool afterPayment;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: bhAppBar(context, 'Receipt', subtitle: 'Payment receipt details'),
      body: ContentWidth(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 28),
          children: [
            // Receipt "ticket": a green header with the amount, then the details.
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppTheme.border),
                boxShadow: AppTheme.softShadow,
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      vertical: 24,
                      horizontal: 20,
                    ),
                    color: AppTheme.paid,
                    child: Column(
                      children: [
                        const CircleAvatar(
                          radius: 26,
                          backgroundColor: Colors.white,
                          child: Icon(
                            Icons.check_rounded,
                            color: AppTheme.paid,
                            size: 32,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          afterPayment ? 'Payment saved' : 'Payment received',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          peso(receipt.amountPaid),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 32,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                    child: Column(
                      children: [
                        KeyValueRow('Receipt No.', receipt.number),
                        const Divider(),
                        KeyValueRow('Tenant', receipt.tenantName),
                        const Divider(),
                        KeyValueRow('Room', receipt.roomName),
                        const Divider(),
                        KeyValueRow(
                          'Payment date',
                          shortDate(receipt.paymentDate),
                        ),
                        const Divider(),
                        KeyValueRow('Amount paid', peso(receipt.amountPaid)),
                        if (receipt.paymentFor.isNotEmpty) ...[
                          const Divider(),
                          KeyValueRow('Payment for', receipt.paymentFor),
                        ],
                        if (receipt.rentAmount > 0) ...[
                          const Divider(),
                          KeyValueRow('Rent', peso(receipt.rentAmount)),
                        ],
                        if (receipt.utilityAmount > 0) ...[
                          const Divider(),
                          KeyValueRow('Utilities', peso(receipt.utilityAmount)),
                        ],
                        if (receipt.unallocatedAmount > 0) ...[
                          const Divider(),
                          KeyValueRow(
                            'Previous balance',
                            peso(receipt.unallocatedAmount),
                          ),
                        ],
                        const Divider(),
                        KeyValueRow(
                          'Remaining balance',
                          peso(receipt.remainingBalance),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            OutlinedButton.icon(
              onPressed: () {
                if (afterPayment) {
                  context.read<AppNavigation>().setLandlordTab(1);
                  Navigator.of(context).popUntil((route) => route.isFirst);
                } else {
                  Navigator.of(context).pop();
                }
              },
              icon: Icon(
                afterPayment ? Icons.meeting_room_outlined : Icons.close,
              ),
              label: Text(afterPayment ? 'Back to Rooms' : 'Close'),
            ),
          ],
        ),
      ),
    );
  }
}
