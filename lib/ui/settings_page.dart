import 'dart:io';

import 'package:in_app_review/in_app_review.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app.dart';
import '../core/billing.dart';
import '../core/config/app_config.dart';
import '../core/notifications.dart';
import '../core/theme.dart';
import 'paywall.dart';
import 'widgets.dart';

/// Settings: the language, the one reminder, Pro, the medical notice and the
/// way to reach a person. Nothing else lives here.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    final s = c.strings;
    final theme = Theme.of(context);
    final p = Palette.of(theme.brightness);
    final arabic = s.isArabic;

    return Scaffold(
      appBar: AppBar(title: Text(s.t('tabSettings'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        children: [
          SectionCard(
            title: s.t('language'),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final entry in [
                  ('system', s.t('languageSystem')),
                  ('en', 'English'),
                  ('ar', 'العربية'),
                ])
                  ChoiceChip(
                    label: Text(entry.$2),
                    selected: c.language == entry.$1,
                    onSelected: (_) async {
                      await c.setLanguage(entry.$1);
                      // The reminder text is written in the language of the
                      // moment, so a language change rewrites the scheduled one.
                      if (c.reminder) {
                        await ReminderService.schedule(
                          enabled: true,
                          hour: c.reminderHour,
                          minute: c.reminderMinute,
                          title: c.strings.t('reminder'),
                          body: c.strings.t('reminderBody'),
                          arabic: c.arabic,
                        );
                      }
                    },
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SectionCard(
            title: s.t('reminder'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(s.t('reminderBody'), style: theme.textTheme.bodyMedium),
                const SizedBox(height: 6),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(s.t('reminder')),
                  value: c.reminder,
                  onChanged: (on) async {
                    if (on) {
                      final granted = await ReminderService.requestPermission();
                      if (!context.mounted) return;
                      if (!granted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(s.t('reminderDenied'))),
                        );
                        return;
                      }
                    }
                    await c.setReminder(on: on);
                    if (!context.mounted) return;
                    await ReminderService.schedule(
                      enabled: on,
                      hour: c.reminderHour,
                      minute: c.reminderMinute,
                      title: s.t('reminder'),
                      body: s.t('reminderBody'),
                      arabic: arabic,
                    );
                  },
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  enabled: c.reminder,
                  title: Text(s.t('reminderTime')),
                  trailing: Text(
                    '${c.reminderHour.toString().padLeft(2, '0')}:${c.reminderMinute.toString().padLeft(2, '0')}',
                    style: theme.textTheme.titleMedium,
                  ),
                  onTap: () async {
                    final picked = await showTimePicker(
                      context: context,
                      initialTime: TimeOfDay(hour: c.reminderHour, minute: c.reminderMinute),
                    );
                    if (picked == null) return;
                    await c.setReminder(on: true, hour: picked.hour, minute: picked.minute);
                    await ReminderService.schedule(
                      enabled: true,
                      hour: picked.hour,
                      minute: picked.minute,
                      title: s.t('reminder'),
                      body: s.t('reminderBody'),
                      arabic: arabic,
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SectionCard(
            title: s.t('proTitle'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  Billing.isPro.value ? s.t('proActive') : s.t('proBody'),
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: Billing.isPro.value ? null : () => showPaywall(context),
                  child: Text(Billing.isPro.value ? s.t('proActive') : s.t('unlockPro')),
                ),
                TextButton(
                  onPressed: () => Billing.restore(),
                  child: Text(s.t('restorePurchases')),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SectionCard(
            title: s.t('dataTitle'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(s.t('clearDataBody'), style: theme.textTheme.bodyMedium),
                const SizedBox(height: 10),
                OutlinedButton(
                  onPressed: () async {
                    for (final entry in [...c.entries]) {
                      await c.deleteEntry(entry.id);
                    }
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(s.t('clearDone'))),
                    );
                  },
                  child: Text(s.t('clearData')),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SectionCard(
            title: s.t('medicalTitle'),
            child: Text(
              s.t('medicalBody'),
              style: theme.textTheme.bodyMedium?.copyWith(color: p.inkSoft),
            ),
          ),
          const SizedBox(height: 12),
          SectionCard(
            title: s.t('privacyTitle'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.t('privacyBody'), style: theme.textTheme.bodyMedium),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => _open(AppConfig.privacyPolicyUrl),
                  child: Text(s.t('privacyTitle')),
                ),
                TextButton(
                  onPressed: () => _open(AppConfig.termsOfUseUrl),
                  child: Text(s.t('termsTitle')),
                ),
                TextButton(
                  onPressed: () => _open(AppConfig.ourAppsUrl),
                  child: Text(s.t('ourApps')),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SectionCard(
            title: s.t('contactTitle'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (arabic)
                  FilledButton(
                    onPressed: () => _open(AppConfig.whatsappUrl),
                    child: Text(s.t('contactWhatsapp')),
                  )
                else
                  FilledButton(
                    onPressed: () => _open(AppConfig.supportEmailUrl),
                    child: Text(s.t('contactEmail')),
                  ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () => _rate(context),
                  child: Text(s.t('rateApp')),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SectionCard(
            title: s.t('aboutTitle'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const FactRow(label: 'Version', value: '1.0.0+2'),
                FactRow(label: s.t('packageLabel'), value: AppConfig.packageName),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => _open(AppConfig.roidnetUrl),
                  child: Text(AppConfig.developerName),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _open(String url) async {
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  }

  /// Every press responds: the in-app sheet if it opens, and the store page
  /// otherwise, never a button that does nothing on the second press.
  Future<void> _rate(BuildContext context) async {
    try {
      final review = InAppReview.instance;
      if (await review.isAvailable().timeout(const Duration(seconds: 3))) {
        await review.requestReview().timeout(const Duration(seconds: 3));
        return;
      }
    } catch (_) {}
    await _open(Platform.isAndroid
        ? AppConfig.playStoreUrl
        : 'https://apps.apple.com/app/id0');
  }
}
