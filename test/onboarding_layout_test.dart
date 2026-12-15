import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:julekonkurrencer/models/advent_calendar_entry.dart';
import 'package:julekonkurrencer/screens/onboarding_screen.dart';
import 'package:julekonkurrencer/theme/app_theme.dart';

void main() {
  testWidgets('The guide works on a narrow dark screen with large text', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final entry = AdventCalendarEntry.create(
      name: 'En julekalender med et ekstra langt navn',
      type: CalendarType.website,
    );
    OnboardingResult? result;
    var permissionRequests = 0;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(2)),
          child: child!,
        ),
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              result = await Navigator.of(context).push(
                MaterialPageRoute<OnboardingResult>(
                  builder: (_) => OnboardingScreen(
                    predefined: [entry],
                    onRequestPermission: () async {
                      permissionRequests++;
                      return true;
                    },
                  ),
                ),
              );
            },
            child: const Text('Vis guide'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Vis guide'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kom i gang'));
    await tester.pumpAndSettle();
    expect(find.text('Vælg dine kalendere'), findsOneWidget);
    final calendar = find.widgetWithText(InkWell, entry.name).hitTestable();
    await tester.scrollUntilVisible(calendar, 100);
    await tester.tap(calendar);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fortsæt'));
    await tester.pumpAndSettle();
    expect(permissionRequests, 0);
    final permission = find.text('Slå påmindelser til').hitTestable();
    await tester.scrollUntilVisible(permission, 100);
    await tester.tap(permission);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Færdig'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(permissionRequests, 1);
    expect(result?.selectedPredefined, [entry]);
    expect(result?.notificationsEnabled, isTrue);
    expect(result?.reminderTime, const TimeOfDay(hour: 9, minute: 0));
  });
}
