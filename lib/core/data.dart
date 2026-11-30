import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import '../l10n/strings.dart';

class Section {
  Section(Map<String, dynamic> m)
      : id = m['id'] as String,
        src = m['src'] as String,
        _title = (m['title'] as Map).cast<String, String>(),
        _body = (m['body'] as Map).cast<String, String>();
  final String id, src;
  final Map<String, String> _title, _body;
  String get title => _title[S.lang] ?? _title['en']!;
  String get body => _body[S.lang] ?? _body['en']!;
  Map<String, String> get titles => _title;
  Map<String, String> get bodies => _body;
}

enum GiBand { low, medium, high }

class GiFood {
  GiFood(Map<String, dynamic> m)
      : id = m['id'] as String,
        en = m['en'] as String,
        ar = m['ar'] as String,
        gi = m['gi'] as int,
        srv = m['srv'] as int,
        unit = m['u'] as String,
        gl = m['gl'] as int;
  final String id, en, ar, unit;
  final int gi, srv, gl;
  String get name => S.lang == 'ar' ? ar : en;
  GiBand get band => bandOf(gi);
  static GiBand bandOf(int gi) => gi <= 55 ? GiBand.low : (gi >= 70 ? GiBand.high : GiBand.medium);
}

class PItem {
  PItem(Map<String, dynamic> m)
      : id = m['id'] as String,
        sec = m['sec'] as String,
        gi = m['gi'] as String?,
        en = m['en'] as String,
        ar = m['ar'] as String;
  final String id, sec, en, ar;
  final String? gi;
  String get name => S.lang == 'ar' ? ar : en;
}

class Meal {
  Meal(Map<String, dynamic> m)
      : veg = (m['v'] as List).cast<String>(),
        carb = (m['c'] as List).cast<String>(),
        pro = (m['p'] as List).cast<String>();
  final List<String> veg, carb, pro;
  List<String> get all => [...veg, ...carb, ...pro];
}

class PlanDay {
  PlanDay(Map<String, dynamic> m)
      : day = m['day'] as int,
        b = Meal(m['b'] as Map<String, dynamic>),
        l = Meal(m['l'] as Map<String, dynamic>),
        d = Meal(m['d'] as Map<String, dynamic>);
  final int day;
  final Meal b, l, d;
  List<Meal> get meals => [b, l, d];
}

class Plan {
  Plan(Map<String, dynamic> m)
      : items = [for (final x in m['items'] as List) PItem(x as Map<String, dynamic>)],
        days = [for (final x in m['days'] as List) PlanDay(x as Map<String, dynamic>)];
  final List<PItem> items;
  final List<PlanDay> days;

  PItem item(String id) => items.firstWhere((i) => i.id == id);

  /// Item id -> number of meals it appears in, for week 1 or 2 (7 days each).
  Map<String, int> shopping(int week) {
    final m = <String, int>{};
    for (final d in days.skip((week - 1) * 7).take(7)) {
      for (final meal in d.meals) {
        for (final id in meal.all) {
          m[id] = (m[id] ?? 0) + 1;
        }
      }
    }
    return m;
  }
}

class Data {
  Data._();
  static List<Section> parseSections(String raw) =>
      [for (final m in jsonDecode(raw) as List) Section(m as Map<String, dynamic>)];
  static List<GiFood> parseGi(String raw) => [for (final m in jsonDecode(raw) as List) GiFood(m as Map<String, dynamic>)];
  static Plan parsePlan(String raw) => Plan(jsonDecode(raw) as Map<String, dynamic>);

  static List<Section>? _s;
  static List<GiFood>? _g;
  static Plan? _p;
  static Future<List<Section>> sections() async => _s ??= parseSections(await rootBundle.loadString('assets/pre/guide.json'));
  static Future<List<GiFood>> gi() async => _g ??= parseGi(await rootBundle.loadString('assets/pre/gi.json'));
  static Future<Plan> plan() async => _p ??= parsePlan(await rootBundle.loadString('assets/pre/plan.json'));

  static String fmt(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  static double? num(String s) => double.tryParse(s.trim().replaceAll(',', '.'));
}
