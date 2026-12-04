import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/app_navigation.dart';
import '../../controllers/rooms_controller.dart';
import '../../logic/utility_calculator.dart';
import '../../models/room.dart';
import '../../models/utility.dart';
import '../../services/backend_repository.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/common.dart';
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
  final _bill = TextEditingController();

  // One text controller per room, created when the room first appears.
  final Map<String, TextEditingController> _readings = {};
  String? _formError;
  String? _previousRoomKey;
  Future<Map<String, double>>? _previousReadingsFuture;

  TextEditingController _controllerFor(String roomId) =>
      _readings.putIfAbsent(roomId, TextEditingController.new);

  @override
  void dispose() {
    _bill.dispose();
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
          await backend.previousMeterReading(room.id, room.ownerId),
        ),
      ),
    );
    return Map<String, double>.fromEntries(values);
  }

  Future<Map<String, double>> _previousReadingsFor(
    List<Room> rooms,
    BackendRepository backend,
  ) {
    final key = rooms
        .map((room) => '${room.id}:${room.lastMeterReading}')
        .join('|');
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
      _bill.clear();
      for (final controller in _readings.values) {
        controller.clear();
      }
      nav.setLandlordTab(0);
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Utility charges applied to the room balances.'),
        ),
      );
      if (mounted) {
        setState(() {});
      }
    }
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
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      controller: _bill,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: fieldDecoration(
                        'Total utility bill (PHP)',
                        hint: '3000',
                      ),
                      validator: (value) {
                        final bill = parseAmount(value);
                        if (bill == null || bill <= 0) {
                          return 'Enter a total bill greater than zero.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    for (final room in occupied)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: InfoCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                room.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Previous reading: ${reading(previousReadings[room.id] ?? 0)}',
                                style: const TextStyle(color: AppTheme.muted),
                              ),
                              const SizedBox(height: 10),
                              TextFormField(
                                controller: _controllerFor(room.id),
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                decoration: fieldDecoration('New reading'),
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
                      Text(
                        _formError!,
                        style: const TextStyle(color: AppTheme.overdue),
                      ),
                      const SizedBox(height: 12),
                    ],
                    FilledButton(
                      onPressed: () => _calculate(rooms, previousReadings),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.blue,
                        minimumSize: const Size.fromHeight(48),
                      ),
                      child: const Text('Calculate Shares'),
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
        subtitle: 'Enter readings and split the utility bill',
        showSignOut: true,
      ),
      body: body,
    );
  }
}
