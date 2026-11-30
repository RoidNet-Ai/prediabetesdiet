import 'package:material_ui/material_ui.dart';

import '../../core/data.dart';
import '../../l10n/strings.dart';

class PlatePage extends StatefulWidget {
  const PlatePage({super.key});

  @override
  State<PlatePage> createState() => _PlatePageState();
}

class _PlatePageState extends State<PlatePage> {
  Plan? _plan;
  final _sel = <String>{};

  @override
  void initState() {
    super.initState();
    Data.plan().then((p) {
      if (mounted) setState(() => _plan = p);
    });
  }

  Widget _zone(String sec, Color c, int flex, String title) {
    final names = [for (final i in _plan!.items) if (_sel.contains(i.id) && i.sec == sec) i.name];
    return Expanded(
      flex: flex,
      child: Container(
        color: c,
        padding: EdgeInsets.fromLTRB(8, sec == 'veg' ? 8 : 4, 8, sec == 'veg' ? 8 : 40),
        alignment: sec == 'veg' ? Alignment.center : Alignment.topCenter,
        child: FittedBox(fit: BoxFit.scaleDown, child: SizedBox(width: 100, child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(title, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
          Text(names.isEmpty ? S.t('plateEmpty') : names.join(', '), key: Key('zone_$sec'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 12)),
        ]))),
      ),
    );
  }

  Widget _chips(String sec, String title) {
    final l = [for (final i in _plan!.items) if (i.sec == sec) i];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(padding: const EdgeInsets.only(top: 12, bottom: 4), child: Text(title, style: Theme.of(context).textTheme.titleSmall)),
      Wrap(spacing: 6, runSpacing: 2, children: [
        for (final i in l)
          FilterChip(key: Key('pi_${i.id}'), label: Text(i.name), selected: _sel.contains(i.id), onSelected: (v) => setState(() => v ? _sel.add(i.id) : _sel.remove(i.id))),
      ]),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(S.t('plateTitle')), actions: [
        if (_sel.isNotEmpty) IconButton(key: const Key('plate_clear'), tooltip: S.t('plateClear'), icon: const Icon(Icons.delete_sweep), onPressed: () => setState(_sel.clear)),
      ]),
      body: _plan == null
          ? const SizedBox.shrink()
          : ListView(padding: const EdgeInsets.all(12), children: [
              Text(S.t('plateIntro'), style: t.bodySmall),
              const SizedBox(height: 10),
              Center(
                child: SizedBox(
                  width: 300,
                  height: 300,
                  child: ClipOval(
                    child: Container(
                      decoration: BoxDecoration(border: Border.all(color: Colors.grey.shade400, width: 6), shape: BoxShape.circle),
                      child: ClipOval(
                        child: Column(children: [
                          _zone('veg', Colors.green.shade100, 2, S.t('secVeg')),
                          Expanded(
                            child: Row(children: [
                              _zone('carb', Colors.amber.shade100, 1, S.t('secCarb')),
                              _zone('pro', Colors.red.shade100, 1, S.t('secPro')),
                            ]),
                          ),
                        ]),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Center(child: Text(S.t('plateWater'), style: t.bodySmall)),
              _chips('veg', S.t('secVeg')),
              _chips('carb', S.t('secCarb')),
              _chips('pro', S.t('secPro')),
              Padding(padding: const EdgeInsets.all(8), child: Text(S.t('plateNote'), style: t.bodySmall)),
              Padding(padding: const EdgeInsets.all(8), child: Text(S.t('medicalNote'), style: t.bodySmall)),
            ]),
    );
  }
}
