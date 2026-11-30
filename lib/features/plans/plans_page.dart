import 'package:material_ui/material_ui.dart';

import '../../core/data.dart';
import '../../l10n/strings.dart';

class PlansPage extends StatefulWidget {
  const PlansPage({super.key});

  @override
  State<PlansPage> createState() => _PlansPageState();
}

class _PlansPageState extends State<PlansPage> {
  Plan? _plan;

  @override
  void initState() {
    super.initState();
    Data.plan().then((p) {
      if (mounted) setState(() => _plan = p);
    });
  }

  String _line(Plan p, Meal m) => [for (final id in m.all) p.item(id).name].join(' + ');

  @override
  Widget build(BuildContext context) {
    final p = _plan;
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(S.t('plansTitle')), actions: [
        IconButton(key: const Key('shop1'), tooltip: '${S.t('shopping')} 1', icon: const Icon(Icons.shopping_cart), onPressed: () => _shop(1)),
      ]),
      body: p == null
          ? const SizedBox.shrink()
          : ListView(padding: const EdgeInsets.all(12), children: [
              for (final d in p.days)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Text('${S.t('dayN')} ${d.day}', key: Key('day_${d.day}'), style: t.titleMedium),
                        const Spacer(),
                        if ((d.day - 1) % 7 == 0) Text('${S.t('weekN')} ${((d.day - 1) / 7).floor() + 1}', style: t.bodySmall),
                      ]),
                      const SizedBox(height: 4),
                      for (final e in [(S.t('breakfast'), d.b), (S.t('lunch'), d.l), (S.t('dinner'), d.d)])
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text.rich(TextSpan(children: [TextSpan(text: '${e.$1}: ', style: const TextStyle(fontWeight: FontWeight.bold)), TextSpan(text: _line(p, e.$2))])),
                        ),
                    ]),
                  ),
                ),
              Padding(padding: const EdgeInsets.all(8), child: Text(S.t('planNote'), style: t.bodySmall)),
              Padding(padding: const EdgeInsets.all(8), child: Text(S.t('medicalNote'), style: t.bodySmall)),
            ]),
    );
  }

  void _shop(int week) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => ShoppingPage(plan: _plan!)));
  }
}

class ShoppingPage extends StatefulWidget {
  const ShoppingPage({super.key, required this.plan});
  final Plan plan;

  @override
  State<ShoppingPage> createState() => _ShoppingPageState();
}

class _ShoppingPageState extends State<ShoppingPage> {
  int _week = 1;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final m = widget.plan.shopping(_week);
    Widget section(String sec, String title) {
      final l = [for (final i in widget.plan.items) if (i.sec == sec && m.containsKey(i.id)) i]..sort((a, b) => a.name.compareTo(b.name));
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(padding: const EdgeInsets.only(top: 12, bottom: 4), child: Text(title, style: t.titleSmall)),
        for (final i in l) ListTile(dense: true, key: Key('sh_${i.id}'), title: Text(i.name), trailing: Text('${m[i.id]} ${S.t('meals')}')),
      ]);
    }

    return Scaffold(
      appBar: AppBar(title: Text(S.t('shopping'))),
      body: ListView(padding: const EdgeInsets.all(12), children: [
        Wrap(spacing: 6, children: [
          for (final w in [for (var i = 1; i <= (widget.plan.days.length + 6) ~/ 7; i++) i]) ChoiceChip(key: Key('week_$w'), label: Text('${S.t('weekN')} $w'), selected: _week == w, onSelected: (_) => setState(() => _week = w)),
        ]),
        Text(S.t('shopNote'), style: t.bodySmall),
        section('veg', S.t('secVeg')),
        section('carb', S.t('secCarb')),
        section('pro', S.t('secPro')),
      ]),
    );
  }
}
