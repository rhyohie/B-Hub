import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/room.dart';
import '../../services/backend_repository.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/common.dart';
import '../shared/receipt_screen.dart';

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
  late DateTime _date;
  String? _dateError;
  String? _saveError;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _amount = TextEditingController(
      text: widget.room.balance.toStringAsFixed(2),
    );
    _date = dateOnly(DateTime.now());
  }

  @override
  void dispose() {
    _amount.dispose();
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

    setState(() {
      _saving = true;
      _saveError = null;
    });
    try {
      final receipt = await context.read<BackendRepository>().recordPayment(
        room: widget.room,
        amount: parseAmount(_amount.text)!,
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

  @override
  Widget build(BuildContext context) {
    final room = widget.room;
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
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Current record',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 6),
                      KeyValueRow('Room', room.name),
                      KeyValueRow('Tenant', room.tenantName),
                      KeyValueRow('Current balance', peso(room.balance)),
                      KeyValueRow('Due date', shortDate(room.dueDate)),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _amount,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: fieldDecoration('Payment amount (PHP)'),
                  validator: (value) {
                    final amount = parseAmount(value);
                    if (amount == null || amount <= 0) {
                      return 'Enter an amount greater than zero.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                InkWell(
                  onTap: _pickDate,
                  child: InputDecorator(
                    decoration: fieldDecoration(
                      'Payment date',
                      errorText: _dateError,
                      suffix: const Icon(Icons.calendar_today, size: 20),
                    ),
                    child: Text(shortDate(_date)),
                  ),
                ),
                const SizedBox(height: 16),
                if (_saveError != null) ...[
                  Text(
                    _saveError!,
                    style: const TextStyle(color: AppTheme.overdue),
                  ),
                  const SizedBox(height: 12),
                ],
                FilledButton(
                  onPressed: _saving ? null : _save,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.blue,
                    minimumSize: const Size.fromHeight(48),
                  ),
                  child: _saving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Save Payment'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
