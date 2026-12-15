import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:julekonkurrencer/models/advent_calendar_entry.dart';
import 'package:julekonkurrencer/widgets/calendar_mark.dart';

void main() {
  testWidgets('Each packaged calendar logo is displayed and decodable', (
    tester,
  ) async {
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    final logos = manifest.listAssets().where(
      (path) =>
          path.startsWith('assets/calendar_logos/') && path.endsWith('.png'),
    );
    expect(logos, isNotEmpty);
    for (final path in logos) {
      final id = path.split('/').last.split('.').first;
      final entry = AdventCalendarEntry.create(
        name: id,
        type: CalendarType.website,
        logo: 'https://www.google.com/s2/favicons?domain=example.com&sz=128',
      ).copyWith(id: id);

      await tester.pumpWidget(MaterialApp(home: CalendarMark(entry: entry)));
      final image = tester.widget<Image>(find.byType(Image));
      expect(image.image, isA<AssetImage>(), reason: entry.name);
      final asset = image.image as AssetImage;
      await tester.runAsync(() async {
        final data = await rootBundle.load(asset.assetName);
        final codec = await ui.instantiateImageCodec(
          data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
        );
        final frame = await codec.getNextFrame();
        expect(frame.image.width, greaterThan(0));
        expect(frame.image.height, greaterThan(0));
        frame.image.dispose();
        codec.dispose();
      });
    }
  });

  testWidgets('An unavailable remote logo falls back to the initial', (
    tester,
  ) async {
    final entry = AdventCalendarEntry.create(
      name: 'Butikskalender',
      type: CalendarType.website,
      logo: 'https://example.com/missing.png',
    );
    await tester.pumpWidget(MaterialApp(home: CalendarMark(entry: entry)));
    await tester.pumpAndSettle();
    expect(find.text('B'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
