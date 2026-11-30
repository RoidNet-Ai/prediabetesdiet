import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:prediabetesdiet/core/data.dart';
import 'package:prediabetesdiet/core/store.dart';

void main() {
  final gi = Data.parseGi(File('assets/pre/gi.json').readAsStringSync());
  final plan = Data.parsePlan(File('assets/pre/plan.json').readAsStringSync());
  final guide = Data.parseSections(File('assets/pre/guide.json').readAsStringSync());

  test('GI bands', () {
    expect(GiFood.bandOf(55), GiBand.low);
    expect(GiFood.bandOf(56), GiBand.medium);
    expect(GiFood.bandOf(69), GiBand.medium);
    expect(GiFood.bandOf(70), GiBand.high);
    expect(gi.length, 80);
    expect(gi.every((f) => f.gi > 0 && f.gi < 120 && f.ar.isNotEmpty), isTrue);
  });

  test('plan: 28 days, low-GI carbs, lunch differs from dinner', () {
    expect(plan.days.length, 28);
    for (final d in plan.days) {
      for (final m in d.meals) {
        expect(m.veg, isNotEmpty);
        for (final c in m.carb) {
          expect(plan.item(c).sec, 'carb');
          final g = plan.item(c).gi;
          if (g != null) expect(gi.firstWhere((f) => f.id == g).gi <= 55, isTrue, reason: c);
        }
        expect(m.pro.every((p) => plan.item(p).sec == 'pro'), isTrue);
      }
      expect(d.l.pro, isNot(d.d.pro));
      expect(d.l.carb, isNot(d.d.carb));
    }
  });

  test('shopping counts add up', () {
    for (final w in [1, 2, 3, 4]) {
      final total = plan.shopping(w).values.fold(0, (a, b) => a + b);
      final expected = plan.days.skip((w - 1) * 7).take(7).fold(0, (a, d) => a + d.meals.fold(0, (x, m) => x + m.all.length));
      expect(total, expected);
    }
  });

  test('log validation and goal math', () {
    final n = DateTime(2026, 1, 10);
    expect(LogStore.weightOf('29', n), isNull);
    expect(LogStore.weightOf('301', n), isNull);
    expect(LogStore.weightOf('abc', n), isNull);
    expect(LogStore.weightOf('95,5', n)!.value, 95.5);
    expect(LogStore.activityOf('0', n), isNull);
    expect(LogStore.activityOf('601', n), isNull);
    expect(LogStore.activityOf('30', n)!.value, 30);
    final p = Progress(100, 94);
    expect(p.changePct, closeTo(-6, 1e-9));
    expect(p.goalLo, closeTo(5, 1e-9));
    expect(p.goalHi, closeTo(7, 1e-9));
    final all = [Entry(n, false, 40), Entry(n.subtract(const Duration(days: 3)), false, 50), Entry(n.subtract(const Duration(days: 9)), false, 99)];
    expect(LogStore.weekMinutes(all, n), 90);
    final many = List.generate(35, (i) => Entry(n, true, 90));
    expect(LogStore.visible(many, false).length, 30);
    expect(LogStore.visible(many, true).length, 35);
  });

  test('guide cites official sources', () {
    expect(guide.length, 13);
    for (final s in guide) {
      expect(s.src, isNotEmpty);
      expect(s.titles.keys, containsAll(['en', 'ar']));
      expect(s.bodies['ar']!.isNotEmpty, isTrue);
    }
  });
}
