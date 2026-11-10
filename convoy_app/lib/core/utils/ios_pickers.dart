import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'package:convoy_app/core/widgets/primary_button.dart';

Future<DateTime?> showIosDateSheet({
  required BuildContext context,
  required DateTime initial,
  required DateTime firstDate,
  required DateTime lastDate,
}) {
  final start = initial.isBefore(firstDate)
      ? firstDate
      : (initial.isAfter(lastDate) ? lastDate : initial);
  return _showWheel(
    context: context,
    title: 'Select Date',
    initial: start,
    picker: (onChanged) {
      return CupertinoDatePicker(
        mode: CupertinoDatePickerMode.date,
        dateOrder: DatePickerDateOrder.dmy,
        initialDateTime: start,
        minimumDate: firstDate,
        maximumDate: lastDate,
        onDateTimeChanged: onChanged,
      );
    },
  );
}

Future<DateTime?> showIosTimeSheet({
  required BuildContext context,
  required DateTime initial,
}) {
  return _showWheel(
    context: context,
    title: 'Select Time',
    initial: initial,
    picker: (onChanged) {
      return CupertinoDatePicker(
        mode: CupertinoDatePickerMode.time,
        use24hFormat: false,
        initialDateTime: initial,
        onDateTimeChanged: onChanged,
      );
    },
  );
}

Future<DateTime?> _showWheel({
  required BuildContext context,
  required String title,
  required DateTime initial,
  required Widget Function(ValueChanged<DateTime> onChanged) picker,
}) {
  final chosen = <DateTime>[initial];
  return showModalBottomSheet<DateTime>(
    context: context,
    backgroundColor: const Color(0xFF1C1C1E),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (sheetContext) {
      return SafeArea(
        child: SizedBox(
          height: 380,
          child: Column(
            children: [
              const SizedBox(height: 14),
              Text(title, style: Theme.of(sheetContext).textTheme.titleMedium),
              Expanded(
                child: CupertinoTheme(
                  data: const CupertinoThemeData(
                    brightness: Brightness.dark,
                    textTheme: CupertinoTextThemeData(
                      dateTimePickerTextStyle: TextStyle(
                        color: Colors.white,
                        fontSize: 21,
                      ),
                    ),
                  ),
                  child: picker((value) => chosen[0] = value),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                child: PrimaryButton(
                  label: 'Done',
                  onPressed: () => Navigator.pop(sheetContext, chosen[0]),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
