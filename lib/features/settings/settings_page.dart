import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../guide/guide_page.dart';
import '../paywall/paywall_page.dart';

import '../../core/widgets/roidnet_settings_section.dart';
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key, required this.onToggleLanguage});

  final VoidCallback onToggleLanguage;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(S.t('tabMore'))),
      body: ListView(
        children: [
          ListTile(
            leading: const Icon(Icons.language),
            title: Text(S.t('language')),
            subtitle: const Text('العربية / English'),
            onTap: onToggleLanguage,
          ),
          ListTile(
            leading: const Icon(Icons.workspace_premium),
            title: Text(S.t('getPro')),
            onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const PaywallPage())),
          ),
          ListTile(
            key: const Key('open_guide'),
            leading: const Icon(Icons.menu_book),
            title: Text(S.t('openGuide')),
            onTap: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const GuidePage())),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: Text(S.t('about')),
            subtitle: Text(S.t('aboutBody')),
          ),
          ListTile(
            leading: const Icon(Icons.menu_book),
            title: Text(S.t('sources')),
            subtitle: Text(S.t('sourcesBody')),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(S.t('medicalNote'),
                style: Theme.of(context).textTheme.bodySmall),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(S.t('privacy'),
                style: Theme.of(context).textTheme.bodySmall),
          ),
          const SizedBox(height: 12),
          RoidnetSettingsSection(skip: {}),
        ],
      ),
    );
  }
}
