import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'core/ads/ad_breaks.dart';
import 'core/ads/banner_ad_bar.dart';
import 'core/exit_guard.dart';
import 'core/l10n.dart';
import 'core/theme.dart';
import 'data/store.dart';
import 'ui/intro.dart';
import 'ui/log_page.dart';
import 'ui/paywall.dart';
import 'ui/plan_page.dart';
import 'ui/plate_page.dart';
import 'ui/settings_page.dart';
import 'ui/table_page.dart';
import 'ui/today_page.dart';

/// The controller is reachable from every screen and rebuilds its subtree when
/// a log entry, a plate or a setting changes.
class AppScope extends InheritedNotifier<AppController> {
  const AppScope({
    super.key,
    required AppController controller,
    required super.child,
  }) : super(notifier: controller);

  static AppController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope is missing above this widget');
    return scope!.notifier!;
  }
}

class RoidApp extends StatefulWidget {
  const RoidApp({super.key, required this.controller, this.onExit});

  final AppController controller;

  /// Where the double press ends. The app leaves through the platform; a test
  /// passes its own so it can watch the exit instead of ending the runner.
  final VoidCallback? onExit;

  @override
  State<RoidApp> createState() => _RoidAppState();
}

class _RoidAppState extends State<RoidApp> with WidgetsBindingObserver {
  bool _resumed = true;
  late bool _intro = !widget.controller.introSeen;
  bool _paywallAfterIntro = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final resumed = state == AppLifecycleState.resumed;
    // Named so the proof lane can tell a refused app-open from one that never
    // reached the app at all.
    debugPrint('Ads: lifecycle ${state.name}');
    if (resumed != _resumed) setState(() => _resumed = resumed);
    // The app-open placement: only a real return earns an ad, and the policy
    // decides what counts as one. Nothing here waits for the ad.
    if (resumed) {
      unawaited(AdBreaks.onResumed());
    } else if (state == AppLifecycleState.paused) {
      // Only `paused` means the app was left. Android emits `hidden` and
      // `inactive` on the way back in as well as on the way out, so marking
      // every non-resumed state as backgrounded stamped the clock microseconds
      // before the resume and the app-open placement was refused every time.
      AdBreaks.policy.noteBackgrounded();
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    return AppScope(
      controller: controller,
      child: AnimatedBuilder(
        animation: controller,
        builder: (context, _) {
          final arabic = controller.arabic;
          final chosen = controller.language == 'system' ? null : Locale(controller.resolvedLanguage);
          return TickerMode(
            enabled: _resumed,
            child: MaterialApp(
              title: arabic ? 'حمية ما قبل السكري' : 'Prediabetes Diet Plate Plan',
              debugShowCheckedModeBanner: false,
              theme: AppTheme.build(Brightness.light, arabic: arabic),
              darkTheme: AppTheme.build(Brightness.dark, arabic: arabic),
              locale: chosen,
              supportedLocales: const [Locale('en'), Locale('ar')],
              localizationsDelegates: GlobalMaterialLocalizations.delegates,
              home: _intro
                  ? IntroPages(
                      onDone: () {
                        setState(() {
                          _intro = false;
                          _paywallAfterIntro = true;
                        });
                        unawaited(controller.markIntroSeen());
                      },
                    )
                  : RootShell(
                      onExit: widget.onExit,
                      showPaywallOnStart: _paywallAfterIntro,
                    ),
            ),
          );
        },
      ),
    );
  }
}

class RootShell extends StatefulWidget {
  const RootShell({super.key, this.onExit, this.showPaywallOnStart = false});

  /// See [RoidApp.onExit].
  final VoidCallback? onExit;

  /// True only on the first run, straight after onboarding: the paywall is
  /// shown once there (owner rule), and closing it shows the launch price.
  final bool showPaywallOnStart;

  @override
  State<RootShell> createState() => _RootShellState();
}

class _RootShellState extends State<RootShell> {
  int _index = 0;

  /// The tabs, in order. Home is index 0, and the back rule depends on that.
  static const List<String> _nav = ['today', 'plate', 'plan', 'table', 'log'];

  /// The plate tab's position in [_nav], which is what tells it it is on screen.
  static const int _plateIndex = 1;

  static IconData _icon(String id, bool selected) => switch (id) {
        'today' => selected ? Icons.today : Icons.today_outlined,
        'plate' => selected ? Icons.restaurant : Icons.restaurant_outlined,
        'plan' => selected ? Icons.calendar_month : Icons.calendar_month_outlined,
        'table' => selected ? Icons.bar_chart : Icons.bar_chart_outlined,
        'log' => selected ? Icons.monitor_weight : Icons.monitor_weight_outlined,
        _ => selected ? Icons.circle : Icons.circle_outlined,
      };

  static String _label(String id, L s) => switch (id) {
        'today' => s.t('tabToday'),
        'plate' => s.t('tabPlate'),
        'plan' => s.t('tabPlan'),
        'table' => s.t('tabTable'),
        _ => s.t('tabLog'),
      };

  @override
  void initState() {
    super.initState();
    if (widget.showPaywallOnStart) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(showPaywall(context));
      });
    }
  }

  /// The two-second window belongs to the app, not to a screen: switching tabs
  /// and coming back must not count as the first press of a pair.
  final ExitGuard _exitGuard = ExitGuard(now: () => clock.now());

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    final s = c.strings;
    return PopScope(
      // A key so the guard can be found by a test and by a reader looking for
      // it: the back rule is one object, not a behaviour smeared over screens.
      key: const ValueKey('root-back-guard'),
      // The app owns the back press, so no press can leave by accident and no
      // inner page can be the thing that quits. Inner pages pop one step on
      // their own route; this only ever sees the shell.
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _onBack(s);
      },
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: IndexedStack(
            index: _index,
            children: [
              const TodayPage(),
              PlatePage(visible: _index == _plateIndex),
              const PlanPage(),
              const TablePage(),
              const LogPage(),
            ],
          ),
        ),
        bottomNavigationBar: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // The banner sits above the bar, and takes no room at all until an
            // ad fills it: a failed load collapses instead of leaving a strip.
            const BannerAdBar(),
            NavigationBar(
              selectedIndex: _index,
              onDestinationSelected: (i) => setState(() => _index = i),
              destinations: [
                for (final id in _nav)
                  NavigationDestination(
                    icon: Icon(_icon(id, false)),
                    selectedIcon: Icon(_icon(id, true)),
                    label: _label(id, s),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// One back press, decided.
  ///
  /// A press on any other tab goes home and stops there: leaving the app from a
  /// tab the user was reading is the behaviour this replaces. On home the first
  /// press warns and the second within two seconds exits; anything else would
  /// either trap the user or quit on a single stray press.
  void _onBack(L s) {
    if (_index != 0) {
      setState(() => _index = 0);
      _exitGuard.reset();
      return;
    }
    switch (_exitGuard.pressOnHome()) {
      case ExitPress.askedAgain:
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(
            content: Text(s.t('exitHint')),
            duration: const Duration(seconds: 2),
          ));
      case ExitPress.exit:
        final exit = widget.onExit;
        if (exit != null) {
          exit();
        } else {
          SystemNavigator.pop();
        }
    }
  }
}

/// Opens the settings screen from any tab.
void openSettings(BuildContext context) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => const SettingsPage()),
  );
}
