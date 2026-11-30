// Store screenshots. Run locally with:
//   STORE_SHOTS=1 flutter test test/store_screenshots_test.dart
// Output: build/store_shots/<lang>/<n>.png at 1290x2796. Not part of CI.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:prediabetesdiet/app.dart';
import 'package:prediabetesdiet/core/data.dart';
import 'package:prediabetesdiet/l10n/strings.dart';

Future<void> _font(String family, List<String> paths) async {
  final loader = FontLoader(family);
  for (final p in paths) {
    loader.addFont(
      Future.value(ByteData.sublistView(File(p).readAsBytesSync())),
    );
  }
  await loader.load();
}

void main() {
  testWidgets(
    'store screenshots',
    skip: Platform.environment['STORE_SHOTS'] == null,
    (tester) async {
      final sdk = Platform.environment['FLUTTER_ROOT'] ??
          '${Platform.environment['HOME']}/flutter';
      await _font('MaterialIcons', [
        '$sdk/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
      ]);
      await _font('Roboto', [
        '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',
        '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',
      ]);

      tester.view.physicalSize = const Size(1290, 2796);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      final now = DateTime.now();
      final log = <Map<String, dynamic>>[];
      for (var i = 0; i < 6; i++) {
        log.add({'d': now.subtract(Duration(days: 30 - i * 6)).millisecondsSinceEpoch, 't': 'w', 'v': 96.0 - i * 0.8});
      }
      for (var i = 0; i < 5; i++) {
        log.add({'d': now.subtract(Duration(days: i)).millisecondsSinceEpoch, 't': 'a', 'v': 30.0 + i * 5});
      }
      SharedPreferences.setMockInitialValues({'pd_log': jsonEncode(log), 'is_premium': true});

      await tester.runAsync(() async {
        await Data.sections();
        await Data.gi();
        await Data.plan();
      });
      final key = GlobalKey();
      await tester.pumpWidget(
          RepaintBoundary(key: key, child: const PrediabetesApp()));

      Future<void> settle([int pumps = 6]) async {
        for (var i = 0; i < pumps; i++) {
          await tester.pump(const Duration(milliseconds: 400));
        }
      }

      var n = 0;
      var lang = 'en';
      Future<void> shoot() async {
        n++;
        await settle();
        await tester.runAsync(() async {
          final boundary =
              key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          final image = await boundary.toImage(pixelRatio: 3);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          final file = File('build/store_shots/$lang/$n.png')
            ..createSync(recursive: true);
          file.writeAsBytesSync(bytes!.buffer.asUint8List());
        });
      }

      Future<void> tour() async {
        await tester.tap(find.byIcon(Icons.pie_chart));
        await settle(2);
        for (final id in ['spinach', 'quinoa', 'fish']) {
          final f = find.byKey(Key('pi_$id'));
          if (f.evaluate().isNotEmpty) {
            await tester.ensureVisible(f);
            await tester.tap(f);
            await settle(1);
          }
        }
        await tester.drag(find.byType(Scrollable).first, const Offset(0, 1500));
        await settle(2);
        await shoot(); // 1 plate
        await tester.tap(find.byIcon(Icons.calendar_month));
        await shoot(); // 2 plans
        await tester.tap(find.byKey(const Key('shop1')));
        await shoot(); // 3 shopping
        tester.state<NavigatorState>(find.byType(Navigator).first).pop();
        await settle(2);
        await tester.tap(find.byIcon(Icons.bar_chart));
        await shoot(); // 4 gi
        await tester.tap(find.byIcon(Icons.monitor_weight).last);
        await shoot(); // 5 log
        await tester.tap(find.byIcon(Icons.settings));
        await settle(2);
        await tester.tap(find.byKey(const Key('open_guide')));
        await shoot(); // 6 guide
        tester.state<NavigatorState>(find.byType(Navigator).first).pop();
        await settle(2);
      }

      await tour();
      await tester.tap(find.byIcon(Icons.settings));
      await settle(2);
      await tester.tap(find.text(S.t('language')));
      await settle(2);
      expect(S.lang, 'ar');
      lang = 'ar';
      n = 0;
      await tour();
    },
  );
}
