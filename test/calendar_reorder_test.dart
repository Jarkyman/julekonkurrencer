import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:julekonkurrencer/models/advent_calendar_entry.dart';
import 'package:julekonkurrencer/widgets/calendar_list_card.dart';

void main() {
  testWidgets(
    'A drop above a group moves the calendar to the start of its group',
    (tester) async {
      final entries = [
        for (final name in ['Favorit', 'A', 'B', 'C'])
          AdventCalendarEntry.create(
            name: name,
            type: CalendarType.website,
            isFavorite: name == 'Favorit',
          ),
      ];
      List<AdventCalendarEntry>? result;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CalendarListCard(
              entries: entries,
              header: const SizedBox.shrink(),
              onOpen: (_) async {},
              onEdit: (_) async {},
              onDelete: (_) async {},
              onToggleFavorite: (_) async {},
              onToggleDoneToday: (_) async {},
              onReorder: (entries) => result = entries,
            ),
          ),
        ),
      );

      final list = tester.widget<ReorderableListView>(
        find.byType(ReorderableListView),
      );
      list.onReorderItem!(4, 2);

      expect(result, [entries[0], entries[2], entries[1], entries[3]]);
    },
  );
}
