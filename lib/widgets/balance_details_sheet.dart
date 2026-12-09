import 'package:flutter/material.dart';

import '../models/room.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import 'ui_kit.dart';

/// Bottom sheet with the full balance breakdown: what is still unpaid, what it
/// is for, and when each part is due. Opened from the balance card.
Future<void> showBalanceDetails(BuildContext context, Room room) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: Colors.white,
    constraints: const BoxConstraints(maxWidth: 640),
    builder: (_) => _BalanceDetails(room: room),
  );
}

class _BalanceDetails extends StatelessWidget {
  const _BalanceDetails({required this.room});

  final Room room;

  /// A due line that does not rely on color alone: it has an icon and words.
  Widget _dueLine(DateTime due, DateTime now) {
    final isLate = dateOnly(due).isBefore(dateOnly(now));
    final color = isLate ? AppTheme.overdue : AppTheme.muted;
    return Row(
      children: [
        Icon(
          isLate ? Icons.error_outline : Icons.event_outlined,
          size: 15,
          color: color,
        ),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            isLate
                ? 'Overdue since ${shortDate(due)}'
                : 'Due ${shortDate(due)}',
            style: TextStyle(
              color: color,
              fontSize: 12.5,
              fontWeight: isLate ? FontWeight.w700 : FontWeight.w400,
            ),
          ),
        ),
      ],
    );
  }

  Widget _paidLine(String text) {
    return Row(
      children: [
        const Icon(Icons.check_circle_outline, size: 15, color: AppTheme.paid),
        const SizedBox(width: 5),
        Text(
          text,
          style: const TextStyle(color: AppTheme.paid, fontSize: 12.5),
        ),
      ],
    );
  }

  Widget _item({
    required IconData icon,
    required String title,
    required double amount,
    required Widget status,
    String? note,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconCircle(icon, size: 38),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 3),
                status,
                if (note != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    note,
                    style: const TextStyle(
                      color: AppTheme.muted,
                      fontSize: 12.5,
                      height: 1.35,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            peso(amount),
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final rentUnpaid = room.rentBalance > 0;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Balance details',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 2),
            Text(
              'What you still need to pay, and when each part is due.',
              style: const TextStyle(color: AppTheme.muted),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.blueLight,
                borderRadius: BorderRadius.circular(AppTheme.radius),
              ),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Total to pay',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  Text(
                    peso(room.balance),
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.blue,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            _item(
              icon: Icons.home_outlined,
              title: 'Monthly rent',
              amount: room.rentBalance,
              status: rentUnpaid
                  ? _dueLine(room.dueDate, now)
                  : _paidLine('Paid'),
            ),
            const Divider(),
            _item(
              icon: Icons.bolt_outlined,
              title: 'Electricity',
              amount: room.electricBalance,
              status: room.electricBalance > 0
                  ? _dueLine(room.utilityDue, now)
                  : _paidLine(
                      room.electricCharges > 0
                          ? 'Paid'
                          : 'No electricity charges yet',
                    ),
              note: room.electricBalance > 0
                  ? 'Your share of the electricity bill, based on your own '
                        'meter usage.'
                  : null,
            ),
            const Divider(),
            _item(
              icon: Icons.water_drop_outlined,
              title: 'Water',
              amount: room.waterBalance,
              status: room.waterBalance > 0
                  ? _dueLine(room.utilityDue, now)
                  : _paidLine(
                      room.waterCharges > 0 ? 'Paid' : 'No water charges yet',
                    ),
              note: room.waterBalance > 0
                  ? 'Your share of the water bill, based on your own meter '
                        'usage.'
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}
