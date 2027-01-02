import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/ads/ads_init.dart';
import 'core/billing.dart';
import 'core/l10n.dart';
import 'core/notifications.dart';
import 'data/content.dart';
import 'data/store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final content = await Content.load();
  final prefs = await SharedPreferences.getInstance();
  final controller = AppController(content: content, prefs: prefs);
  controller.useStrings(baseStrings);
  await controller.load();

  // Billing and ads both fail closed and neither blocks the first frame.
  await Billing.start();
  await AdsInit.start();
  await ReminderService.init();
  if (controller.reminder) {
    final s = controller.strings;
    await ReminderService.schedule(
      enabled: true,
      hour: controller.reminderHour,
      minute: controller.reminderMinute,
      title: s.t('reminder'),
      body: s.t('reminderBody'),
      arabic: controller.arabic,
    );
  }
  runApp(RoidApp(controller: controller));
}
