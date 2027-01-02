import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../core/theme.dart';
import '../data/content.dart';
import 'native_ad_card.dart';
import 'widgets.dart';

/// The glycemic index table: 80 foods, searchable, with the load of the serving
/// beside the index.
class TablePage extends StatefulWidget {
  const TablePage({super.key});

  @override
  State<TablePage> createState() => _TablePageState();
}

class _TablePageState extends State<TablePage> {
  String _band = 'all';
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    final s = c.strings;
    final theme = Theme.of(context);
    final p = Palette.of(theme.brightness);
    final arabic = s.isArabic;

    final rows = [
      for (final food in c.content.gi)
        if ((_band == 'all' || food.band == _band) &&
            (_query.trim().isEmpty ||
                food.name(arabic).toLowerCase().contains(_query.trim().toLowerCase()) ||
                food.en.toLowerCase().contains(_query.trim().toLowerCase())))
          food,
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
      children: [
        PageHeader(kicker: s.t('tableKicker'), title: s.t('tableTitle')),
        const SizedBox(height: 12),
        TextField(
          decoration: InputDecoration(
            hintText: s.t('tableSearch'),
            prefixIcon: const Icon(Icons.search),
          ),
          onChanged: (v) => setState(() => _query = v),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final entry in [
              ('all', s.t('all')),
              ('low', s.t('tableLow')),
              ('medium', s.t('tableMedium')),
              ('high', s.t('tableHigh')),
            ])
              ChoiceChip(
                label: Text(entry.$2),
                selected: _band == entry.$1,
                onSelected: (_) => setState(() => _band = entry.$1),
              ),
          ],
        ),
        const SizedBox(height: 14),
        if (rows.isEmpty)
          EmptyState(title: s.t('tableEmpty'), body: s.t('tableSearch'))
        else ...[
          for (var i = 0; i < rows.length; i++) ...[
            _GiRow(food: rows[i], arabic: arabic),
            if (i == 5) const NativeAdCard(),
            if (i != rows.length - 1) const SizedBox(height: 8),
          ],
        ],
        const SizedBox(height: 16),
        Text(s.t('tableNote'), style: theme.textTheme.bodySmall?.copyWith(color: p.inkSoft)),
      ],
    );
  }
}

class _GiRow extends StatelessWidget {
  const _GiRow({required this.food, required this.arabic});

  final GiFood food;
  final bool arabic;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context).strings;
    final theme = Theme.of(context);
    final p = Palette.of(theme.brightness);
    final tone = switch (food.band) {
      'low' => p.primary,
      'medium' => p.accent,
      _ => theme.colorScheme.error,
    };
    return Container(
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.line),
      ),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(food.name(arabic), style: theme.textTheme.titleSmall),
                const SizedBox(height: 2),
                Text(
                  '${s.t('tableServing')}: ${food.serving} ${s.t('g')}',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${s.t('tableGi')} ${food.gi}',
                style: theme.textTheme.titleSmall?.copyWith(color: tone),
              ),
              const SizedBox(height: 2),
              Text('${s.t('tableLoad')} ${food.load}', style: theme.textTheme.bodySmall),
            ],
          ),
        ],
      ),
    );
  }
}
