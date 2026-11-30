import 'package:material_ui/material_ui.dart';

import 'features/plate/plate_page.dart';
import 'features/plans/plans_page.dart';
import 'features/gi/gi_page.dart';
import 'features/log/log_page.dart';
import 'features/settings/settings_page.dart';
import 'l10n/strings.dart';

const kBrand = Color(0xFF00796B);
const kAccent = Color(0xFFEF6C00);

class PrediabetesApp extends StatefulWidget {
  const PrediabetesApp({super.key, this.initialLocale});

  final Locale? initialLocale;

  @override
  State<PrediabetesApp> createState() => _PrediabetesAppState();
}

class _PrediabetesAppState extends State<PrediabetesApp> {
  late Locale _locale;

  @override
  void initState() {
    super.initState();
    _locale = widget.initialLocale ?? const Locale('en');
    S.lang = _locale.languageCode;
  }

  void _cycleLanguage() {
    setState(() {
      final next = _locale.languageCode == 'ar' ? 'en' : 'ar';
      _locale = Locale(next);
      S.lang = next;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Prediabetes Diet Plate Plan',
      locale: _locale,
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: kBrand,
          secondary: kAccent,
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFF2F8F7),
        appBarTheme: const AppBarTheme(
          backgroundColor: kBrand,
          foregroundColor: Colors.white,
        ),
      ),
      home: HomeShell(onToggleLanguage: _cycleLanguage),
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.onToggleLanguage});

  final VoidCallback onToggleLanguage;

  @override
  State<HomeShell> createState() => HomeShellState();
}

class HomeShellState extends State<HomeShell> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      const PlatePage(),
      const PlansPage(),
      const GiPage(),
      const LogPage(),
      SettingsPage(onToggleLanguage: widget.onToggleLanguage),
    ];
    return Scaffold(
      body: IndexedStack(index: _tab, children: [for (final p in pages) KeyedSubtree(key: ValueKey('${S.lang}-${p.runtimeType}'), child: p)]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() {
          _tab = i;
        }),
        destinations: [
          NavigationDestination(icon: const Icon(Icons.pie_chart), label: S.t('tabPlate')),
          NavigationDestination(icon: const Icon(Icons.calendar_month), label: S.t('tabPlans')),
          NavigationDestination(icon: const Icon(Icons.bar_chart), label: S.t('tabGi')),
          NavigationDestination(icon: const Icon(Icons.monitor_weight), label: S.t('tabLog')),
          NavigationDestination(icon: const Icon(Icons.settings), label: S.t('tabMore')),
        ],
      ),
    );
  }
}
