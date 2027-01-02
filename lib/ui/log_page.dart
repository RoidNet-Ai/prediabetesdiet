import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../core/ads/ad_breaks.dart';
import '../core/billing.dart';
import '../core/review_prompt.dart';
import '../core/theme.dart';
import '../data/store.dart';
import 'paywall.dart';
import 'widgets.dart';

/// The log: weigh-ins and activity minutes, every line editable and deletable.
class LogPage extends StatefulWidget {
  const LogPage({super.key, this.standalone = false});

  final bool standalone;

  @override
  State<LogPage> createState() => _LogPageState();
}

class _LogPageState extends State<LogPage> {
  Future<void> _add(BuildContext context) async {
    final c = AppScope.of(context);
    if (c.atFreeLimit) {
      await _showLimit(context);
      return;
    }
    final entry = await showDialog<LogEntry>(
      context: context,
      builder: (_) => _EntryDialog(existing: null),
    );
    if (entry == null || !context.mounted) return;
    final ok = await c.saveEntry(entry);
    if (!context.mounted) return;
    if (!ok) {
      await _showLimit(context);
      return;
    }
    // A saved entry is a value moment and a natural break.
    await AdBreaks.showInterstitial();
    await ReviewPrompt.maybeAsk();
  }

  Future<void> _edit(BuildContext context, LogEntry existing) async {
    final c = AppScope.of(context);
    final entry = await showDialog<LogEntry>(
      context: context,
      builder: (_) => _EntryDialog(existing: existing),
    );
    if (entry == null || !context.mounted) return;
    await c.saveEntry(entry);
  }

  Future<void> _delete(BuildContext context, LogEntry entry) async {
    final c = AppScope.of(context);
    final s = c.strings;
    final line = _line(s, entry);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(s.t('logDeleteTitle')),
        content: Text(s.t('logDeleteBody', {'line': line})),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(s.t('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(s.t('delete')),
          ),
        ],
      ),
    );
    if (confirmed == true) await c.deleteEntry(entry.id);
  }

  Future<void> _showLimit(BuildContext context) async {
    final c = AppScope.of(context);
    final s = c.strings;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(s.t('logLimitTitle')),
        content: Text(s.t('logLimitBody')),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(s.t('notNow')),
          ),
          TextButton(
            onPressed: () async {
              Navigator.of(context).pop();
              await showPaywall(context);
            },
            child: Text(s.t('unlockPro')),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.of(context).pop();
              await _rewarded(context);
            },
            child: Text(s.t('logRewardedWatch')),
          ),
        ],
      ),
    );
  }

  Future<void> _rewarded(BuildContext context) async {
    final c = AppScope.of(context);
    final s = c.strings;
    final earned = await AdBreaks.showRewarded();
    if (!context.mounted) return;
    if (earned) {
      await c.addBonusEntries(10);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.t('logRewardedEarned'))),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.t('logRewardedNone'))),
      );
    }
  }

  static String _line(dynamic s, LogEntry entry) {
    final parts = <String>[];
    if (entry.weight != null) {
      parts.add('${entry.weight!.toStringAsFixed(1)} ${s.t('logWeightUnit')}');
    }
    if (entry.minutes != null) {
      parts.add('${entry.minutes} ${s.t('logMinutesUnit')}');
    }
    return '${entry.date} · ${parts.join(' · ')}';
  }

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    final s = c.strings;
    final theme = Theme.of(context);
    final p = Palette.of(theme.brightness);
    final change = c.weightChange;
    final band = c.targetBand;
    final minutes = c.minutesThisWeek;

    return Scaffold(
      appBar: widget.standalone ? AppBar(title: Text(s.t('logTitle'))) : null,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
        children: [
          if (!widget.standalone)
            PageHeader(kicker: s.t('logKicker'), title: s.t('logTitle')),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Figure(
                  value: change == null
                      ? '—'
                      : '${change > 0 ? '+' : ''}${change.toStringAsFixed(1)}',
                  label: s.t('logChange'),
                  color: p.primary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Figure(
                  value: '$minutes',
                  label: s.t('logWeek'),
                  color: p.accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            band == null
                ? s.t('logTarget')
                : '${s.t('logTarget')} · ${band.$1.toStringAsFixed(1)}–${band.$2.toStringAsFixed(1)} ${s.t('logWeightUnit')}',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 6),
          Text(
            '$minutes ${s.t('logWeekGoal')}',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          if (!c.atFreeLimit)
            Pill(
              text: s.tn('entriesLeft', c.freeLeft),
              tone: c.freeLeft <= 5 ? PillTone.accent : PillTone.quiet,
            ),
          // The rewarded entry is visible before the free log runs out, not
          // after it is already full.
          if (!c.atFreeLimit && !Billing.isPro.value) ...[
            const SizedBox(height: 12),
            SectionCard(
              title: s.t('logRewardedTitle'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(s.t('logRewardedBody'), style: theme.textTheme.bodyMedium),
                  const SizedBox(height: 10),
                  OutlinedButton(
                    onPressed: () => _rewarded(context),
                    child: Text(s.t('logRewardedWatch')),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: () => _add(context),
            icon: const Icon(Icons.add, size: 20),
            label: Text(s.t('logAdd')),
          ),
          const SizedBox(height: 14),
          if (c.entries.isEmpty)
            EmptyState(title: s.t('logEmpty'), body: s.t('logKicker'))
          else
            for (final entry in c.entries)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _EntryRow(
                  entry: entry,
                  onEdit: () => _edit(context, entry),
                  onDelete: () => _delete(context, entry),
                ),
              ),
        ],
      ),
    );
  }
}

class _EntryRow extends StatelessWidget {
  const _EntryRow({required this.entry, required this.onEdit, required this.onDelete});

  final LogEntry entry;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context).strings;
    final theme = Theme.of(context);
    final p = Palette.of(theme.brightness);
    return Container(
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.line),
      ),
      padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(entry.date, style: theme.textTheme.bodySmall),
          const SizedBox(height: 4),
          Row(
            children: [
              if (entry.weight != null) ...[
                Text(
                  '${entry.weight!.toStringAsFixed(1)} ${s.t('logWeightUnit')}',
                  style: theme.textTheme.titleSmall,
                ),
                const SizedBox(width: 12),
              ],
              if (entry.minutes != null)
                Text(
                  '${entry.minutes} ${s.t('logMinutesUnit')}',
                  style: theme.textTheme.titleSmall?.copyWith(color: p.accent),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              TextButton(onPressed: onEdit, child: Text(s.t('edit'))),
              const SizedBox(width: 4),
              TextButton(
                onPressed: onDelete,
                style: TextButton.styleFrom(foregroundColor: theme.colorScheme.error),
                child: Text(s.t('delete')),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// One dialog for both adding and editing: the same fields, the same
/// validation, and an edit starts from the values that are already there.
class _EntryDialog extends StatefulWidget {
  const _EntryDialog({required this.existing});

  final LogEntry? existing;

  @override
  State<_EntryDialog> createState() => _EntryDialogState();
}

class _EntryDialogState extends State<_EntryDialog> {
  late final TextEditingController _weight =
      TextEditingController(text: widget.existing?.weight?.toString() ?? '');
  late final TextEditingController _minutes =
      TextEditingController(text: widget.existing?.minutes?.toString() ?? '');
  late DateTime _date = widget.existing?.when ?? DateTime.now();

  @override
  void dispose() {
    _weight.dispose();
    _minutes.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _date = picked);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context).strings;
    return AlertDialog(
      title: Text(widget.existing == null ? s.t('logAdd') : s.t('logEdit')),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _weight,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: const [GroupedNumberFormatter()],
              decoration: InputDecoration(
                labelText: '${s.t('logWeight')} (${s.t('logWeightUnit')})',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _minutes,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: '${s.t('logActivity')} (${s.t('logMinutesUnit')})',
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _pickDate,
              icon: const Icon(Icons.calendar_today, size: 18),
              label: Text('${s.t('logDate')}: ${_date.toIso8601String().substring(0, 10)}'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(s.t('cancel')),
        ),
        FilledButton(
          onPressed: () {
            final weight = double.tryParse(_weight.text.trim().replaceAll(',', '.'));
            final minutes = int.tryParse(_minutes.text.trim());
            if (weight == null && minutes == null) {
              Navigator.of(context).pop();
              return;
            }
            Navigator.of(context).pop(
              LogEntry(
                id: widget.existing?.id ??
                    DateTime.now().microsecondsSinceEpoch.toString(),
                date: _date.toIso8601String().substring(0, 10),
                weight: weight,
                minutes: minutes,
              ),
            );
          },
          child: Text(s.t('save')),
        ),
      ],
    );
  }
}
