// Store-art captures: the app's own widget tree drawn at phone size and written
// straight to PNG. No painted screens, nothing compared by the suite.
//
//   flutter test test/store_shots_test.dart
//
// The log is seeded through the same prefs keys the app reads, so every frame
// shows filled, believable entries: a store image with an empty state in it is
// a defect the order names explicitly.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'dart:typed_data';

import 'package:flutter/services.dart' show FontLoader, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:prediabetesdiet/app.dart';
import 'package:prediabetesdiet/core/l10n.dart';
import 'package:prediabetesdiet/core/theme.dart';
import 'package:prediabetesdiet/data/content.dart';
import 'package:prediabetesdiet/data/store.dart';
import 'package:prediabetesdiet/ui/guide_page.dart';
import 'package:prediabetesdiet/ui/log_page.dart';
import 'package:prediabetesdiet/ui/plan_page.dart';
import 'package:prediabetesdiet/ui/plate_page.dart';
import 'package:prediabetesdiet/ui/settings_page.dart';
import 'package:prediabetesdiet/ui/table_page.dart';
import 'package:prediabetesdiet/ui/today_page.dart';

String captureDir() => Platform.environment['STORE_SHOTS'] ?? 'store/frames';

/// Six weigh-ins and four walks, so the log, the change and the weekly minutes
/// all have something real to print.
const List<Map<String, Object>> _log = [
  {'id': 's1', 'date': '2026-12-06', 'w': 86.4, 'm': 25},
  {'id': 's2', 'date': '2026-12-10', 'w': 85.9, 'm': 30},
  {'id': 's3', 'date': '2026-12-15', 'w': 85.2, 'm': 40},
  {'id': 's4', 'date': '2026-12-20', 'w': 84.8, 'm': 35},
  {'id': 's5', 'date': '2026-12-26', 'w': 84.1, 'm': 45},
  {'id': 's6', 'date': '2027-01-01', 'w': 83.6, 'm': 30},
];

/// The real fonts, loaded into the test engine.
///
/// A widget test draws with a placeholder font unless the app's fonts are
/// loaded, which turns every line of text into a grey block: a store frame shot
/// that way looks like a mock-up and says nothing. The two text families come
/// from the app's own assets; the icon font comes from the Flutter SDK the test
/// is running on.
Future<void> _loadFonts() async {
  Future<void> load(String family, List<String> assets) async {
    final loader = FontLoader(family);
    for (final asset in assets) {
      loader.addFont(rootBundle.load(asset));
    }
    await loader.load();
  }

  await load('Noto Sans', [
    'assets/fonts/noto/NotoSans-Regular.ttf',
    'assets/fonts/noto/NotoSans-Bold.ttf',
  ]);
  await load('Almarai', [
    'assets/fonts/almarai/Almarai-Regular.ttf',
    'assets/fonts/almarai/Almarai-Bold.ttf',
    'assets/fonts/almarai/Almarai-ExtraBold.ttf',
  ]);
  final root = Platform.environment['FLUTTER_ROOT'];
  if (root != null) {
    final icons = File('$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
    if (icons.existsSync()) {
      final loader = FontLoader('MaterialIcons')
        ..addFont(Future.value(ByteData.view(icons.readAsBytesSync().buffer)));
      await loader.load();
    }
  }
}

Future<AppController> _boot({required bool arabic}) async {
  await _loadFonts();
  SharedPreferences.setMockInitialValues({
    'intro_seen': true,
    'plate_how_seen': true,
    'language': arabic ? 'ar' : 'en',
    'log_entries': jsonEncode(_log),
    'plan_done': jsonEncode([1, 2, 3, 4, 5, 6]),
    'plate_selection': jsonEncode({
      'veg': ['tomcuc', 'broccoli', 'spinach'],
      'carb': ['wg_bread'],
      'pro': ['eggs'],
    }),
  });
  final content = await Content.load();
  final prefs = await SharedPreferences.getInstance();
  final controller = AppController(content: content, prefs: prefs);
  controller.useStrings(baseStrings);
  await controller.load();
  return controller;
}

Future<void> _shoot(WidgetTester tester, GlobalKey key, String name) async {
  final dir = Directory(captureDir());
  if (!dir.existsSync()) dir.createSync(recursive: true);
  final path = '${captureDir()}/$name.png';
  final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 3.0);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    File(path).writeAsBytesSync(bytes!.buffer.asUint8List());
    image.dispose();
  });
}

Future<void> _pumpPage(
  WidgetTester tester,
  AppController controller,
  GlobalKey key,
  Widget page, {
  required bool arabic,
}) async {
  await tester.pumpWidget(
    RepaintBoundary(
      key: key,
      child: AppScope(
        controller: controller,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.build(Brightness.light, arabic: arabic),
          locale: Locale(arabic ? 'ar' : 'en'),
          supportedLocales: const [Locale('en'), Locale('ar')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: Scaffold(body: page),
        ),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 400));
  while (tester.takeException() != null) {}
}


/// Captures one language's frames. One file per language: two captures in one
/// process left the second hanging, the same way the label walk did.
void captureStoreShots(String lang) {
  TestWidgetsFlutterBinding.ensureInitialized();
  final arabic = lang == 'ar';
  testWidgets('store captures $lang', timeout: const Timeout(Duration(minutes: 4)),
      (tester) async {
    debugDisableShadows = false;
    addTearDown(() => debugDisableShadows = true);
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final controller = await _boot(arabic: arabic);
    final key = GlobalKey();

    final pages = <String, Widget Function()>{
      '01_today': () => const TodayPage(),
      '02_plate': () => const PlatePage(),
      '03_plan': () => const PlanPage(),
      '04_index': () => const TablePage(),
      '05_log': () => const LogPage(),
      '06_guide': () => const GuidePage(),
      '07_settings': () => const SettingsPage(),
    };
    for (final entry in pages.entries) {
      await _pumpPage(tester, controller, key, entry.value(), arabic: arabic);
      await _shoot(tester, key, '${entry.key}_$lang');
    }

    // Two scrolled views and one empty plate, so the Apple set has ten distinct
    // screens rather than the same seven twice.
    for (final entry in <String, (Widget, double)>{
      '03b_plan_shopping': (const PlanPage(), 620),
      '04b_index_list': (const TablePage(), 420),
    }.entries) {
      await _pumpPage(tester, controller, key, entry.value.$1, arabic: arabic);
      await tester.drag(find.byType(Scrollable).first, Offset(0, -entry.value.$2));
      await tester.pump(const Duration(milliseconds: 400));
      await _shoot(tester, key, '${entry.key}_$lang');
    }
    await controller.clearPlate();
    await _pumpPage(tester, controller, key, const PlatePage(), arabic: arabic);
    await _shoot(tester, key, '02b_plate_empty_$lang');
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
