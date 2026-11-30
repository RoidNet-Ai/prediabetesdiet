import 'package:material_ui/material_ui.dart';

import '../../core/data.dart';
import '../../l10n/strings.dart';

class GuidePage extends StatefulWidget {
  const GuidePage({super.key});

  @override
  State<GuidePage> createState() => _GuidePageState();
}

class _GuidePageState extends State<GuidePage> {
  List<Section> _all = [];

  @override
  void initState() {
    super.initState();
    Data.sections().then((v) {
      if (mounted) setState(() => _all = v);
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(S.t('guideTitle'))),
      body: ListView(padding: const EdgeInsets.all(12), children: [
        for (final s in _all)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(s.title, key: Key('g_${s.id}'), style: t.titleMedium),
                const SizedBox(height: 6),
                Text(s.body),
                const SizedBox(height: 6),
                Text('${S.t('srcLabel')}: ${S.t('src_${s.src}')}', style: t.bodySmall),
              ]),
            ),
          ),
        Padding(padding: const EdgeInsets.all(8), child: Text(S.t('medicalNote'), style: t.bodySmall)),
      ]),
    );
  }
}
