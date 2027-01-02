import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app.dart';
import '../core/theme.dart';
import 'widgets.dart';

/// The guide: thirteen short sections, each with the page its facts come from.
class GuidePage extends StatelessWidget {
  const GuidePage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    final s = c.strings;
    final arabic = s.isArabic;
    return Scaffold(
      appBar: AppBar(title: Text(s.t('guideTitle'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        children: [
          PageHeader(kicker: s.t('guideKicker'), title: s.t('guideTitle')),
          const SizedBox(height: 12),
          for (final section in c.content.guide)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _Section(section: section, arabic: arabic),
            ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.section, required this.arabic});

  final dynamic section;
  final bool arabic;

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    final s = c.strings;
    final theme = Theme.of(context);
    final p = Palette.of(theme.brightness);
    final source = c.content.sources[section.source];
    return SectionCard(
      title: section.title(arabic),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(section.body(arabic), style: theme.textTheme.bodyLarge),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(Icons.menu_book, size: 16, color: p.inkSoft),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '${s.t('guideSource')}: ${source?.title ?? s.t('guideOwn')}',
                  style: theme.textTheme.bodySmall,
                ),
              ),
            ],
          ),
          if (source != null && source.url.isNotEmpty)
            TextButton(
              onPressed: () => launchUrl(
                Uri.parse(source.url),
                mode: LaunchMode.externalApplication,
              ),
              child: Text(s.t('guideOpen')),
            ),
        ],
      ),
    );
  }
}
