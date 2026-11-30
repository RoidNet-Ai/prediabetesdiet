import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Guards against template leftovers: the string table must carry this
/// app's name, never another app's wording, and every key must be
/// translated in every locale (no silent English fallback).
void main() {
  final src = File('lib/l10n/strings.dart').readAsStringSync();
  const expectedTitle = "Prediabetes";
  const locales = ["en", "ar"];
  const forbidden = ["cdl", "fmcsa", "forklift", "ptcb", "pharmacy", "compound interest", "typing speed", "piano sight", "braille", "lgs puan", "hajj", "umrah", "due date", "trimester", "sodium limit", "dash diet", "reflux", "gerd", "vo2", "mpg", "percentile", "reverse", "cure", "ad-free", "remove ads"];

  test("appTitle uses this app name", () {
    expect(src, contains(expectedTitle));
  });

  test('no leftover template text from other apps', () {
    final lower = src.toLowerCase();
    for (final term in forbidden) {
      expect(lower, isNot(contains(term)), reason: 'template leftover: $term');
    }
  });

  test('every key is translated in every locale', () {
    final entry = RegExp(r"'(\w+)':\s*\{([^}]*)\}");
    final pair = RegExp(r"'(\w+)':\s*'");
    final coverage = <String, Set<String>>{};
    for (final m in entry.allMatches(src)) {
      coverage[m.group(1)!] =
          pair.allMatches(m.group(2)!).map((p) => p.group(1)!).toSet();
    }
    expect(coverage, isNotEmpty);
    for (final e in coverage.entries) {
      for (final l in locales) {
        expect(e.value, contains(l), reason: '"${e.key}" missing "$l"');
      }
    }
  });
}
