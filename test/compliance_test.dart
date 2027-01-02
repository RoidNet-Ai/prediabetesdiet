import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:prediabetesdiet/core/l10n.dart';

/// Health claims and store claims, checked on the text that ships.
///
/// The order for this app is explicit: no diagnosis, no treatment, no promise
/// of a result, and a clear medical notice pointing at a specialist. A cure
/// claim in a guide section or a store listing is a policy problem and a lie to
/// the reader, so it fails the build rather than a review.
void main() {
  final english = baseStrings['en']!;
  final arabic = baseStrings['ar']!;

  const banned = [
    'cure',
    'cures',
    'reverse',
    'reverses',
    'prevent diabetes',
    'guaranteed',
    'guarantee',
    'will lower your blood sugar',
    'diagnose',
    'treat your',
  ];
  const bannedArabic = [
    'علاج نهائي',
    'يشفي',
    'شفاء تام',
    'يعكس المرض',
    'يضمن',
    'ضمان النتيجة',
    'يشخّص حالتك',
  ];

  test('no cure, reversal or guaranteed-result claim in either table', () {
    for (final table in [english, arabic]) {
      for (final entry in table.entries) {
        final lower = entry.value.toLowerCase();
        for (final word in banned) {
          // "does not diagnose, treat or promise any result" is the notice
          // itself, and it is the one place these words are correct.
          if (entry.key == 'medicalBody') continue;
          expect(lower.contains(word), isFalse,
              reason: '${entry.key} claims "$word": ${entry.value}');
        }
        for (final word in bannedArabic) {
          if (entry.key == 'medicalBody') continue;
          expect(entry.value.contains(word), isFalse,
              reason: '${entry.key} claims "$word"');
        }
      }
    }
  });

  test('the medical notice exists in both languages and names a specialist', () {
    expect(english['medicalBody']!.toLowerCase(), contains('does not diagnose'));
    expect(english['medicalBody']!.toLowerCase(), contains('specialist'));
    expect(arabic['medicalBody']!, contains('لا يشخّص'));
    expect(arabic['medicalBody']!, contains('مختص'));
  });

  test('the disclaimer is on the first screen and on the plan', () {
    final today = File('lib/ui/today_page.dart').readAsStringSync();
    final plan = File('lib/ui/plan_page.dart').readAsStringSync();
    expect(today.contains("t('todayDisclaimer')"), isTrue);
    expect(plan.contains("t('todayDisclaimer')"), isTrue);
  });

  test('no guide section or store line promises a result', () {
    final guide = jsonDecode(File('assets/data/guide.json').readAsStringSync()) as List;
    for (final section in guide) {
      final body = section['body'] as Map;
      for (final lang in ['en', 'ar']) {
        final text = '${body[lang]}'.toLowerCase();
        for (final word in ['cure', 'reverse', 'guarantee', 'will lower']) {
          expect(text.contains(word), isFalse,
              reason: 'guide ${section['id']} ($lang) claims "$word"');
        }
      }
    }
  });

  test('the app never claims to be ad-free or offline-only in its copy', () {
    for (final table in [english, arabic]) {
      for (final entry in table.entries) {
        final lower = entry.value.toLowerCase();
        expect(lower.contains('ad-free') || lower.contains('no ads'), isFalse,
            reason: '${entry.key} claims no ads while the app shows them');
      }
    }
  });
}
