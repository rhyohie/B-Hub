/// The two utilities a landlord bills separately. Each has its own meter
/// readings, its own bill, and its own balance on a room.
enum UtilityType {
  electricity('Electricity', 'kWh'),
  water('Water', 'm³');

  const UtilityType(this.label, this.unit);

  final String label;
  final String unit;
}
