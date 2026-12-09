import 'room.dart';
import 'utility_type.dart';

/// Previous and new meter reading of one room.
class RoomReading {
  const RoomReading({
    required this.room,
    required this.previous,
    required this.current,
  });

  final Room room;
  final double previous;
  final double current;

  double get usage => current - previous;
}

/// One room's computed share of the utility bill.
class UtilityShare {
  const UtilityShare({
    required this.room,
    required this.previous,
    required this.current,
    required this.usage,
    required this.share,
  });

  final Room room;
  final double previous;
  final double current;
  final double usage;
  final double share;
}

/// Result of splitting a utility bill (Wireframe 8).
class UtilityResult {
  const UtilityResult({
    required this.type,
    required this.totalBill,
    required this.totalUsage,
    required this.ratePerUnit,
    required this.shares,
  });

  final UtilityType type;
  final double totalBill;
  final double totalUsage;
  final double ratePerUnit;
  final List<UtilityShare> shares;
}
