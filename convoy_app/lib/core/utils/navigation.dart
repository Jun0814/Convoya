import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

// Opens another screen. When the user comes back, [onReturn] redraws
// the screen they were on, so new sample data shows up.
//
// Create, Join, and Plan send back one word: created, joined, or planned.
Future<void> pushAndRefresh({
  required BuildContext context,
  required String route,
  required VoidCallback onReturn,
}) async {
  final result = await context.push<String>(route);
  if (!context.mounted) {
    return;
  }
  onReturn();

  final String? message;
  if (result == 'created') {
    message = 'Club created';
  } else if (result == 'joined') {
    message = 'You joined the club';
  } else if (result == 'created-event') {
    message = 'Event created';
  } else if (result == 'deleted') {
    message = 'Club deleted';
  } else if (result == 'car') {
    message = 'Car saved';
  } else {
    message = null;
  }

  if (message != null) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }
}
