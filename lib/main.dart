import 'package:material_ui/material_ui.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'app.dart';
import 'core/config/ad_config.dart';
import 'core/services/pro_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (AdConfig.hasBanner) {
    await MobileAds.instance.initialize();
  }
  await ProService.init();
  runApp(const PrediabetesApp());
}
