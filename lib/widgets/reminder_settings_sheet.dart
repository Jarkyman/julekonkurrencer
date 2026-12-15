import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../theme/dimensions.dart';
import 'primary_button.dart';
import 'reminder_time_picker.dart';
import 'screen_content.dart';

class ReminderSettingsResult {
  ReminderSettingsResult({required this.enabled, required this.time});

  final bool enabled;
  final TimeOfDay time;
}

Future<ReminderSettingsResult?> showReminderSettingsSheet({
  required BuildContext context,
  required bool initialEnabled,
  required TimeOfDay initialTime,
}) {
  var localEnabled = initialEnabled;
  var localTime = initialTime;

  return showModalBottomSheet<ReminderSettingsResult>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (context) => StatefulBuilder(
      builder: (context, setSheetState) => SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            Dimensions.gutter,
            Dimensions.xs,
            Dimensions.gutter,
            Dimensions.lg,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const ScreenHeading(
                title: 'Påmindelser',
                description:
                    'Vælg, hvornår du vil have besked om dagens låger.',
              ),
              const SizedBox(height: Dimensions.md),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Daglig påmindelse'),
                value: localEnabled,
                onChanged: (value) => setSheetState(() => localEnabled = value),
              ),
              if (localEnabled) ...[
                ReminderTimePicker(
                  time: localTime,
                  onChanged: (time) => setSheetState(() => localTime = time),
                ),
                if (defaultTargetPlatform == TargetPlatform.android) ...[
                  const SizedBox(height: Dimensions.sm),
                  const Text(
                    'Android kan levere påmindelsen lidt efter det valgte tidspunkt.',
                  ),
                ],
              ],
              const SizedBox(height: Dimensions.lg),
              PrimaryButton(
                label: 'Gem',
                onPressed: () => Navigator.of(context).pop(
                  ReminderSettingsResult(
                    enabled: localEnabled,
                    time: localTime,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
