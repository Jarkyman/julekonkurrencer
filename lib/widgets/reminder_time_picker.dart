import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../theme/dimensions.dart';

class ReminderTimePicker extends StatelessWidget {
  const ReminderTimePicker({
    super.key,
    required this.time,
    required this.onChanged,
  });

  final TimeOfDay time;
  final ValueChanged<TimeOfDay> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border.all(color: colors.outlineVariant),
        borderRadius: BorderRadius.circular(Dimensions.cardRadius),
      ),
      child: SizedBox(
        height: Dimensions.timePicker,
        child: CupertinoDatePicker(
          mode: CupertinoDatePickerMode.time,
          use24hFormat: true,
          initialDateTime: DateTime(2000, 1, 1, time.hour, time.minute),
          onDateTimeChanged: (dateTime) =>
              onChanged(TimeOfDay.fromDateTime(dateTime)),
        ),
      ),
    );
  }
}
