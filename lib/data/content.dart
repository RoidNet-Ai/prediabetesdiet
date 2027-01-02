/// The content the app ships, read once from its assets.
///
/// Everything a reader sees on the plate, in the plan, in the index and in the
/// guide comes from these files. No number on a screen is typed into a widget:
/// the tests compare the assets against the promises the app makes.
library;

import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;


class FoodItem {
  const FoodItem({
    required this.id,
    required this.en,
    required this.ar,
    required this.section,
    this.gi,
    this.giRef,
  });

  final String id;
  final String en;
  final String ar;

  /// veg, carb or pro: which part of the plate it fills.
  final String section;

  /// Glycemic index where one is published for the food, else null. A plan
  /// food carries a reference into the index table instead of a copy of the
  /// number, so one value cannot drift into two.
  final int? gi;

  /// The index-table id this food's carbohydrate is measured by, if any.
  final String? giRef;

  String name(bool arabic) => arabic ? ar : en;

  FoodItem withGi(int? value) => FoodItem(
        id: id,
        en: en,
        ar: ar,
        section: section,
        gi: value,
        giRef: giRef,
      );

  factory FoodItem.fromJson(Map<String, dynamic> m) {
    final raw = m['gi'];
    return FoodItem(
      id: m['id'] as String,
      en: m['en'] as String,
      ar: m['ar'] as String,
      section: m['sec'] as String,
      gi: raw is num ? raw.toInt() : null,
      giRef: raw is String ? raw : null,
    );
  }
}

class MealDay {
  const MealDay({
    required this.day,
    required this.breakfast,
    required this.lunch,
    required this.dinner,
  });

  final int day;

  /// Each meal is a map of section (veg, carb, pro) to food ids.
  final Map<String, List<String>> breakfast;
  final Map<String, List<String>> lunch;
  final Map<String, List<String>> dinner;

  Map<String, List<String>> meal(String key) => switch (key) {
        'b' => breakfast,
        'l' => lunch,
        _ => dinner,
      };

  /// The plan file writes the three parts as v, c and p. They are renamed once,
  /// here, so no screen has to know the file's shorthand.
  static const Map<String, String> _longNames = {
    'v': 'veg',
    'c': 'carb',
    'p': 'pro',
    'veg': 'veg',
    'carb': 'carb',
    'pro': 'pro',
  };

  static Map<String, List<String>> _sections(dynamic raw) {
    final map = <String, List<String>>{};
    if (raw is Map) {
      for (final entry in raw.entries) {
        final list = entry.value;
        final name = _longNames['${entry.key}'];
        if (list is List && name != null) {
          map[name] = [for (final id in list) '$id'];
        }
      }
    }
    return map;
  }

  factory MealDay.fromJson(Map<String, dynamic> m) => MealDay(
        day: (m['day'] as num).toInt(),
        breakfast: _sections(m['b']),
        lunch: _sections(m['l']),
        dinner: _sections(m['d']),
      );
}

class GiFood {
  const GiFood({
    required this.id,
    required this.en,
    required this.ar,
    required this.gi,
    required this.serving,
    required this.unit,
    required this.load,
  });

  final String id;
  final String en;
  final String ar;
  final int gi;
  final num serving;
  final String unit;

  /// Glycemic load for the stated serving. Published beside the index because
  /// the index alone ranks a food by how fast its carbohydrate arrives, not by
  /// how much of it arrives.
  final num load;

  String name(bool arabic) => arabic ? ar : en;

  /// low, medium or high: the bands Harvard Health publishes (55 or less, 56
  /// to 69, 70 or more).
  String get band => gi <= 55 ? 'low' : (gi <= 69 ? 'medium' : 'high');

  factory GiFood.fromJson(Map<String, dynamic> m) => GiFood(
        id: m['id'] as String,
        en: m['en'] as String,
        ar: m['ar'] as String,
        gi: (m['gi'] as num).toInt(),
        serving: m['srv'] as num,
        unit: m['u'] as String,
        load: m['gl'] as num,
      );
}

class GuideSection {
  const GuideSection({
    required this.id,
    required this.source,
    required this.titleEn,
    required this.titleAr,
    required this.bodyEn,
    required this.bodyAr,
  });

  final String id;

  /// Key into [Content.sources]: the page the section's facts come from.
  final String source;
  final String titleEn;
  final String titleAr;
  final String bodyEn;
  final String bodyAr;

  String title(bool arabic) => arabic ? titleAr : titleEn;
  String body(bool arabic) => arabic ? bodyAr : bodyEn;

  factory GuideSection.fromJson(Map<String, dynamic> m) {
    final title = (m['title'] as Map).cast<String, dynamic>();
    final body = (m['body'] as Map).cast<String, dynamic>();
    return GuideSection(
      id: m['id'] as String,
      source: m['src'] as String,
      titleEn: title['en'] as String,
      titleAr: title['ar'] as String,
      bodyEn: body['en'] as String,
      bodyAr: body['ar'] as String,
    );
  }
}

class SourceRef {
  const SourceRef({required this.title, required this.url});
  final String title;
  final String url;

  factory SourceRef.fromJson(Map<String, dynamic> m) =>
      SourceRef(title: m['title'] as String, url: m['url'] as String);
}

class Content {
  const Content({
    required this.foods,
    required this.days,
    required this.gi,
    required this.guide,
    required this.sources,
  });

  final List<FoodItem> foods;
  final List<MealDay> days;
  final List<GiFood> gi;
  final List<GuideSection> guide;
  final Map<String, SourceRef> sources;

  static Future<Content> load() async {
    final foods = jsonDecode(await rootBundle.loadString('assets/data/plan.json'));
    final gi = jsonDecode(await rootBundle.loadString('assets/data/gi.json'));
    final guide = jsonDecode(await rootBundle.loadString('assets/data/guide.json'));
    final sources = jsonDecode(await rootBundle.loadString('assets/data/sources.json'));

    final foodList = [
      for (final row in (foods['items'] as List))
        FoodItem.fromJson((row as Map).cast<String, dynamic>()),
    ];
    final dayList = [
      for (final row in (foods['days'] as List))
        MealDay.fromJson((row as Map).cast<String, dynamic>()),
    ];
    final giList = [
      for (final row in (gi as List))
        GiFood.fromJson((row as Map).cast<String, dynamic>()),
    ];
    final byId = {for (final g in giList) g.id: g};
    final resolved = [
      for (final food in foodList)
        food.withGi(
          food.gi ?? (food.giRef == null ? null : byId[food.giRef]?.gi),
        ),
    ];
    return Content(
      foods: resolved,
      days: dayList,
      gi: giList,
      guide: [
        for (final row in (guide as List))
          GuideSection.fromJson((row as Map).cast<String, dynamic>()),
      ],
      sources: {
        for (final entry in (sources as Map).entries)
          '${entry.key}': SourceRef.fromJson(
            (entry.value as Map).cast<String, dynamic>(),
          ),
      },
    );
  }

  FoodItem? food(String id) {
    for (final f in foods) {
      if (f.id == id) return f;
    }
    return null;
  }

  List<FoodItem> bySection(String section) =>
      [for (final f in foods) if (f.section == section) f];

  List<FoodItem> sectionOf(Map<String, List<String>> meal, String section) => [
        for (final id in meal[section] ?? const <String>[])
          if (food(id) != null) food(id)!,
      ];

  /// Every food the 28 days use, once each: the shopping list is derived from
  /// the plan, never typed beside it.
  List<FoodItem> planFoods(Iterable<int> days) {
    final seen = <String>{};
    final out = <FoodItem>[];
    for (final day in days) {
      for (final d in this.days) {
        if (d.day != day) continue;
        for (final meal in [d.breakfast, d.lunch, d.dinner]) {
          for (final ids in meal.values) {
            for (final id in ids) {
              if (seen.add(id) && food(id) != null) out.add(food(id)!);
            }
          }
        }
      }
    }
    return out;
  }
}
