import 'package:flutter_test/flutter_test.dart';
import 'package:prediabetesdiet/core/config/app_config.dart';
import 'package:prediabetesdiet/core/l10n.dart';
import 'package:prediabetesdiet/data/content.dart';
import 'package:prediabetesdiet/data/store.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The log the order asks for: editable, deletable, and honest about its free
/// allowance.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Content content;

  setUpAll(() async {
    content = await Content.load();
  });

  Future<AppController> controller([Map<String, Object> seed = const {}]) async {
    SharedPreferences.setMockInitialValues(seed);
    final prefs = await SharedPreferences.getInstance();
    final c = AppController(content: content, prefs: prefs);
    c.useStrings(baseStrings);
    await c.load();
    return c;
  }

  test('an entry can be added, edited and deleted', () async {
    final c = await controller();
    expect(c.entries, isEmpty);

    await c.saveEntry(LogEntry(id: 'a', date: '2027-01-02', weight: 82.4, minutes: 30));
    expect(c.entries.length, 1);
    expect(c.latestWeight!.weight, 82.4);
    expect(c.minutesThisWeek, greaterThanOrEqualTo(0));

    await c.saveEntry(LogEntry(id: 'a', date: '2027-01-02', weight: 81.9, minutes: 45));
    expect(c.entries.length, 1, reason: 'an edit must not add a second line');
    expect(c.entries.first.weight, 81.9);
    expect(c.entries.first.minutes, 45);

    await c.deleteEntry('a');
    expect(c.entries, isEmpty);
  });

  test('the change is measured from the first entry to the latest', () async {
    final c = await controller();
    await c.saveEntry(LogEntry(id: '1', date: '2027-01-01', weight: 84.0));
    await c.saveEntry(LogEntry(id: '2', date: '2027-01-05', weight: 82.0));
    expect(c.weightChange, closeTo(-2.0, 0.001));
    final band = c.targetBand!;
    expect(band.$1, closeTo(79.8, 0.001));
    expect(band.$2, closeTo(78.12, 0.001));
  });

  test('the free allowance stops a new entry and Pro or a reward lifts it', () async {
    final c = await controller();
    for (var i = 0; i < AppConfig.freeLogLimit; i++) {
      await c.saveEntry(LogEntry(id: 'e$i', date: '2027-01-${(i % 28 + 1).toString().padLeft(2, '0')}', weight: 80.0));
    }
    expect(c.entries.length, AppConfig.freeLogLimit);
    expect(c.atFreeLimit, isTrue);
    expect(await c.saveEntry(LogEntry(id: 'over', date: '2027-02-01', weight: 79.0)), isFalse);
    expect(c.entries.length, AppConfig.freeLogLimit);

    await c.addBonusEntries(AppConfig.rewardedEntries);
    expect(c.atFreeLimit, isFalse);
    expect(await c.saveEntry(LogEntry(id: 'over', date: '2027-02-01', weight: 79.0)), isTrue);
  });

  test('entries survive a reload, newest first', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final first = AppController(content: content, prefs: prefs);
    first.useStrings(baseStrings);
    await first.load();
    await first.saveEntry(LogEntry(id: 'x', date: '2027-01-01', weight: 83.0));
    await first.saveEntry(LogEntry(id: 'y', date: '2027-01-03', weight: 82.0));

    final second = AppController(content: content, prefs: prefs);
    second.useStrings(baseStrings);
    await second.load();
    expect(second.entries.map((e) => e.id).toList(), ['y', 'x']);
  });

  test('the plate is balanced only when vegetables cover half of it', () async {
    final c = await controller();
    final veg = content.bySection('veg').first.id;
    final carb = content.bySection('carb').first.id;
    final pro = content.bySection('pro').first.id;

    await c.toggleFood('veg', veg);
    await c.toggleFood('carb', carb);
    await c.toggleFood('pro', pro);
    expect(c.plateBalanced, isTrue);

    await c.toggleFood('carb', content.bySection('carb')[1].id);
    expect(c.plateBalanced, isFalse, reason: 'two carbohydrates outgrow one vegetable');
  });
}
