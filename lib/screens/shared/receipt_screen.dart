import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/app_navigation.dart';
import '../../models/receipt.dart';
import '../../models/room.dart';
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
          padding: const EdgeInsets.all(16),
          children: [
            if (afterPayment) ...[
              const InfoCard(
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Payment saved',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                    StatusChip(RoomStatus.paid, label: 'Receipt created'),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
            InfoCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Receipt No. ${receipt.number}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 8),
                  KeyValueRow('Tenant', receipt.tenantName),
                  const Divider(height: 1),
                  KeyValueRow('Room', receipt.roomName),
                  const Divider(height: 1),
                  KeyValueRow('Payment date', shortDate(receipt.paymentDate)),
                  const Divider(height: 1),
                  KeyValueRow('Amount paid', peso(receipt.amountPaid)),
                  const Divider(height: 1),
                  KeyValueRow('Payment for', receipt.paymentFor),
                  if (receipt.rentAmount > 0) ...[
                    const Divider(height: 1),
                    KeyValueRow('Rent', peso(receipt.rentAmount)),
                  ],
                  if (receipt.utilityAmount > 0) ...[
                    const Divider(height: 1),
                    KeyValueRow('Utilities', peso(receipt.utilityAmount)),
                  ],
                  if (receipt.unallocatedAmount > 0) ...[
                    const Divider(height: 1),
                    KeyValueRow(
                      'Previous balance',
                      peso(receipt.unallocatedAmount),
                    ),
                  ],
                  const Divider(height: 1),
                  KeyValueRow(
                    'Remaining balance',
                    peso(receipt.remainingBalance),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            OutlinedButton(
              onPressed: () {
                if (afterPayment) {
                  context.read<AppNavigation>().setLandlordTab(1);
                  Navigator.of(context).popUntil((route) => route.isFirst);
                } else {
                  Navigator.of(context).pop();
                }
              },
              child: Text(afterPayment ? 'Back to Rooms' : 'Close'),
            ),
          ],
        ),
      ),
    );
  }
}
