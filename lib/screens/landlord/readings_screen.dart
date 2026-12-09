import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/app_navigation.dart';
import '../../controllers/rooms_controller.dart';
import '../../logic/utility_calculator.dart';
import '../../models/room.dart';
import '../../models/utility.dart';
import '../../models/utility_type.dart';
import '../../services/backend_repository.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/common.dart';
import '../../widgets/ui_kit.dart';
import 'utility_summary_screen.dart';

/// Wireframe 7: Log Meter Readings (Readings tab).
///
/// Rooms and previous readings come from Firestore. The split itself is real
/// logic (logic/utility_calculator.dart).
class ReadingsScreen extends StatefulWidget {
  const ReadingsScreen({super.key});

  @override
  State<ReadingsScreen> createState() => _ReadingsScreenState();
}

class _ReadingsScreenState extends State<ReadingsScreen> {
  final _formKey = GlobalKey<FormState>();
  UtilityType _type = UtilityType.electricity;

  // One bill field per utility, and one reading field per room and utility,
  // so switching between Electricity and Water keeps what was typed.
  final Map<UtilityType, TextEditingController> _bills = {
    for (final type in UtilityType.values) type: TextEditingController(),
  };
  final Map<String, TextEditingController> _readings = {};
  String? _formError;
  String? _previousRoomKey;
  Future<Map<String, double>>? _previousReadingsFuture;

  TextEditingController get _bill => _bills[_type]!;

  TextEditingController _controllerFor(String roomId) =>
      _readings.putIfAbsent('${_type.name}:$roomId', TextEditingController.new);

  @override
  void dispose() {
    for (final controller in _bills.values) {
      controller.dispose();
    }
    for (final controller in _readings.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<Map<String, double>> _loadPreviousReadings(
    List<Room> rooms,
    BackendRepository backend,
  ) async {
    final values = await Future.wait(
      rooms.map(
        (room) async => MapEntry(
          room.id,
          await backend.previousMeterReading(room.id, room.ownerId, _type),
        ),
      ),
    );
    return Map<String, double>.fromEntries(values);
  }

  Future<Map<String, double>> _previousReadingsFor(
    List<Room> rooms,
    BackendRepository backend,
  ) {
    final key =
        '${_type.name}|${rooms.map((room) => '${room.id}:${room.lastReadingFor(_type)}').join('|')}';
    if (_previousRoomKey != key) {
      _previousRoomKey = key;
      _previousReadingsFuture = _loadPreviousReadings(rooms, backend);
    }
    return _previousReadingsFuture!;
  }

  Future<void> _calculate(
    RoomsController rooms,
    Map<String, double> previousReadings,
  ) async {
    setState(() => _formError = null);
    if (!_formKey.currentState!.validate()) return;

    final occupied = rooms.rooms.where((r) => r.tenantName.isNotEmpty);
    final readings = [
      for (final room in occupied)
        RoomReading(
          room: room,
          previous: previousReadings[room.id] ?? 0,
          current: parseAmount(_controllerFor(room.id).text)!,
        ),
    ];
    final result = splitUtilityBill(
      type: _type,
      readings: readings,
      totalBill: parseAmount(_bill.text)!,
    );
    if (result == null) {
      setState(() {
        _formError = 'Total usage is zero. Check the readings and try again.';
      });
      return;
    }

    final nav = context.read<AppNavigation>();
    final messenger = ScaffoldMessenger.of(context);
    final applied = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => UtilitySummaryScreen(result: result),
      ),
    );
    if (applied == true) {
      final type = result.type;
      _bills[type]!.clear();
      for (final entry in _readings.entries) {
        if (entry.key.startsWith('${type.name}:')) entry.value.clear();
      }
      nav.setLandlordTab(0);
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            '${type.label} charges applied to the room balances.',
          ),
        ),
      );
      if (mounted) {
        setState(() {});
      }
    }
  }

  /// Numbered heading for each step of the form.
  Widget _stepTitle(int number, String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 22, bottom: 10),
      child: Row(
        children: [
          CircleAvatar(
            radius: 12,
            backgroundColor: AppTheme.blue,
            child: Text(
              '$number',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Text(
            text,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final rooms = context.watch<RoomsController>();
    final backend = context.read<BackendRepository>();
    final occupied = rooms.rooms.where((r) => r.tenantName.isNotEmpty).toList();

    Widget body;
    if (rooms.loading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (rooms.error != null) {
      body = MessageView(rooms.error!, icon: Icons.error_outline);
    } else if (occupied.isEmpty) {
      body = const MessageView(
        'Add a room with a tenant first. Readings are entered for occupied rooms.',
        icon: Icons.speed,
        title: 'No occupied rooms',
      );
    } else {
      body = FutureBuilder<Map<String, double>>(
        future: _previousReadingsFor(occupied, backend),
        builder: (context, previousSnapshot) {
          if (previousSnapshot.hasError) {
            return MessageView(
              backendErrorMessage(
                previousSnapshot.error!,
                fallback: 'Could not load previous meter readings. Check your connection and permissions.',
              ),
              icon: Icons.error_outline,
            );
          }
          if (!previousSnapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final previousReadings = previousSnapshot.data!;
          return ContentWidth(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _stepTitle(1, 'Utility'),
                    SegmentedButton<UtilityType>(
                      segments: [
                        for (final type in UtilityType.values)
                          ButtonSegment<UtilityType>(
                            value: type,
                            icon: Icon(
                              type == UtilityType.electricity
                                  ? Icons.bolt_outlined
                                  : Icons.water_drop_outlined,
                            ),
                            label: Text(type.label),
                          ),
                      ],
                      selected: {_type},
                      onSelectionChanged: (selection) => setState(() {
                        _type = selection.first;
                        _formError = null;
                      }),
                    ),
                    _stepTitle(2, 'Total ${_type.label.toLowerCase()} bill'),
                    TextFormField(
                      key: ValueKey('bill-${_type.name}'),
                      controller: _bill,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                      decoration: fieldDecoration(
                        'Total ${_type.label.toLowerCase()} bill (PHP)',
                        hint: '3000',
                        icon: Icons.receipt_long_outlined,
                      ),
                      validator: (value) {
                        final bill = parseAmount(value);
                        if (bill == null || bill <= 0) {
                          return 'Enter a total bill greater than zero.';
                        }
                        return null;
                      },
                    ),
                    _stepTitle(3, 'Meter readings (${_type.unit})'),
                    for (final room in occupied)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: InfoCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  AvatarBadge(room.tenantName, size: 40),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          room.name,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 16,
                                          ),
                                        ),
                                        Text(
                                          room.tenantName,
                                          style: const TextStyle(
                                            color: AppTheme.muted,
                                            fontSize: 12.5,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppTheme.blueLight,
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      'Previous: ${reading(previousReadings[room.id] ?? 0)} ${_type.unit}',
                                      style: const TextStyle(
                                        color: AppTheme.blue,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              TextFormField(
                                key: ValueKey('${_type.name}-${room.id}'),
                                controller: _controllerFor(room.id),
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                decoration: fieldDecoration(
                                  'New ${_type.label.toLowerCase()} reading',
                                  icon: Icons.speed_outlined,
                                ),
                                validator: (value) {
                                  final current = parseAmount(value);
                                  if (current == null) {
                                    return 'Enter the new meter reading.';
                                  }
                                  if (current <
                                      (previousReadings[room.id] ?? 0)) {
                                    return 'Reading cannot be lower than the previous reading.';
                                  }
                                  return null;
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                    if (_formError != null) ...[
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppTheme.overdueLight,
                          borderRadius: BorderRadius.circular(
                            AppTheme.radiusSmall,
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.error_outline,
                              size: 18,
                              color: AppTheme.overdue,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _formError!,
                                style: const TextStyle(color: AppTheme.overdue),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    const SizedBox(height: 8),
                    FilledButton.icon(
                      onPressed: () => _calculate(rooms, previousReadings),
                      icon: const Icon(Icons.calculate_outlined),
                      label: const Text('Calculate Shares'),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    }

    return Scaffold(
      appBar: bhAppBar(
        context,
        'Log Meter Readings',
        subtitle: 'Split the electricity or water bill by usage',
        showSignOut: true,
      ),
      body: body,
    );
  }
}
