import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_test/flutter_test.dart';
// Label-doubling guard — copy to test/label_doubling_test.dart in every
// RoidNet app and keep green in CI. Do not weaken it to pass; fix the app.
//
// A label and the title under it must not say the same thing, and a screen
// must not print the same count twice. Found four times on the night of
// 19-20 December 2026 in four different apps ("SETTINGS" over "Settings",
// "Week 6 · Week 6: the review"), which makes it a shape the generator
// produces rather than four separate mistakes.
//
// Why a rendering test and not a source scan: the doubling is composed at
// build time from a label and a title that each read fine on their own. The
// source of both halves is correct; only the frame shows the repeat. So this
// test draws every screen in both languages, reads the text back off the
// laid-out frame with its geometry, and fails on:
//
//   R1 one string that repeats its own opening across a separator
//      ("Week 6 · Week 6: the review", "الأسبوع 6 · الأسبوع السادس: المراجعة")
//   R2 a label directly above a title that is, or starts with, the label
//      ("SETTINGS" over "Settings")
//   R3 the same count phrase printed twice on one screen ("6 records" twice)
//
// It is language-blind on purpose: the Arabic label is often a word where the
// English one is a digit, so comparing the two languages' strings would miss
// exactly the case a person sees. It is string-blind too: no app's copy is
// named anywhere except kAllowed, which needs a reason per entry.
//
// Proof it works, from the first install: on rentledger's parent commit it
// failed with SETTINGS-over-Settings, CALCULATORS-over-Calculators, "6 records"
// twice and the Arabic equivalents; on the fix it passed. A check added green
// has not been shown to catch anything.import 'package:shared_preferences/shared_preferences.dart';

// APP WIRING (shape B: a tabbed shell whose pages can also be pumped alone).
// Every screen the app can open, in both languages, with the app's own scope
// above it so a page finds its controller and its strings.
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

const double kWidth = 390;
const double kHeight = 844;

/// Deliberate repeats, each with the reason it reads correctly. Empty today.
/// Format: `screen|rule|the repeated text`.
const List<String> kAllowed = <String>[];

String _norm(String s) {
  var t = s.toLowerCase();
  t = t.replaceAll('\u0640', '');
  t = t.replaceAll(RegExp(r'[\u064B-\u0652]'), '');
  t = t
      .replaceAll('\u0623', '\u0627')
      .replaceAll('\u0625', '\u0627')
      .replaceAll('\u0622', '\u0627')
      .replaceAll('\u0649', '\u064A')
      .replaceAll('\u0629', '\u0647');
  t = t.replaceAll(RegExp(r'[^0-9a-z\u0600-\u06FF]+'), ' ');
  return t.trim().replaceAll(RegExp(r'\s+'), ' ');
}

bool _prefixOf(String a, String b) {
  if (a.isEmpty) return false;
  if (a == b) return true;
  if (!b.startsWith(a)) return false;
  return b.length == a.length || b[a.length] == ' ';
}

class _Piece {
  _Piece(this.text, this.rect, this.size);
  final String text;
  final Rect rect;
  final double size;
}

/// Every text drawn on the screen that is on stage and inside the viewport.
List<_Piece> _visible(WidgetTester tester, {Widget? activeChild}) {
  final out = <_Piece>[];
  final view = Rect.fromLTWH(0, 0, kWidth, kHeight);
  for (final element in find.byType(Text).evaluate()) {
    final widget = element.widget as Text;
    final data = widget.data ?? widget.textSpan?.toPlainText();
    if (data == null || data.trim().isEmpty) continue;
    if (activeChild != null) {
      var inside = false;
      element.visitAncestorElements((a) {
        if (identical(a.widget, activeChild)) {
          inside = true;
          return false;
        }
        return true;
      });
      if (!inside) continue;
    }
    final box = element.renderObject;
    if (box is! RenderBox || !box.hasSize || !box.attached) continue;
    final rect = box.localToGlobal(Offset.zero) & box.size;
    if (rect.width <= 0 || rect.height <= 0) continue;
    if (!rect.overlaps(view)) continue;
    out.add(_Piece(data, rect, widget.style?.fontSize ?? 14));
  }
  return out;
}

List<String> _check(List<_Piece> pieces, String screen) {
  final problems = <String>[];
  bool allowed(String rule, String text) =>
      kAllowed.any((a) => a == '$screen|$rule|${_norm(text)}');

  // R1: one string repeating its own opening across a separator.
  for (final p in pieces) {
    for (final sep in const ['·', '•', '|', '—', '–', ' - ', ':']) {
      final at = p.text.indexOf(sep);
      if (at <= 0) continue;
      final head = _norm(p.text.substring(0, at));
      final tail = _norm(p.text.substring(at + sep.length));
      if (head.isEmpty || head.length > 24 || tail.isEmpty) continue;
      final headWords = head.split(' ');
      final tailWords = tail.split(' ');
      final repeats = _prefixOf(head, tail) ||
          (headWords.length <= 3 && tailWords.first == headWords.first);
      if (repeats && !allowed('R1', p.text)) {
        problems.add(
            'R1 $screen: "${p.text}" repeats its own opening across "$sep"');
      }
      break;
    }
  }

  // R2: a label directly above a title that is, or starts with, the label.
  // "Directly" is meant: a third line between them means the label belongs to
  // the block, not to the line under it, and comparing the two would flag a
  // kicker against a subtitle it was never sitting on.
  bool between(_Piece a, _Piece b) => pieces.any((c) =>
      !identical(c, a) &&
      !identical(c, b) &&
      c.rect.top >= a.rect.bottom - 1 &&
      c.rect.bottom <= b.rect.top + 1 &&
      c.rect.left < b.rect.right &&
      c.rect.right > b.rect.left);
  for (final a in pieces) {
    for (final b in pieces) {
      if (identical(a, b)) continue;
      final gap = b.rect.top - a.rect.bottom;
      if (gap < -1 || gap > 48) continue;
      // A label is smaller than the title it introduces. Equal sizes
      // are two list rows of the same kind ("2x daily" in the row below),
      // not a label sitting above a title.
      if (a.size >= b.size) continue;
      final overlap = (a.rect.right < b.rect.right ? a.rect.right : b.rect.right) -
          (a.rect.left > b.rect.left ? a.rect.left : b.rect.left);
      final narrow = a.rect.width < b.rect.width ? a.rect.width : b.rect.width;
      if (overlap < narrow * 0.5) continue;
      final na = _norm(a.text);
      final nb = _norm(b.text);
      if (na.length < 3 || !_prefixOf(na, nb)) continue;
      if (between(a, b)) continue;
      if (allowed('R2', a.text)) continue;
      problems.add('R2 $screen: "${a.text}" sits above "${b.text}"');
    }
  }

  // R3: the same count phrase printed twice on one screen.
  final counts = <String, int>{};
  for (final p in pieces) {
    final n = _norm(p.text);
    if (!RegExp(r'^[0-9]+ [^0-9 ]{2,}$').hasMatch(n)) continue;
    counts[n] = (counts[n] ?? 0) + 1;
  }
  counts.forEach((text, times) {
    // Exactly twice: a phrase that repeats down a list is the list's own
    // rhythm (every guide card says "6 items"), while the defect is one
    // fact printed twice in the chrome.
    if (times == 2 && !allowed('R3', text)) {
      problems.add('R3 $screen: the count "$text" is printed $times times');
    }
  });
  return problems;
}

/// Draws the active screen, reads it, scrolls one page, reads again, and stops
/// when a scroll changes nothing. Off-screen text is not laid out, so a screen
/// that is only checked at the top hides half of itself.
Future<List<String>> _sweep(WidgetTester tester, String screen,
    {Widget? activeChild}) async {
  final problems = <String>[];
  var previous = '';
  for (var step = 0; step < 12; step++) {
    final pieces = _visible(tester, activeChild: activeChild);
    problems.addAll(_check(pieces, screen));
    final signature = pieces.map((p) => p.text).join('\u0001');
    if (signature == previous) break;
    previous = signature;
    final scrollable = find.byType(Scrollable).hitTestable();
    if (scrollable.evaluate().isEmpty) break;
    await tester.drag(scrollable.first, const Offset(0, -600));
    await tester.pump(const Duration(milliseconds: 250));
    // A layout overflow raises while drawing; it is another test's business,
    // and leaving it queued aborts this walk.
    while (tester.takeException() != null) {}
  }
  return problems;
}

Widget _host(Widget page, String lang, AppController controller) {
  return AppScope(
    controller: controller,
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.build(Brightness.light, arabic: lang == 'ar'),
      locale: Locale(lang),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      builder: (context, child) => Directionality(
        textDirection: lang == 'ar' ? TextDirection.rtl : TextDirection.ltr,
        child: child ?? const SizedBox.shrink(),
      ),
      home: Material(color: const Color(0x00000000), child: page),
    ),
  );
}


/// Runs the label-doubling walk for one language. It lives in its own file and
/// is called from one test file per language: the two walks in one process left
/// the second one hanging after the first had finished, and a guard that stalls
/// CI is not a guard.
void runLabelDoubling(String lang) {
  TestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('no label repeats its title ($lang)',
      timeout: const Timeout(Duration(minutes: 4)), (tester) async {
    tester.view.physicalSize = const Size(kWidth, kHeight);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    SharedPreferences.setMockInitialValues({
      'intro_seen': true,
      'language': lang,
      // The plate's first-entry explanation is a modal: a walk that opens it is
      // walking the dialog, not the screen. It has its own test.
      'plate_how_seen': true,
    });
    final content = await Content.load();
    final prefs = await SharedPreferences.getInstance();
    final controller = AppController(content: content, prefs: prefs);
    controller.useStrings(baseStrings);
    await controller.load();

    final pages = <String, Widget Function()>{
      'today': () => const TodayPage(),
      'plate': () => const PlatePage(),
      'plan': () => const PlanPage(),
      'table': () => const TablePage(),
      'log': () => const LogPage(),
      'guide': () => const GuidePage(),
      'settings': () => const SettingsPage(),
    };

    final problems = <String>[];
    for (final entry in pages.entries) {
      await tester.pumpWidget(_host(entry.value(), lang, controller));
      await tester.pump(const Duration(milliseconds: 300));
      while (tester.takeException() != null) {}
      try {
        problems.addAll(await _sweep(tester, '$lang ${entry.key}'));
      } catch (e) {
        problems.add('page $lang ${entry.key} could not be walked: $e');
      }
    }
    // Leave nothing running: a ticker still alive at teardown fails the next
    // test in this process, and a page that keeps animating keeps one alive.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 50));
    expect(problems, isEmpty, reason: problems.join('\n'));
  });
}
