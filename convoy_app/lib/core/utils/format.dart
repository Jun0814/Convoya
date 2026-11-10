import 'package:intl/intl.dart';

// Example: 22 Nov 2026
String formatDate(DateTime date) {
  return DateFormat('d MMM yyyy').format(date);
}

// Example: Wed, 11 Nov 2026
String formatWeekdayDate(DateTime date) {
  return DateFormat('EEE, d MMM yyyy').format(date);
}

// Example: 1:17 AM
String formatTime(DateTime date) {
  return DateFormat('h:mm a').format(date);
}

// Example: Wed, 11 Nov 2026 at 1:17 AM
String formatDateTime(DateTime date) {
  return '${formatWeekdayDate(date)} at ${formatTime(date)}';
}

// "Motor Drive Group" -> "MG". A single word uses two letters: "Convoya" -> "CO".
String initialsFor(String name) {
  final parts = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .toList();
  if (parts.isEmpty) {
    return '?';
  }
  if (parts.length == 1) {
    final word = parts.first;
    final count = word.length >= 2 ? 2 : 1;
    return word.substring(0, count).toUpperCase();
  }
  return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
}

// Drops the hours and minutes so date pickers stay on the chosen day.
DateTime dateOnly(DateTime date) {
  return DateTime(date.year, date.month, date.day);
}
