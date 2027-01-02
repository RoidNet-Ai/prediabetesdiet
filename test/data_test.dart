import 'package:flutter_test/flutter_test.dart';
import 'package:prediabetesdiet/core/config/app_config.dart';
import 'package:prediabetesdiet/data/content.dart';

/// The content promises, checked against the content itself: the counts the app
/// prints and the rule the plan claims to follow.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Content content;

  setUpAll(() async {
    content = await Content.load();
  });

  test('the plan has exactly the 28 days the app says it has', () {
    expect(content.days.length, AppConfig.planDays);
    expect([for (final d in content.days) d.day], List.generate(AppConfig.planDays, (i) => i + 1));
  });

  test('every day carries three meals, each with vegetables, carbohydrate and protein', () {
    for (final day in content.days) {
      for (final key in ['b', 'l', 'd']) {
        final meal = day.meal(key);
        for (final section in ['veg', 'carb', 'pro']) {
          expect(meal[section], isNotNull, reason: 'day ${day.day} meal $key has no $section');
          expect(meal[section]!.length, greaterThanOrEqualTo(1));
          for (final id in meal[section]!) {
            final food = content.food(id);
            expect(food, isNotNull, reason: 'day ${day.day} names an unknown food "$id"');
            expect(food!.section, section,
                reason: 'day ${day.day} puts ${food.id} (${food.section}) in $section');
          }
        }
      }
    }
  });

  test('every carbohydrate in the plan has an index of 55 or less', () {
    for (final day in content.days) {
      for (final key in ['b', 'l', 'd']) {
        for (final id in day.meal(key)['carb'] ?? const <String>[]) {
          final gi = content.food(id)!.gi;
          expect(gi, isNotNull, reason: 'day ${day.day} carbohydrate $id has no index');
          expect(gi!, lessThanOrEqualTo(55),
              reason: 'day ${day.day} meal $key uses $id at index $gi');
        }
      }
    }
  });

  test('lunch and dinner differ in their carbohydrate and protein each day', () {
    for (final day in content.days) {
      expect(day.lunch['carb'], isNot(day.dinner['carb']),
          reason: 'day ${day.day} repeats the lunch carbohydrate at dinner');
      expect(day.lunch['pro'], isNot(day.dinner['pro']),
          reason: 'day ${day.day} repeats the lunch protein at dinner');
    }
  });

  test('the index table carries 80 foods and three honest bands', () {
    expect(content.gi.length, 80);
    final bands = {for (final f in content.gi) f.band};
    expect(bands, containsAll(['low', 'medium', 'high']));
    for (final food in content.gi) {
      expect(food.gi, greaterThan(0));
      expect(food.load, greaterThanOrEqualTo(0));
      expect(food.serving, greaterThan(0));
    }
  });

  test('the guide has 13 sections and every one names a source it has', () {
    expect(content.guide.length, 13);
    for (final section in content.guide) {
      expect(content.sources.containsKey(section.source), isTrue,
          reason: 'section ${section.id} names unknown source ${section.source}');
      final source = content.sources[section.source]!;
      if (section.source != 'APP') {
        expect(source.url, startsWith('https://'),
            reason: 'section ${section.id} cites a source with no URL');
      }
      expect(section.titleEn.trim(), isNotEmpty);
      expect(section.titleAr.trim(), isNotEmpty);
      expect(section.bodyEn.trim().length, greaterThan(80),
          reason: 'section ${section.id} English body is too thin to be useful');
      expect(section.bodyAr.trim().length, greaterThan(60),
          reason: 'section ${section.id} Arabic body is too thin to be useful');
    }
  });

  test('the plate offers all three parts', () {
    for (final section in ['veg', 'carb', 'pro']) {
      expect(content.bySection(section).length, greaterThanOrEqualTo(8),
          reason: 'only a few $section foods on the plate');
    }
  });

  test('every food is named in both languages', () {
    for (final food in content.foods) {
      expect(food.en.trim(), isNotEmpty);
      expect(food.ar.trim(), isNotEmpty);
      expect(RegExp(r'[A-Za-z]').hasMatch(food.ar), isFalse,
          reason: '${food.id} Arabic name carries Latin letters: ${food.ar}');
    }
    for (final food in content.gi) {
      expect(food.en.trim(), isNotEmpty);
      expect(food.ar.trim(), isNotEmpty);
    }
  });
}
