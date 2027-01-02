import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../core/config/app_config.dart';
import '../core/theme.dart';
import '../data/store.dart';
import 'artwork.dart';
import 'guide_page.dart';
import 'log_page.dart';
import 'plate_page.dart';
import 'widgets.dart';

/// The first screen: what today looks like, in the order a person acts on it.
class TodayPage extends StatelessWidget {
  const TodayPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    final s = c.strings;
    final theme = Theme.of(context);
    final p = Palette.of(theme.brightness);
    final day = c.day(c.currentDay);
    final latest = c.latestWeight;
    final change = c.weightChange;
    final minutes = c.minutesThisWeek;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
      children: [
        PageHeader(
          kicker: s.t('todayKicker'),
          title: s.t('todayTitle'),
          trailing: IconButton(
            tooltip: s.t('tabSettings'),
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => openSettings(context),
          ),
        ),
        const SizedBox(height: 16),
        HeroArt(motif: AppConfig.motif, height: 150),
        const SizedBox(height: 16),
        SectionCard(
          title: s.t('todayPlan'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                s.t('todayPlanBody', {'n': '${day.day}'}),
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 12),
              _MealLine(label: s.t('planBreakfast'), foods: _names(c, day.breakfast, s.isArabic)),
              _MealLine(label: s.t('planLunch'), foods: _names(c, day.lunch, s.isArabic)),
              _MealLine(label: s.t('planDinner'), foods: _names(c, day.dinner, s.isArabic)),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SectionCard(
          title: s.t('todayPlate'),
          trailing: Pill(
            text: c.plateBalanced ? s.t('plateBalanced') : s.t('plateNotBalanced'),
            tone: c.plateBalanced ? PillTone.primary : PillTone.quiet,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(s.t('todayPlateBody'), style: theme.textTheme.bodyMedium),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const PlatePage(standalone: true)),
                ),
                child: Text(s.t('plateTitle')),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SectionCard(
          title: s.t('todayLog'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (latest == null)
                Text(s.t('todayNoWeight'), style: theme.textTheme.bodyMedium)
              else
                Row(
                  children: [
                    Expanded(
                      child: Figure(
                        value: '${latest.weight!.toStringAsFixed(1)}',
                        label: s.t('todayWeight'),
                      ),
                    ),
                    Expanded(
                      child: Figure(
                        value: change == null
                            ? '—'
                            : '${change > 0 ? '+' : ''}${change.toStringAsFixed(1)}',
                        label: s.t('todayChange'),
                      ),
                    ),
                    Expanded(
                      child: Figure(
                        value: minutes.toString(),
                        label: s.t('todayMinutes'),
                      ),
                    ),
                  ],
                ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const LogPage(standalone: true)),
                ),
                child: Text(s.t('logTitle')),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SectionCard(
          title: s.t('todayGuide'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(s.t('todayGuideBody'), style: theme.textTheme.bodyMedium),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const GuidePage()),
                ),
                child: Text(s.t('guideOpen')),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Text(
          s.t('todayDisclaimer'),
          style: theme.textTheme.bodySmall?.copyWith(color: p.inkSoft),
        ),
      ],
    );
  }

  static String _names(AppController c, Map<String, List<String>> meal, bool arabic) {
    final out = <String>[];
    for (final section in ['veg', 'carb', 'pro']) {
      for (final food in c.content.sectionOf(meal, section)) {
        out.add(food.name(arabic));
      }
    }
    return out.join(' · ');
  }
}

class _MealLine extends StatelessWidget {
  const _MealLine({required this.label, required this.foods});

  final String label;
  final String foods;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = Palette.of(theme.brightness);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: theme.textTheme.titleSmall?.copyWith(color: p.primary)),
          const SizedBox(height: 2),
          Text(foods, style: theme.textTheme.bodyMedium),
        ],
      ),
    );
  }
}
