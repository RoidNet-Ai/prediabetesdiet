import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../app.dart';
import '../core/ads/ad_breaks.dart';
import '../core/review_prompt.dart';
import '../core/theme.dart';
import '../data/content.dart';
import 'widgets.dart';

/// The plate builder: three parts, foods tapped into them, and the index of the
/// carbohydrate chosen. One screen, one job, no counting.
class PlatePage extends StatefulWidget {
  const PlatePage({super.key, this.standalone = false, this.visible = true});

  /// True when opened from the first screen rather than from the tab: the
  /// standalone route carries its own back button.
  final bool standalone;

  /// True while this tab is the one on screen. The tabs live in an IndexedStack,
  /// so this page is built at launch even though nobody has opened it: the
  /// first-use explanation waits for the tab instead of landing on top of the
  /// paywall, which is the first thing after onboarding.
  final bool visible;

  @override
  State<PlatePage> createState() => _PlatePageState();
}

class _PlatePageState extends State<PlatePage> {
  static const String _howKey = 'plate_how_seen';
  bool _checkedHow = false;

  @override
  void initState() {
    super.initState();
    if (widget.visible) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _maybeExplain());
    }
  }

  @override
  void didUpdateWidget(PlatePage old) {
    super.didUpdateWidget(old);
    if (widget.visible && !old.visible) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _maybeExplain());
    }
  }

  /// The plate method is explained once, on first entry, and reachable again
  /// from the header. A visitor who has never seen the rule cannot be expected
  /// to guess why half the plate is vegetables.
  Future<void> _maybeExplain() async {
    if (_checkedHow || !mounted) return;
    _checkedHow = true;
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_howKey) ?? false) return;
    await prefs.setBool(_howKey, true);
    if (!mounted) return;
    await _showHow(context);
  }

  Future<void> _showHow(BuildContext context) async {
    final s = AppScope.of(context).strings;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(s.t('plateHowTitle')),
        content: Text(s.t('plateHowBody')),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(s.t('gotIt')),
          ),
        ],
      ),
    );
  }

  Future<void> _onToggle(String section, String id) async {
    final c = AppScope.of(context);
    final wasBalanced = c.plateBalanced;
    await c.toggleFood(section, id);
    if (!mounted) return;
    // A finished plate is the natural break: the interstitial goes here, once,
    // and only when the plate has just become balanced.
    if (!wasBalanced && c.plateBalanced) {
      await AdBreaks.showInterstitial();
      await ReviewPrompt.maybeAsk();
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    final s = c.strings;
    final theme = Theme.of(context);
    final p = Palette.of(theme.brightness);
    final arabic = s.isArabic;
    final top = c.plateTopGi;
    final count = c.section('veg').length + c.section('carb').length + c.section('pro').length;

    return Scaffold(
      appBar: widget.standalone
          ? AppBar(title: Text(s.t('plateTitle')))
          : null,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
        children: [
          if (!widget.standalone)
            PageHeader(
              kicker: s.t('plateKicker'),
              title: s.t('plateTitle'),
              trailing: IconButton(
                tooltip: s.t('howItWorks'),
                icon: const Icon(Icons.help_outline),
                onPressed: () => _showHow(context),
              ),
            ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Pill(
                  text: c.plateBalanced ? s.t('plateBalanced') : s.t('plateNotBalanced'),
                  tone: c.plateBalanced ? PillTone.primary : PillTone.quiet,
                ),
              ),
              const SizedBox(width: 8),
              Pill(
                text: s.t(count == 1 ? 'plateCountOne' : 'plateCount', {'n': '$count'}),
                tone: PillTone.neutral,
              ),
            ],
          ),
          const SizedBox(height: 14),
          _PlateSection(
            title: s.t('plateVeg'),
            hint: s.t('plateHalf'),
            foods: c.content.bySection('veg'),
            section: 'veg',
            arabic: arabic,
            onTap: _onToggle,
          ),
          const SizedBox(height: 12),
          _PlateSection(
            title: s.t('plateCarb'),
            hint: s.t('plateQuarter'),
            foods: c.content.bySection('carb'),
            section: 'carb',
            arabic: arabic,
            onTap: _onToggle,
          ),
          const SizedBox(height: 12),
          _PlateSection(
            title: s.t('plateProtein'),
            hint: s.t('plateQuarter'),
            foods: c.content.bySection('pro'),
            section: 'pro',
            arabic: arabic,
            onTap: _onToggle,
          ),
          const SizedBox(height: 16),
          SectionCard(
            title: s.t('tableGi'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  top == null ? s.t('plateNoGi') : s.t('plateTopGi', {'gi': '$top'}),
                  style: theme.textTheme.titleMedium?.copyWith(color: p.primary),
                ),
                const SizedBox(height: 8),
                Text(s.t('tableNote'), style: theme.textTheme.bodySmall),
              ],
            ),
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: c.plateBalanced || count > 0 ? c.clearPlate : null,
            icon: const Icon(Icons.refresh, size: 20),
            label: Text(s.t('plateReset')),
          ),
        ],
      ),
    );
  }
}

class _PlateSection extends StatelessWidget {
  const _PlateSection({
    required this.title,
    required this.hint,
    required this.foods,
    required this.section,
    required this.arabic,
    required this.onTap,
  });

  final String title;
  final String hint;
  final List<FoodItem> foods;
  final String section;
  final bool arabic;
  final Future<void> Function(String section, String id) onTap;

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    final theme = Theme.of(context);
    final p = Palette.of(theme.brightness);
    return SectionCard(
      title: title,
      trailing: Text(hint, style: theme.textTheme.bodySmall?.copyWith(color: p.inkSoft)),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final food in foods)
            FilterChip(
              label: Text(food.name(arabic)),
              selected: c.onPlate(section, food.id),
              onSelected: (_) => onTap(section, food.id),
            ),
        ],
      ),
    );
  }
}
