import 'package:intl/intl.dart';

// Example: 22 Nov 2026
String formatDate(DateTime date) {
  return DateFormat('d MMM yyyy').format(date);
}

// Drops the hours and minutes so date pickers stay on the chosen day.
DateTime dateOnly(DateTime date) {
  return DateTime(date.year, date.month, date.day);
}
