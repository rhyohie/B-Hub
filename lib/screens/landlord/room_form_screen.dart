import 'package:flutter/material.dart';

import '../../controllers/rooms_controller.dart';
import '../../models/app_user.dart';
import '../../models/room.dart';
import '../../services/backend_repository.dart';
import '../../services/room_repository.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/common.dart';

/// Wireframe 4: Room Form (add or edit a room).
class RoomFormScreen extends StatefulWidget {
  const RoomFormScreen({
    super.key,
    required this.user,
    required this.repo,
    required this.controller,
    this.room,
  });

  final AppUser user;
  final RoomRepository repo;

  /// Used to check that the room name is not already taken.
  final RoomsController controller;

  /// The room being edited, or null when adding a new room.
  final Room? room;

  @override
  State<RoomFormScreen> createState() => _RoomFormScreenState();
}

class _RoomFormScreenState extends State<RoomFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _rent;
  late final TextEditingController _tenant;
  late final TextEditingController _email;
  late final TextEditingController _initialElectric;
  late final TextEditingController _initialWater;
  DateTime? _moveIn;
  String? _dateError;
  String? _saveError;
  bool _busy = false;

  bool get _editing => widget.room != null;

  @override
  void initState() {
    super.initState();
    final r = widget.room;
    _name = TextEditingController(text: r?.name ?? '');
    _rent = TextEditingController(
      text: r == null ? '' : r.monthlyRent.toStringAsFixed(2),
    );
    _tenant = TextEditingController(text: r?.tenantName ?? '');
    _email = TextEditingController(text: r?.tenantEmail ?? '');
    _initialElectric = TextEditingController(
      text: r == null ? '' : r.lastElectricReading.toStringAsFixed(2),
    );
    _initialWater = TextEditingController(
      text: r == null ? '' : r.lastWaterReading.toStringAsFixed(2),
    );
    _moveIn = r?.moveInDate;
  }

  @override
  void dispose() {
    _name.dispose();
    _rent.dispose();
    _tenant.dispose();
    _email.dispose();
    _initialElectric.dispose();
    _initialWater.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _moveIn ?? now,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 5),
    );
    if (picked != null) {
      setState(() {
        _moveIn = picked;
        _dateError = null;
      });
    }
  }

  double _startingReading(TextEditingController controller) =>
      double.tryParse(controller.text.replaceAll(',', '').trim()) ?? 0;

  String? _validateReading(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return null;
    final reading = double.tryParse(text.replaceAll(',', ''));
    if (reading == null || !reading.isFinite || reading < 0) {
      return 'Enter a meter reading of zero or more.';
    }
    return null;
  }

  double? _parseRent(String? text) =>
      double.tryParse((text ?? '').replaceAll(',', '').trim());

  Future<void> _save() async {
    final valid = _formKey.currentState!.validate();
    if (_moveIn == null) {
      setState(() => _dateError = 'Select the move-in date.');
    }
    if (!valid || _moveIn == null) return;

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final existing = widget.room;
    final rent = _parseRent(_rent.text)!;
    final email = _email.text.trim().toLowerCase();
    final moveIn = dateOnly(_moveIn!);
    final dueDate = existing == null
        ? Room.firstDueDate(moveIn)
        : Room.dueDateAfterMoveInChange(
            previousMoveIn: existing.moveInDate,
            currentDueDate: existing.dueDate,
            newMoveIn: moveIn,
          );

    final room = Room(
      id: existing?.id ?? '',
      ownerId: widget.user.uid,
      name: _name.text.trim(),
      tenantName: _tenant.text.trim(),
      tenantEmail: email.isEmpty ? null : email,
      monthlyRent: rent,
      moveInDate: moveIn,
      dueDate: dueDate,
      balance: existing?.balance ?? rent,
      rentBalance: existing?.rentBalance ?? rent,
      electricBalance: existing?.electricBalance ?? 0,
      waterBalance: existing?.waterBalance ?? 0,
      lastElectricReading:
          existing?.lastElectricReading ?? _startingReading(_initialElectric),
      lastWaterReading:
          existing?.lastWaterReading ?? _startingReading(_initialWater),
      electricCharges: existing?.electricCharges ?? 0,
      waterCharges: existing?.waterCharges ?? 0,
      nextRentChargeDate:
          existing?.nextRentChargeDate ?? Room.firstDueDate(moveIn),
    );

    setState(() {
      _busy = true;
      _saveError = null;
    });
    try {
      if (existing == null) {
        await widget.repo.addRoom(room);
      } else {
        await widget.repo.updateRoom(room);
      }
      String? reloadErrorMessage;
      try {
        await widget.controller.reload();
      } catch (error) {
        reloadErrorMessage =
            'Room saved, but the latest data could not be reloaded. '
            '${backendErrorMessage(error, fallback: 'Check your connection and reopen the room.')}';
      }
      navigator.pop();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            reloadErrorMessage ?? (_editing ? 'Room updated.' : 'Room saved.'),
          ),
        ),
      );
    } catch (error) {
      if (mounted) {
        setState(() {
          _busy = false;
          _saveError = backendErrorMessage(
            error,
            fallback:
                'Could not save the room. Check your connection and try again.',
          );
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: bhAppBar(
        context,
        _editing ? 'Edit Room' : 'Add Room',
        subtitle: 'Enter room and tenant details',
      ),
      body: SafeArea(
        child: ContentWidth(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SectionTitle('Room details'),
                  InfoCard(
                    child: Column(
                      children: [
                        TextFormField(
                          controller: _name,
                          decoration: fieldDecoration(
                            'Room name or number',
                            hint: 'Room 105',
                            icon: Icons.meeting_room_outlined,
                          ),
                          validator: (value) {
                            final v = value?.trim() ?? '';
                            if (v.isEmpty) return 'Room name is required.';
                            if (widget.controller.nameExists(
                              v,
                              exceptId: widget.room?.id,
                            )) {
                              return 'A room with this name already exists.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _rent,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: fieldDecoration(
                            'Monthly rent (PHP)',
                            hint: '2500',
                            icon: Icons.payments_outlined,
                          ),
                          validator: (value) {
                            final rent = _parseRent(value);
                            if (rent == null || !rent.isFinite || rent <= 0) {
                              return 'Enter a rent amount greater than zero.';
                            }
                            return null;
                          },
                        ),
                        if (!_editing) ...[
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _initialElectric,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: fieldDecoration(
                              'Starting electric meter reading (optional)',
                              hint: 'Leave blank for a new meter',
                              icon: Icons.bolt_outlined,
                            ),
                            validator: _validateReading,
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _initialWater,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: fieldDecoration(
                              'Starting water meter reading (optional)',
                              hint: 'Leave blank for a new meter',
                              icon: Icons.water_drop_outlined,
                            ),
                            validator: _validateReading,
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SectionTitle('Tenant details'),
                  InfoCard(
                    child: Column(
                      children: [
                        TextFormField(
                          controller: _tenant,
                          textCapitalization: TextCapitalization.words,
                          decoration: fieldDecoration(
                            'Tenant name',
                            icon: Icons.person_outline,
                          ),
                          validator: (value) =>
                              (value == null || value.trim().isEmpty)
                              ? 'Tenant name is required.'
                              : null,
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _email,
                          keyboardType: TextInputType.emailAddress,
                          autocorrect: false,
                          decoration: fieldDecoration(
                            'Tenant email',
                            hint: 'Required to link the tenant\'s account',
                            icon: Icons.mail_outline,
                          ),
                          validator: (value) {
                            final v = value?.trim() ?? '';
                            if (v.isEmpty) {
                              return 'Tenant email is required.';
                            }
                            return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                                    .hasMatch(v)
                                ? null
                                : 'Enter a valid email address.';
                          },
                        ),
                        const SizedBox(height: 14),
                        InkWell(
                          borderRadius: BorderRadius.circular(
                            AppTheme.radiusSmall,
                          ),
                          onTap: _pickDate,
                          child: InputDecorator(
                            decoration: fieldDecoration(
                              'Move-in date',
                              errorText: _dateError,
                              icon: Icons.event_outlined,
                              suffix: const Icon(Icons.arrow_drop_down),
                            ),
                            child: Text(
                              _moveIn == null
                                  ? 'Select a date'
                                  : shortDate(_moveIn!),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_saveError != null) ...[
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppTheme.overdueLight,
                        borderRadius: BorderRadius.circular(
                          AppTheme.radiusSmall,
                        ),
                      ),
                      child: Text(
                        _saveError!,
                        style: const TextStyle(color: AppTheme.overdue),
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  FilledButton.icon(
                    onPressed: _busy ? null : _save,
                    icon: _busy
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.check_rounded),
                    label: const Text('Save Room'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
