import 'package:flutter/material.dart';

import '../models/advent_calendar_entry.dart';
import '../theme/dimensions.dart';
import '../widgets/predefined_card.dart';
import '../widgets/primary_button.dart';
import '../widgets/screen_content.dart';

class PredefinedSelectionScreen extends StatefulWidget {
  const PredefinedSelectionScreen({
    super.key,
    required this.entries,
    this.alreadyAddedIds = const {},
  });

  final List<AdventCalendarEntry> entries;
  final Set<String> alreadyAddedIds;

  @override
  State<PredefinedSelectionScreen> createState() =>
      _PredefinedSelectionScreenState();
}

class _PredefinedSelectionScreenState extends State<PredefinedSelectionScreen> {
  final _selectedIds = <String>{};

  @override
  Widget build(BuildContext context) {
    final count = _selectedIds.length;
    return Scaffold(
      appBar: AppBar(title: const Text('Julekalendere')),
      body: SafeArea(
        top: false,
        child: ScreenContent(
          maxWidth: Dimensions.catalogWidth,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Dimensions.gutter),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: PredefinedCalendarList(
                    heading: const ScreenHeading(
                      title: 'Vælg dine kalendere',
                      description: 'Vælg dem, du vil have på din egen liste.',
                    ),
                    entries: widget.entries,
                    selectedIds: _selectedIds,
                    alreadyAddedIds: widget.alreadyAddedIds,
                    onToggle: _toggle,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(
                    top: Dimensions.sm,
                    bottom: Dimensions.md,
                  ),
                  child: PrimaryButton(
                    label: count == 0
                        ? 'Vælg en kalender'
                        : count == 1
                        ? 'Tilføj 1 kalender'
                        : 'Tilføj $count kalendere',
                    onPressed: count == 0 ? null : _submit,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _toggle(String id) {
    setState(() {
      if (!_selectedIds.add(id)) _selectedIds.remove(id);
    });
  }

  void _submit() {
    final chosen = widget.entries
        .where((entry) => _selectedIds.contains(entry.id))
        .toList(growable: false);
    Navigator.of(context).pop(chosen);
  }
}
