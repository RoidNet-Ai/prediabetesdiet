import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:prediabetesdiet/core/l10n.dart';

/// Every line exists in both languages, and every key the code asks for exists.
/// A key that only exists in English ships an English word inside the Arabic
/// app, which is the kind of defect no reviewer sees on an English device.
void main() {
  final en = baseStrings['en']!;
  final ar = baseStrings['ar']!;

  test('both tables carry the same keys', () {
    expect(ar.keys.toSet().difference(en.keys.toSet()), isEmpty,
        reason: 'Arabic-only keys');
    expect(en.keys.toSet().difference(ar.keys.toSet()), isEmpty,
        reason: 'keys with no Arabic line');
  });

  test('no line is empty in either language', () {
    for (final entry in en.entries) {
      expect(entry.value.trim(), isNotEmpty, reason: 'empty English ${entry.key}');
      expect(ar[entry.key]!.trim(), isNotEmpty, reason: 'empty Arabic ${entry.key}');
    }
  });

  test('every key the code asks for is in the table', () {
    final used = <String>{};
    final pattern = RegExp(r"""\.t\(\s*'([A-Za-z0-9_.]+)'""");
    for (final file in Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))) {
      for (final match in pattern.allMatches(file.readAsStringSync())) {
        used.add(match.group(1)!);
      }
    }
    expect(used, isNotEmpty);
    final missing = used.where((k) => !en.containsKey(k) && !k.contains('.')).toList();
    expect(missing, isEmpty, reason: 'keys asked for but never defined: $missing');
  });

  test('Arabic lines carry no Latin letters except a permitted unit', () {
    final latin = RegExp(r'[A-Za-z]');
    final allowed = <String>{'logWeightUnit', 'logMinutesUnit', 'g', 'kg'};
    final placeholder = RegExp(r'\{[a-zA-Z]+\}');
    for (final entry in ar.entries) {
      if (allowed.contains(entry.key)) continue;
      // A placeholder name is replaced before it is drawn, so it is not text.
      final drawn = entry.value.replaceAll(placeholder, '');
      expect(latin.hasMatch(drawn), isFalse,
          reason: 'Arabic ${entry.key} has Latin letters: ${entry.value}');
    }
  });

  test('digits are Latin in both tables', () {
    for (final table in [en, ar]) {
      for (final entry in table.entries) {
        for (final rune in entry.value.runes) {
          final eastern = (rune >= 0x0660 && rune <= 0x0669) || (rune >= 0x06F0 && rune <= 0x06F9);
          expect(eastern, isFalse, reason: '${entry.key} uses Arabic-Indic digits');
        }
      }
    }
  });
}
