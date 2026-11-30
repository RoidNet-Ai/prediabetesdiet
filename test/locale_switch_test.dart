import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prediabetesdiet/core/data.dart';
import 'package:prediabetesdiet/app.dart';
import 'package:prediabetesdiet/l10n/strings.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('language switch relocalizes the app', (t) async {
    SharedPreferences.setMockInitialValues({});
    await t.runAsync(() async { await Data.sections(); });
    await t.pumpWidget(const PrediabetesApp());
    await t.pumpAndSettle();
    expect(S.lang, 'en');
    await t.tap(find.byIcon(Icons.settings));
    await t.pumpAndSettle();
    await t.tap(find.text(S.t('language')));
    await t.pumpAndSettle();
    expect(S.lang, 'ar');
    await t.tap(find.byIcon(Icons.bar_chart));
    await t.pumpAndSettle();
    expect(find.text(S.t('giTitle')), findsWidgets);
  });
}
