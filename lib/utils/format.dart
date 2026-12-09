import 'package:intl/intl.dart';

/// Formats an amount as Philippine pesos, for example "PHP 2,500.00".
String peso(num value) => 'PHP ${NumberFormat('#,##0.00').format(value)}';

/// Formats an amount with two decimals and no currency, for example "1,200.00".
String money(num value) => NumberFormat('#,##0.00').format(value);

/// Formats a meter reading, for example "1,260" or "1,260.5".
String reading(num value) => NumberFormat('#,##0.##').format(value);

/// Formats a date, for example "Nov 25, 2026".
String shortDate(DateTime date) => DateFormat('MMM d, yyyy').format(date);

/// Formats a date and time, for example "Nov 22, 9:00 AM".
String shortDateTime(DateTime date) => DateFormat('MMM d, h:mm a').format(date);

/// Reads a number typed by the user (commas allowed). Returns null if invalid.
double? parseAmount(String? text) =>
    double.tryParse((text ?? '').replaceAll(',', '').trim());

/// First word of a full name, for greetings. Returns "there" when empty.
String firstName(String fullName) {
  final parts = fullName.trim().split(RegExp(r'\s+'));
  return parts.first.isEmpty ? 'there' : parts.first;
}

/// "1" becomes "Room 1" so a bare number is not confusing on a card. Names that
/// already say what they are (for example "Room 105" or "Annex") are unchanged.
String roomLabel(String name) {
  final trimmed = name.trim();
  return RegExp(r'^\d+[A-Za-z]?$').hasMatch(trimmed) ? 'Room $trimmed' : trimmed;
}
