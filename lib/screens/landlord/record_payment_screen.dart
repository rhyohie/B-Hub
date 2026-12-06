import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/room.dart';
import '../../models/room_balance.dart';
import '../../services/backend_repository.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/common.dart';
import '../../widgets/ui_kit.dart';
import '../shared/receipt_screen.dart';

enum _PaymentPurpose { rent, utilities, unallocated, split }

/// Wireframe 5: Record Payment (the main transaction).
///
/// Validation: the amount must be above zero and the date cannot be in the
/// future. Saving creates a payment, receipt, and balance update atomically.
class RecordPaymentScreen extends StatefulWidget {
  const RecordPaymentScreen({super.key, required this.room});

  final Room room;

  @override
  State<RecordPaymentScreen> createState() => _RecordPaymentScreenState();
}

class _RecordPaymentScreenState extends State<RecordPaymentScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amount;
  late final TextEditingController _rentAmount;
  late final TextEditingController _utilityAmount;
  late final TextEditingController _unallocatedAmount;
  late _PaymentPurpose _purpose;
  late DateTime _date;
  String? _dateError;
  String? _saveError;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final room = widget.room;
    _purpose = room.unallocatedBalance > 0
        ? _PaymentPurpose.unallocated
        : room.rentBalance > 0
        ? _PaymentPurpose.rent
        : _PaymentPurpose.utilities;
    _amount = TextEditingController(
      text: _availableFor(_purpose).toStringAsFixed(2),
    );
    _rentAmount = TextEditingController();
    _utilityAmount = TextEditingController();
    _unallocatedAmount = TextEditingController();
    _date = dateOnly(DateTime.now());
  }

  double _availableFor(_PaymentPurpose purpose) {
    final room = widget.room;
    switch (purpose) {
      case _PaymentPurpose.rent:
        return room.rentBalance;
      case _PaymentPurpose.utilities:
        return room.utilityBalance;
      case _PaymentPurpose.unallocated:
        return room.unallocatedBalance;
      case _PaymentPurpose.split:
        return room.balance;
    }
  }

  BalanceAllocation get _allocation {
    if (_purpose == _PaymentPurpose.split) {
      return BalanceAllocation(
        rent: parseAmount(_rentAmount.text) ?? 0,
        utilities: parseAmount(_utilityAmount.text) ?? 0,
        unallocated: parseAmount(_unallocatedAmount.text) ?? 0,
      );
    }
    final amount = parseAmount(_amount.text) ?? 0;
    return switch (_purpose) {
      _PaymentPurpose.rent => BalanceAllocation(rent: amount),
      _PaymentPurpose.utilities => BalanceAllocation(utilities: amount),
      _PaymentPurpose.unallocated => BalanceAllocation(unallocated: amount),
      _PaymentPurpose.split => const BalanceAllocation(),
    };
  }

  @override
  void dispose() {
    _amount.dispose();
    _rentAmount.dispose();
    _utilityAmount.dispose();
    _unallocatedAmount.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final today = dateOnly(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(today.year - 2),
      // Future dates can be picked so that the validation message is visible.
      lastDate: DateTime(today.year + 1),
    );
    if (picked != null) {
      setState(() {
        _date = dateOnly(picked);
        _dateError = null;
      });
    }
  }

  Future<void> _save() async {
    var ok = _formKey.currentState!.validate();
    if (_date.isAfter(dateOnly(DateTime.now()))) {
      setState(() => _dateError = 'Payment date cannot be in the future.');
      ok = false;
    }
    if (!ok) return;

    final allocation = _allocation;
    if (!allocation.isValid || allocation.total <= 0) {
      setState(() {
        _saveError = 'Enter a payment amount greater than zero.';
      });
      return;
    }

    setState(() {
      _saving = true;
      _saveError = null;
    });
    try {
      final receipt = await context.read<BackendRepository>().recordPayment(
        room: widget.room,
        allocation: allocation,
        date: _date,
      );
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => ReceiptScreen(receipt: receipt, afterPayment: true),
        ),
      );
    } catch (error) {
      if (mounted) {
        setState(() {
          _saving = false;
          _saveError = error is ArgumentError || error is StateError
              ? error.toString().replaceFirst('Invalid argument(s): ', '')
              : backendErrorMessage(
                  error,
                  fallback: 'Could not save the payment. Check your connection and try again.',
                );
        });
      }
    }
  }

  String? _validateAmount(String? value, double available) {
    final amount = parseAmount(value);
    if (amount == null || !amount.isFinite || amount <= 0) {
      return 'Enter an amount greater than zero.';
    }
    if (amount > available) {
      return 'Cannot exceed ${peso(available)} outstanding.';
    }
    return null;
  }

  String? _validateSplitAmount(String? value, double available) {
    if ((value ?? '').trim().isEmpty) return null;
    final amount = parseAmount(value);
    if (amount == null || !amount.isFinite || amount < 0) {
      return 'Enter a valid amount or leave blank.';
    }
    if (amount > available) {
      return 'Cannot exceed ${peso(available)} outstanding.';
    }
    return null;
  }

  Widget _splitAmountField({
    required TextEditingController controller,
    required String label,
    required double available,
  }) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: TextFormField(
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: fieldDecoration(
          label,
          hint: '0.00',
          icon: Icons.payments_outlined,
        ),
        onChanged: (_) => setState(() {}),
        validator: (value) => _validateSplitAmount(value, available),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final room = widget.room;
    final purposes = <_PaymentPurpose>[
      if (room.rentBalance > 0) _PaymentPurpose.rent,
      if (room.utilityBalance > 0) _PaymentPurpose.utilities,
      if (room.unallocatedBalance > 0) _PaymentPurpose.unallocated,
      _PaymentPurpose.split,
    ];

    String purposeLabel(_PaymentPurpose purpose) => switch (purpose) {
      _PaymentPurpose.rent => 'Rent',
      _PaymentPurpose.utilities => 'Utilities',
      _PaymentPurpose.unallocated => 'Previous unallocated balance',
      _PaymentPurpose.split => 'Split payment',
    };

    return Scaffold(
      appBar: bhAppBar(
        context,
        'Record Payment',
        subtitle: 'Main transaction for the selected room',
      ),
      body: ContentWidth(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                InfoCard(
                  child: Column(
                    children: [
                      Row(
                        children: [
                          AvatarBadge(room.tenantName, size: 46),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  room.tenantName,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 16,
                                  ),
                                ),
                                Text(
                                  room.name,
                                  style: const TextStyle(color: AppTheme.muted),
                                ),
                              ],
                            ),
                          ),
                          StatusChip(room.statusAt(DateTime.now())),
                        ],
                      ),
                      const Divider(height: 24),
                      KeyValueRow('Rent due', peso(room.rentBalance)),
                      KeyValueRow('Utilities due', peso(room.utilityBalance)),
                      if (room.unallocatedBalance > 0)
                        KeyValueRow(
                          'Previous unallocated balance',
                          peso(room.unallocatedBalance),
                        ),
                      KeyValueRow('Due date', shortDate(room.dueDate)),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                HeroCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Current balance',
                        style: TextStyle(color: Color(0xFFD6E4F0)),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        peso(room.balance),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 30,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                const SectionTitle('Payment details'),
                DropdownButtonFormField<_PaymentPurpose>(
                  initialValue: _purpose,
                  decoration: fieldDecoration(
                    'Payment for',
                    icon: Icons.category_outlined,
                  ),
                  items: [
                    for (final purpose in purposes)
                      DropdownMenuItem(
                        value: purpose,
                        child: Text(purposeLabel(purpose)),
                      ),
                  ],
                  onChanged: _saving
                      ? null
                      : (purpose) {
                          if (purpose == null) return;
                          setState(() {
                            _purpose = purpose;
                            if (purpose != _PaymentPurpose.split) {
                              _amount.text = _availableFor(purpose)
                                  .toStringAsFixed(2);
                            }
                          });
                        },
                ),
                if (_purpose == _PaymentPurpose.split) ...[
                  _splitAmountField(
                    controller: _rentAmount,
                    label: 'Rent payment (PHP)',
                    available: room.rentBalance,
                  ),
                  _splitAmountField(
                    controller: _utilityAmount,
                    label: 'Utility payment (PHP)',
                    available: room.utilityBalance,
                  ),
                  if (room.unallocatedBalance > 0)
                    _splitAmountField(
                      controller: _unallocatedAmount,
                      label: 'Previous balance payment (PHP)',
                      available: room.unallocatedBalance,
                    ),
                  const SizedBox(height: 12),
                  Text(
                    'Payment total: ${peso(_allocation.total)}',
                    style: const TextStyle(
                      color: AppTheme.ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ] else ...[
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _amount,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: fieldDecoration(
                      'Payment amount (PHP)',
                      hint: 'Enter an amount up to the outstanding balance',
                      icon: Icons.payments_outlined,
                    ),
                    validator: (value) =>
                        _validateAmount(value, _availableFor(_purpose)),
                  ),
                ],
                const SizedBox(height: 16),
                InkWell(
                  onTap: _pickDate,
                  child: InputDecorator(
                    decoration: fieldDecoration(
                      'Payment date',
                      errorText: _dateError,
                      icon: Icons.event_outlined,
                      suffix: const Icon(Icons.calendar_today, size: 20),
                    ),
                    child: Text(shortDate(_date)),
                  ),
                ),
                const SizedBox(height: 16),
                if (_saveError != null) ...[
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
                  const SizedBox(height: 12),
                ],
                FilledButton.icon(
                  onPressed: _saving ? null : _save,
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
                  label: const Text('Save Payment'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
