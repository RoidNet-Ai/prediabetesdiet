import 'package:material_ui/material_ui.dart';

import '../../core/data.dart';
import '../../l10n/strings.dart';

class GiPage extends StatefulWidget {
  const GiPage({super.key});

  @override
  State<GiPage> createState() => _GiPageState();
}

class _GiPageState extends State<GiPage> {
  List<GiFood> _all = [];
  GiBand? _band;
  String _q = '';

  @override
  void initState() {
    super.initState();
    Data.gi().then((v) {
      if (mounted) setState(() => _all = v);
    });
  }

  static Color _color(GiBand b) => switch (b) {
        GiBand.low => Colors.green.shade700,
        GiBand.medium => Colors.amber.shade800,
        GiBand.high => Colors.red.shade700,
      };

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final q = _q.trim().toLowerCase();
    final shown = [
      for (final f in _all)
        if ((_band == null || f.band == _band) && (q.isEmpty || f.en.toLowerCase().contains(q) || f.ar.contains(q))) f
    ];
    return Scaffold(
      appBar: AppBar(title: Text(S.t('giTitle'))),
      body: ListView(padding: const EdgeInsets.all(12), children: [
        Text(S.t('giIntro'), style: t.bodySmall),
        const SizedBox(height: 8),
        TextField(key: const Key('gi_search'), onChanged: (v) => setState(() => _q = v), decoration: InputDecoration(prefixIcon: const Icon(Icons.search), labelText: S.t('giSearch'), border: const OutlineInputBorder())),
        const SizedBox(height: 8),
        Wrap(spacing: 6, runSpacing: 4, children: [
          ChoiceChip(key: const Key('band_all'), label: Text(S.t('all')), selected: _band == null, onSelected: (_) => setState(() => _band = null)),
          ChoiceChip(key: const Key('band_low'), label: Text(S.t('giLow')), selected: _band == GiBand.low, onSelected: (_) => setState(() => _band = GiBand.low)),
          ChoiceChip(key: const Key('band_medium'), label: Text(S.t('giMed')), selected: _band == GiBand.medium, onSelected: (_) => setState(() => _band = GiBand.medium)),
          ChoiceChip(key: const Key('band_high'), label: Text(S.t('giHigh')), selected: _band == GiBand.high, onSelected: (_) => setState(() => _band = GiBand.high)),
        ]),
        const SizedBox(height: 8),
        if (shown.isEmpty) Padding(padding: const EdgeInsets.all(24), child: Text(S.t('none'), textAlign: TextAlign.center)),
        for (final f in shown)
          Card(
            child: ListTile(
              key: Key('gi_${f.id}'),
              leading: CircleAvatar(backgroundColor: _color(f.band), child: Text('${f.gi}', style: const TextStyle(color: Colors.white, fontSize: 13))),
              title: Text(f.name),
              subtitle: Text('${S.t('serving')}: ${f.srv} ${f.unit}  |  GL ${f.gl}', textDirection: TextDirection.ltr),
            ),
          ),
        Padding(padding: const EdgeInsets.all(8), child: Text('${S.t('srcLabel')}: ${S.t('src_GI')}', style: t.bodySmall)),
        Padding(padding: const EdgeInsets.all(8), child: Text(S.t('medicalNote'), style: t.bodySmall)),
      ]),
    );
  }
}
