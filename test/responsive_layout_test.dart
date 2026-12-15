import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:julekonkurrencer/models/advent_calendar_entry.dart';
import 'package:julekonkurrencer/screens/home_screen.dart';
import 'package:julekonkurrencer/screens/predefined_selection_screen.dart';
import 'package:julekonkurrencer/services/analytics_service.dart';
import 'package:julekonkurrencer/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const viewports = [
    (size: Size(320, 568), scale: 2.0, brightness: Brightness.light),
    (size: Size(360, 640), scale: 1.0, brightness: Brightness.dark),
    (size: Size(740, 360), scale: 2.0, brightness: Brightness.dark),
    (size: Size(1024, 768), scale: 1.0, brightness: Brightness.light),
  ];

  for (final viewport in viewports) {
    testWidgets('Main routes fit ${viewport.size} at ${viewport.scale}×', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = viewport.size;
      tester.platformDispatcher.textScaleFactorTestValue = viewport.scale;
      tester.platformDispatcher.platformBrightnessTestValue =
          viewport.brightness;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      SharedPreferences.setMockInitialValues({'onboarding_seen': true});

      Widget app(Widget screen) => MaterialApp(
        key: ValueKey(screen.runtimeType),
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('da')],
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        home: screen,
      );

      await tester.pumpWidget(app(HomeScreen(analytics: AnalyticsService())));
      await tester.pumpAndSettle();

      final addCalendar = find.text('Tilføj kalender');
      expect(addCalendar.hitTestable(), findsOneWidget);
      final fab = find.byType(FloatingActionButton);
      final homeScroll = find.byType(Scrollable).first;
      final position = tester.state<ScrollableState>(homeScroll).position;
      position.jumpTo(position.maxScrollExtent);
      await tester.pumpAndSettle();
      final lastAction = find.text('Find julekalendere').hitTestable();
      expect(lastAction, findsOneWidget);
      expect(
        tester.getRect(lastAction).bottom,
        lessThan(tester.getTopLeft(fab).dy),
      );

      await tester.tap(find.byTooltip('Menu'));
      await tester.pumpAndSettle();
      final maps = find.text('Åbn lokation på kort').hitTestable();
      await tester.scrollUntilVisible(
        maps,
        100,
        scrollable: find.descendant(
          of: find.byType(Drawer),
          matching: find.byType(Scrollable),
        ),
      );
      expect(maps, findsOneWidget);
      tester.state<ScaffoldState>(find.byType(Scaffold)).closeDrawer();
      await tester.pumpAndSettle();

      await tester.tap(addCalendar);
      await tester.pumpAndSettle();
      expect(find.text('Tilføj manuelt').hitTestable(), findsOneWidget);
      await tester.tap(find.text('Tilføj manuelt'));
      await tester.pumpAndSettle();
      expect(find.text('Ny kalender'), findsOneWidget);
      final formScroll = find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first;
      final name = find.widgetWithText(TextFormField, 'Navn').hitTestable();
      await tester.scrollUntilVisible(name, 80, scrollable: formScroll);
      await tester.enterText(name, 'Min butikskalender');
      await tester.pumpAndSettle();
      final save = find.text('Gem').hitTestable();
      await tester.scrollUntilVisible(save, 100, scrollable: formScroll);
      expect(save, findsOneWidget);
      final entry = AdventCalendarEntry.create(
        name: 'En julekalender med et langt navn',
        type: CalendarType.website,
        note: 'Åbn dagens låge, og deltag i konkurrencen om en præmie.',
      );
      await tester.pumpWidget(app(PredefinedSelectionScreen(entries: [entry])));
      await tester.pumpAndSettle();
      expect(find.text('Vælg dine kalendere'), findsOneWidget);
      final calendar = find.widgetWithText(InkWell, entry.name).hitTestable();
      await tester.scrollUntilVisible(calendar, 100);
      await tester.tap(calendar);
      await tester.pumpAndSettle();
      expect(find.text('Tilføj 1 kalender').hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
