import 'package:material_ui/material_ui.dart';

import '../../core/data.dart';
import '../../core/services/pro_service.dart';
import '../../core/store.dart';
import '../../l10n/strings.dart';
import '../paywall/paywall_page.dart';

class LogPage extends StatefulWidget {
  const LogPage({super.key});

  @override
  State<LogPage> createState() => _LogPageState();
}

class _LogPageState extends State<LogPage> {
  List<Entry> _all = [];
  bool _pro = false;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    final l = await LogStore.load();
    final p = await ProService.isPro();
    if (!mounted) return;
    setState(() {
      _all = l;
      _pro = p;
      _loaded = true;
    });
  }

  Future<void> _add(bool weight) async {
    final c = TextEditingController();
    String? err;
    final e = await showDialog<Entry>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: Text(S.t(weight ? 'addWeight' : 'addActivity')),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(key: const Key('entry_val'), controller: c, textDirection: TextDirection.ltr, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: InputDecoration(labelText: S.t(weight ? 'fKg' : 'fMin'), border: const OutlineInputBorder())),
            if (err != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(err!, style: TextStyle(color: Colors.red.shade700))),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(S.t('cancel'))),
            FilledButton(
                key: const Key('entry_save'),
                onPressed: () {
                  final v = weight ? LogStore.weightOf(c.text, DateTime.now()) : LogStore.activityOf(c.text, DateTime.now());
                  if (v == null) {
                    setD(() => err = S.t(weight ? 'errWeight' : 'errMin'));
                  } else {
                    Navigator.pop(ctx, v);
                  }
                },
                child: Text(S.t('save'))),
          ],
        ),
      ),
    );
    if (e == null) return;
    await LogStore.add(e);
    _reload();
  }

  String _n(double v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final shown = LogStore.visible(_all, _pro);
    final wk = LogStore.weekMinutes(_all, DateTime.now());
    final pr = LogStore.progress(_all);
    return Scaffold(
      appBar: AppBar(title: Text(S.t('logTitle')), actions: [
        if (_all.isNotEmpty) IconButton(tooltip: S.t('logClear'), icon: const Icon(Icons.delete_sweep), onPressed: () async { await LogStore.clear(); _reload(); }),
      ]),
      body: !_loaded
          ? const SizedBox.shrink()
          : ListView(padding: const EdgeInsets.all(12), children: [
              Row(children: [
                Expanded(child: OutlinedButton.icon(key: const Key('add_weight'), icon: const Icon(Icons.monitor_weight), label: Text(S.t('addWeight')), onPressed: () => _add(true))),
                const SizedBox(width: 8),
                Expanded(child: OutlinedButton.icon(key: const Key('add_activity'), icon: const Icon(Icons.directions_walk), label: Text(S.t('addActivity')), onPressed: () => _add(false))),
              ]),
              Card(
                margin: const EdgeInsets.only(top: 12),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(S.t('wkMin'), style: t.titleSmall),
                    Text('${_n(wk)} / ${LogStore.weeklyGoal} ${S.t('minUnit')}', key: const Key('wk_min'), style: t.headlineSmall, textDirection: TextDirection.ltr),
                    LinearProgressIndicator(value: (wk / LogStore.weeklyGoal).clamp(0.0, 1.0), minHeight: 6),
                    const SizedBox(height: 4),
                    Text(S.t('wkGoal'), style: t.bodySmall),
                  ]),
                ),
              ),
              if (pr != null)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('${S.t('startW')}: ${_n(pr.start)} ${S.t('kgUnit')}', textDirection: TextDirection.ltr),
                      Text('${S.t('nowW')}: ${_n(pr.latest)} ${S.t('kgUnit')}', textDirection: TextDirection.ltr),
                      Text('${S.t('chg')}: ${pr.changePct.toStringAsFixed(1)}%', key: const Key('chg'), style: t.titleMedium, textDirection: TextDirection.ltr),
                      const SizedBox(height: 6),
                      Text('${S.t('goalRange')} ${pr.goalLo.toStringAsFixed(1)} to ${pr.goalHi.toStringAsFixed(1)} ${S.t('kgUnit')}', key: const Key('goal'), textDirection: TextDirection.ltr),
                      Text(S.t('goalNote'), style: t.bodySmall),
                    ]),
                  ),
                ),
              if (_all.isEmpty) Padding(padding: const EdgeInsets.all(24), child: Text(S.t('logEmpty'), textAlign: TextAlign.center)),
              for (var i = 0; i < shown.length; i++)
                Card(
                  child: ListTile(
                    leading: Icon(shown[i].weight ? Icons.monitor_weight : Icons.directions_walk),
                    title: Text('${_n(shown[i].value)} ${S.t(shown[i].weight ? 'kgUnit' : 'minUnit')}', textDirection: TextDirection.ltr),
                    subtitle: Text('${S.t(shown[i].weight ? 'entryW' : 'entryA')}  |  ${Data.fmt(shown[i].date)}'),
                    trailing: IconButton(tooltip: S.t('logDelete'), icon: const Icon(Icons.delete_outline), onPressed: () async { await LogStore.removeAt(i); _reload(); }),
                  ),
                ),
              if (!_pro && _all.length > LogStore.freeLimit)
                ListTile(leading: const Icon(Icons.workspace_premium), title: Text(S.t('logFreeNote')), onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PaywallPage()))),
              Padding(padding: const EdgeInsets.all(8), child: Text(S.t('medicalNote'), style: t.bodySmall)),
            ]),
    );
  }
}
