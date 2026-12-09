import '../models/utility.dart';
import '../models/utility_type.dart';

/// Splits a utility bill between rooms in proportion to their usage.
///
/// rate per unit = total bill / total usage
/// room share    = room usage * rate per unit
///
/// Each share is rounded to centavos. Any rounding difference is added to the
/// last room that used power, so the shares always add up to the total bill.
///
/// Returns null when the bill or the total usage is not above zero.
UtilityResult? splitUtilityBill({
  UtilityType type = UtilityType.electricity,
  required List<RoomReading> readings,
  required double totalBill,
}) {
  final totalUsage = readings.fold<double>(0, (sum, r) => sum + r.usage);
  if (totalBill <= 0 || totalUsage <= 0) return null;

  final rate = totalBill / totalUsage;
  final shares = <UtilityShare>[];
  var allocated = 0.0;

  for (final r in readings) {
    final share = (r.usage * rate * 100).roundToDouble() / 100;
    allocated += share;
    shares.add(UtilityShare(
      room: r.room,
      previous: r.previous,
      current: r.current,
      usage: r.usage,
      share: share,
    ));
  }

  final difference = double.parse((totalBill - allocated).toStringAsFixed(2));
  if (difference != 0) {
    final i = shares.lastIndexWhere((s) => s.usage > 0);
    final s = shares[i];
    shares[i] = UtilityShare(
      room: s.room,
      previous: s.previous,
      current: s.current,
      usage: s.usage,
      share: double.parse((s.share + difference).toStringAsFixed(2)),
    );
  }

  return UtilityResult(
    type: type,
    totalBill: totalBill,
    totalUsage: totalUsage,
    ratePerUnit: rate,
    shares: shares,
  );
}
