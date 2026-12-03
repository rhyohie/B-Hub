import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../mock/mock_store.dart';
import '../../models/utility.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/common.dart';

/// Wireframe 8: Utility Charge Summary.
///
/// Shows the result of splitUtilityBill. Pops with true when the landlord
/// applies the charges and with false when the landlord chooses Edit Readings.
class UtilitySummaryScreen extends StatelessWidget {
  const UtilitySummaryScreen({super.key, required this.result});

  final UtilityResult result;

  Future<void> _apply(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Apply charges?'),
        content: Text(
          'Each room share will be added to its balance. Total bill: ${peso(result.totalBill)}.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Apply'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    context.read<MockStore>().applyUtilityCharges(result);
    Navigator.of(context).pop(true);
  }

  Widget _cell(String text, {bool header = false, TextAlign align = TextAlign.left}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      child: Text(
        text,
        textAlign: align,
        style: TextStyle(
          fontSize: 12.5,
          fontWeight: header ? FontWeight.bold : FontWeight.normal,
          color: header ? AppTheme.blue : null,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: bhAppBar(
        context,
        'Utility Charge Summary',
        subtitle: 'Review before charges are applied',
      ),
      body: ContentWidth(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            InfoCard(
              child: Text(
                'Rate per unit: ${peso(result.ratePerUnit)}',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ),
            const SizedBox(height: 12),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: AppTheme.border),
                borderRadius: BorderRadius.circular(10),
              ),
              clipBehavior: Clip.antiAlias,
              child: Table(
                columnWidths: const {
                  0: FlexColumnWidth(1.4),
                  1: FlexColumnWidth(1),
                  2: FlexColumnWidth(1),
                  3: FlexColumnWidth(0.9),
                  4: FlexColumnWidth(1.2),
                },
                border: const TableBorder(
                  horizontalInside: BorderSide(color: Color(0xFFE4EAF0)),
                ),
                children: [
                  TableRow(
                    decoration: const BoxDecoration(color: Color(0xFFDCE8F3)),
                    children: [
                      _cell('Room', header: true),
                      _cell('Prev', header: true, align: TextAlign.right),
                      _cell('New', header: true, align: TextAlign.right),
                      _cell('Usage', header: true, align: TextAlign.right),
                      _cell('Share', header: true, align: TextAlign.right),
                    ],
                  ),
                  for (final s in result.shares)
                    TableRow(
                      children: [
                        _cell(s.room.name),
                        _cell(reading(s.previous), align: TextAlign.right),
                        _cell(reading(s.current), align: TextAlign.right),
                        _cell(reading(s.usage), align: TextAlign.right),
                        _cell(money(s.share), align: TextAlign.right),
                      ],
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Total usage: ${reading(result.totalUsage)} units   |   Total bill: ${peso(result.totalBill)}',
              style: const TextStyle(color: AppTheme.muted),
            ),
            const SizedBox(height: 12),
            const MockNotice(
              'The computation is real. Applying the charges only changes balances on this device until Milestone 4.',
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () => _apply(context),
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.blue,
                minimumSize: const Size.fromHeight(48),
              ),
              child: const Text('Apply Charges'),
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: () => Navigator.of(context).pop(false),
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
              child: const Text('Edit Readings'),
            ),
          ],
        ),
      ),
    );
  }
}
