import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// No ad-free or ad-removal claims in any user-facing surface:
/// string tables, paywall pages, store listings, README. Pro value is
/// framed as supporting development, never as removing ads.
void main() {
  final patterns = <RegExp>[
    RegExp(r'remove ads', caseSensitive: false),
    RegExp(r'ad[- ]free', caseSensitive: false),
    RegExp(r'without ads', caseSensitive: false),
    RegExp(r'no (banner )?ads', caseSensitive: false),
    RegExp(r'hide (the )?(banner|ads)', caseSensitive: false),
    RegExp(r'sin anuncios', caseSensitive: false),
    RegExp(r'(quitar|eliminar)( los)? anuncios', caseSensitive: false),
    RegExp('reklamsız', caseSensitive: false),
    RegExp('reklam yok', caseSensitive: false),
    RegExp('reklamları kaldır', caseSensitive: false),
    RegExp('بدون إعلانات'),
    RegExp('إزالة الإعلانات'),
    RegExp(r'tanpa iklan', caseSensitive: false),
  ];

  final targets = <File>[
    File('lib/l10n/strings.dart'),
    File('lib/features/paywall/paywall_page.dart'),
    if (File('README.md').existsSync()) File('README.md'),
  ];
  final fastlane = Directory('fastlane');
  if (fastlane.existsSync()) {
    targets.addAll(fastlane
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.txt')));
  }
  final store = Directory('store');
  if (store.existsSync()) {
    targets.addAll(store
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.txt')));
  }

  test('no ad-free claims in user-facing text', () {
    expect(targets, isNotEmpty);
    for (final f in targets) {
      if (!f.existsSync()) continue;
      final txt = f.readAsStringSync();
      for (final p in patterns) {
        expect(p.hasMatch(txt), isFalse,
            reason: '${f.path} matches "${p.pattern}"');
      }
    }
  });
}
