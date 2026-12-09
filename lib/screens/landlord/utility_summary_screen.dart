import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/backend_repository.dart';
import '../../models/utility.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/common.dart';
import '../../widgets/ui_kit.dart';

/// Wireframe 8: Utility Charge Summary.
///
/// Shows the result of splitUtilityBill. Pops with true when the landlord
/// applies the charges and with false when the landlord chooses Edit Readings.
class UtilitySummaryScreen extends StatefulWidget {
  const UtilitySummaryScreen({super.key, required this.result});

  final UtilityResult result;

  @override
  State<UtilitySummaryScreen> createState() => _UtilitySummaryScreenState();
}

class _UtilitySummaryScreenState extends State<UtilitySummaryScreen> {
  bool _saving = false;
  String? _saveError;

  Future<void> _apply() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Apply charges?'),
        content: Text(
          'Each room\'s ${widget.result.type.label.toLowerCase()} share will be added to its balance. Total bill: ${peso(widget.result.totalBill)}.',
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
    if (confirmed != true || !mounted) {
      return;
    }
    setState(() {
      _saving = true;
      _saveError = null;
    });
    try {
      await context.read<BackendRepository>().applyUtilityCharges(
        widget.result,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) {
        setState(() {
          _saving = false;
          _saveError = backendErrorMessage(
            error,
            fallback: 'Could not apply utility charges. Check your connection and try again.',
          );
        });
      }
    }
  }

  Widget _shareCard(UtilityShare s) {
    // The bar shows this room's part of the total usage.
    final total = widget.result.totalUsage;
    final fraction = total <= 0 ? 0.0 : s.usage / total;
    return InfoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AvatarBadge(s.room.tenantName, size: 40),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.room.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    Text(
                      '${reading(s.previous)} to ${reading(s.current)}  |  ${reading(s.usage)} ${widget.result.type.unit}',
                      style: const TextStyle(
                        color: AppTheme.muted,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                peso(s.share),
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: fraction.clamp(0.0, 1.0),
              minHeight: 8,
              backgroundColor: AppTheme.blueLight,
              color: AppTheme.blue,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final result = widget.result;
    return Scaffold(
      appBar: bhAppBar(
        context,
        '${result.type.label} Charge Summary',
        subtitle: 'Review before charges are applied',
      ),
      body: ContentWidth(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 28),
          children: [
            HeroCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Rate per ${result.type.unit}',
                    style: TextStyle(color: Color(0xFFD6E4F0)),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    peso(result.ratePerUnit),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 32,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    '${peso(result.totalBill)} total bill  |  ${reading(result.totalUsage)} total ${result.type.unit}',
                    style: const TextStyle(color: Color(0xFFD6E4F0)),
                  ),
                ],
              ),
            ),
            const SectionTitle('Share of each room'),
            for (final s in result.shares)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _shareCard(s),
              ),
            if (_saveError != null) ...[
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.overdueLight,
                  borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      size: 18,
                      color: AppTheme.overdue,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _saveError!,
                        style: const TextStyle(color: AppTheme.overdue),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 22),
            FilledButton.icon(
              onPressed: _saving ? null : _apply,
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.check_rounded),
              label: const Text('Apply Charges'),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _saving
                  ? null
                  : () => Navigator.of(context).pop(false),
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Edit Readings'),
            ),
          ],
        ),
      ),
    );
  }
}
