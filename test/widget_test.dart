import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:julekonkurrencer/main.dart';
import 'package:julekonkurrencer/models/advent_calendar_entry.dart';
import 'package:julekonkurrencer/screens/edit_entry_screen.dart';
import 'package:julekonkurrencer/services/analytics_service.dart';
import 'package:julekonkurrencer/services/done_today_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<AdventCalendarEntry> loadCalendar(WidgetTester tester) async {
    final entry = AdventCalendarEntry.create(
      name: 'Testkalender',
      type: CalendarType.website,
      url: 'https://example.org/jul',
    );
    SharedPreferences.setMockInitialValues({
      'onboarding_seen': true,
      'calendar_entries': jsonEncode([entry.toJson()]),
    });
    await tester.pumpWidget(JulekonkurrencerApp(analytics: AnalyticsService()));
    await tester.pumpAndSettle();
    return entry;
  }

  testWidgets('Returning user sees the empty calendar list', (tester) async {
    SharedPreferences.setMockInitialValues({'onboarding_seen': true});

    await tester.pumpWidget(JulekonkurrencerApp(analytics: AnalyticsService()));
    await tester.pumpAndSettle();

    expect(find.text('Ingen kalendere endnu'), findsOneWidget);
  });

  testWidgets(
    'A successful launch marks the calendar, then resume refreshes its day',
    (tester) async {
      final entry = await loadCalendar(tester);
      const launcher = MethodChannel('plugins.flutter.io/url_launcher');
      final messenger = tester.binding.defaultBinaryMessenger;
      var opens = false;
      messenger.setMockMethodCallHandler(launcher, (_) async => opens);
      addTearDown(() => messenger.setMockMethodCallHandler(launcher, null));

      await tester.tap(find.text(entry.name));
      await tester.pumpAndSettle();
      expect(find.text('Kunne ikke åbne linket.'), findsOneWidget);
      expect(find.text('Brugt i dag'), findsNothing);

      opens = true;
      await tester.tap(find.text(entry.name));
      await tester.pumpAndSettle();
      expect(find.text('Brugt i dag'), findsOneWidget);
      expect(await DoneTodayService().isDone(entry.id, DateTime.now()), isTrue);

      await DoneTodayService().setDone(
        entry.id,
        DateTime.now().subtract(const Duration(days: 1)),
      );
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(find.text('Brugt i dag'), findsNothing);
      expect(find.text('I dag'), findsOneWidget);
    },
  );

  testWidgets('Swipes toggle used status or reveal actions', (tester) async {
    final entry = await loadCalendar(tester);
    final row = find.text(entry.name);
    final status = DoneTodayService();
    await tester.drag(row, const Offset(260, 0));
    await tester.pumpAndSettle();
    expect(await status.isDone(entry.id, DateTime.now()), isTrue);

    await tester.drag(row, const Offset(260, 0));
    await tester.pumpAndSettle();
    expect(await status.isDone(entry.id, DateTime.now()), isFalse);

    await tester.drag(row, const Offset(-300, 0));
    await tester.pumpAndSettle();
    expect(find.text('Redigér'), findsOneWidget);
    expect(find.text('Slet'), findsOneWidget);
    expect(row, findsOneWidget);

    await tester.tap(find.text('Redigér'));
    await tester.pumpAndSettle();
    expect(find.text('Rediger kalender'), findsOneWidget);
  });

  testWidgets('Add menu exposes the catalog and manual creation', (
    tester,
  ) async {
    await loadCalendar(tester);
    await tester.tap(find.text('Tilføj kalender'));
    await tester.pumpAndSettle();
    expect(find.text('Find julekalendere'), findsOneWidget);
    expect(find.text('Tilføj manuelt'), findsOneWidget);
    await tester.tap(find.text('Find julekalendere'));
    await tester.pumpAndSettle();
    expect(find.text('Vælg dine kalendere'), findsOneWidget);
    expect(find.text('Bog & idé'), findsOneWidget);
  });

  testWidgets('Link paste preserves manual text and type changes use chips', (
    tester,
  ) async {
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.getData') {
        return {'text': 'https://example.org/jul'};
      }
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    await tester.pumpWidget(const MaterialApp(home: EditEntryScreen()));
    expect(find.byType(ChoiceChip), findsNWidgets(4));

    await tester.enterText(find.byType(TextFormField).first, 'Mit navn');
    await tester.tap(find.byTooltip('Indsæt link'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Mit navn'), findsOneWidget);
    expect(find.text('https://example.org/jul'), findsOneWidget);

    await tester.tap(find.text('Fysisk'));
    await tester.pumpAndSettle();
    expect(find.text('Lokation'), findsOneWidget);
  });
}
