import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../core/config/app_config.dart';
import '../core/review_prompt.dart';
import '../core/theme.dart';
import '../data/content.dart';
import 'native_ad_card.dart';
import 'widgets.dart';

/// The 28 days, one day at a time, with the shopping list derived from the
/// plan rather than typed beside it.
class PlanPage extends StatefulWidget {
  const PlanPage({super.key});

  @override
  State<PlanPage> createState() => _PlanPageState();
}

class _PlanPageState extends State<PlanPage> {
  int? _day;

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    final s = c.strings;
    final theme = Theme.of(context);
    final p = Palette.of(theme.brightness);
    final arabic = s.isArabic;
    final dayNumber = _day ?? c.currentDay;
    final day = c.day(dayNumber);
    final done = c.doneDays.length;
    final week = ((dayNumber - 1) ~/ 7) + 1;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
      children: [
        PageHeader(kicker: s.t('planKicker'), title: s.t('planTitle')),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: Pill(
                text: s.t('planDoneCount', {'n': '$done'}),
                tone: done > 0 ? PillTone.primary : PillTone.quiet,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        SectionCard(
          title: s.t('planDayLabel', {'n': '$dayNumber'}),
          trailing: c.dayDone(dayNumber)
              ? Pill(text: s.t('planDone'), tone: PillTone.primary)
              : null,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Meal(
                title: s.t('planBreakfast'),
                foods: c.content.sectionOf(day.breakfast, 'veg') +
                    c.content.sectionOf(day.breakfast, 'carb') +
                    c.content.sectionOf(day.breakfast, 'pro'),
                arabic: arabic,
              ),
              _Meal(
                title: s.t('planLunch'),
                foods: c.content.sectionOf(day.lunch, 'veg') +
                    c.content.sectionOf(day.lunch, 'carb') +
                    c.content.sectionOf(day.lunch, 'pro'),
                arabic: arabic,
              ),
              _Meal(
                title: s.t('planDinner'),
                foods: c.content.sectionOf(day.dinner, 'veg') +
                    c.content.sectionOf(day.dinner, 'carb') +
                    c.content.sectionOf(day.dinner, 'pro'),
                arabic: arabic,
              ),
              const SizedBox(height: 6),
              Text(s.t('planGiNote'), style: theme.textTheme.bodySmall),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: dayNumber > 1 ? () => setState(() => _day = dayNumber - 1) : null,
                      child: Text(s.t('planPrev')),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: dayNumber < AppConfig.planDays
                          ? () => setState(() => _day = dayNumber + 1)
                          : null,
                      child: Text(s.t('planNext')),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              FilledButton(
                onPressed: () async {
                  final wasDone = c.dayDone(dayNumber);
                  await c.toggleDay(dayNumber);
                  if (!wasDone) await ReviewPrompt.maybeAsk();
                },
                child: Text(s.t('planMarkDone')),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SectionCard(
          title: s.t('planShoppingWeek', {'n': '$week'}),
          child: _ShoppingList(
            foods: c.content.planFoods([
              for (var d = (week - 1) * 7 + 1; d <= week * 7; d++) d,
            ]),
            arabic: arabic,
          ),
        ),
        const SizedBox(height: 12),
        // The native placement: inside the list, in the app's own layout, and
        // labelled as an ad.
        const NativeAdCard(),
        const SizedBox(height: 12),
        Text(
          s.t('todayDisclaimer'),
          style: theme.textTheme.bodySmall?.copyWith(color: p.inkSoft),
        ),
      ],
    );
  }
}

class _Meal extends StatelessWidget {
  const _Meal({required this.title, required this.foods, required this.arabic});

  final String title;
  final List<FoodItem> foods;
  final bool arabic;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = Palette.of(theme.brightness);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: theme.textTheme.titleSmall?.copyWith(color: p.primary)),
          const SizedBox(height: 4),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final food in foods)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: p.cardDeep,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(food.name(arabic), style: theme.textTheme.bodyMedium),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ShoppingList extends StatelessWidget {
  const _ShoppingList({required this.foods, required this.arabic});

  final List<FoodItem> foods;
  final bool arabic;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = Palette.of(theme.brightness);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final section in ['veg', 'carb', 'pro'])
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  switch (section) {
                    'veg' => AppScope.of(context).strings.t('plateVeg'),
                    'carb' => AppScope.of(context).strings.t('plateCarb'),
                    _ => AppScope.of(context).strings.t('plateProtein'),
                  },
                  style: theme.textTheme.titleSmall?.copyWith(color: p.primary),
                ),
                const SizedBox(height: 4),
                Text(
                  [
                    for (final food in foods)
                      if (food.section == section) food.name(arabic),
                  ].join(' · '),
                  style: theme.textTheme.bodyMedium,
                ),
              ],
            ),
          ),
      ],
    );
  }
}
