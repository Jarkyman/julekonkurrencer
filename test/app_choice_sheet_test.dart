import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:julekonkurrencer/services/app_picker.dart';
import 'package:julekonkurrencer/theme/app_theme.dart';
import 'package:julekonkurrencer/widgets/app_choice_sheet.dart';

void main() {
  testWidgets('App search remains usable in landscape above the keyboard', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(740, 360);
    tester.view.viewInsets = const FakeViewPadding(bottom: 240);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);

    const app = AppChoice(name: 'Min kalender', packageName: 'dk.jul.kalender');
    AppChoice? selected;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: Scaffold(
          resizeToAvoidBottomInset: false,
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                selected = await showModalBottomSheet<AppChoice>(
                  context: context,
                  isScrollControlled: true,
                  useSafeArea: true,
                  showDragHandle: true,
                  builder: (_) => AppChoiceSheet(
                    initialQuery: '',
                    initialResults: const [],
                    search: (query) => query == 'jul' ? [app] : [],
                  ),
                );
              },
              child: const Text('Vælg app'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Vælg app'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'jul');
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    tester.view.resetViewInsets();
    await tester.pumpAndSettle();
    await tester.tap(find.text(app.name).hitTestable());
    await tester.pumpAndSettle();
    expect(selected, app);
  });
}
