import 'package:material_ui/material_ui.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

import '../app.dart';
import '../core/billing.dart';
import '../core/config/app_config.dart';
import '../core/config/iap_config.dart';
import '../core/l10n.dart';
import '../core/theme.dart';
import 'artwork.dart';
import 'widgets.dart';

/// How the paywall was left. A close is what opens the launch price, so the
/// caller has to be able to tell "bought" from "closed".
enum PaywallOutcome { bought, closed }

/// The paywall, then the launch price every time it is closed without buying.
///
/// The order is the promise: the wall first, at the real standard prices; the
/// lower first year only for someone who has already said no once. A discount
/// shown before the price is a price, not an offer.
Future<void> showPaywall(BuildContext context) async {
  final outcome = await showModalBottomSheet<PaywallOutcome>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const PaywallSheet(),
  );
  if (outcome != PaywallOutcome.closed) return;
  if (!context.mounted) return;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const LaunchOfferSheet(),
  );
}

/// What a package is, in words, from its own id: the store's title can be the
/// app's name on some stores, which tells a buyer nothing about what renews.
String _periodLabel(L s, String storeIdentifier) {
  final id = storeIdentifier;
  bool has(String product) =>
      id == product || id.startsWith('$product:') || id.endsWith('.$product');
  if (has(IapConfig.launchOffer)) return s.t('perYear');
  if (has(IapConfig.yearly)) return s.t('perYear');
  if (has(IapConfig.monthly)) return s.t('perMonth');
  if (has(IapConfig.weekly)) return s.t('perWeek');
  return s.t('oneTime');
}

class PaywallSheet extends StatefulWidget {
  const PaywallSheet({super.key});

  @override
  State<PaywallSheet> createState() => _PaywallSheetState();
}

class _PaywallSheetState extends State<PaywallSheet> {
  List<Package> _packages = const [];
  bool _loading = true;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final packages = await Billing.packages();
    if (!mounted) return;
    setState(() {
      // The wall sells the standard prices. The launch price has its own sheet,
      // reached by closing this one.
      _packages = packages.where((p) => !Billing.isLaunchOffer(p)).toList();
      _loading = false;
    });
  }

  Future<void> _buy(Package package) async {
    setState(() => _busy = true);
    final ok = await Billing.purchase(package);
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) {
      Navigator.of(context).pop(PaywallOutcome.bought);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppScope.of(context).strings.t('proThanks'))),
      );
    }
  }

  Future<void> _restore() async {
    setState(() => _busy = true);
    final ok = await Billing.restore();
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) Navigator.of(context).pop(PaywallOutcome.bought);
  }

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    final s = c.strings;
    final theme = Theme.of(context);
    final p = Palette.of(theme.brightness);

    return Container(
      decoration: BoxDecoration(
        color: p.paper,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: p.line,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              HeroArt(motif: AppConfig.motif, height: 110),
              const SizedBox(height: 18),
              Text(s.t('proTitle'), style: theme.textTheme.headlineMedium),
              const SizedBox(height: 8),
              Text(s.t('proBody'), style: theme.textTheme.bodyLarge),
              const SizedBox(height: 14),
              _Benefit(text: s.t('proBenefit1')),
              _Benefit(text: s.t('proBenefit2')),
              _Benefit(text: s.t('proBenefit3')),
              const SizedBox(height: 18),
              if (_loading)
                const Center(child: CircularProgressIndicator())
              else if (_packages.isEmpty)
                if (Billing.proofPricesVisible)
                  _ProofState(
                    label: s.t('proofPricesTitle'),
                    note: s.t('proofPricesBody'),
                  )
                else
                  Text(
                    s.t('proUnavailable'),
                    style: theme.textTheme.bodyMedium,
                    textAlign: TextAlign.center,
                  )
              else
                for (final package in _packages)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _PackageButton(
                      package: package,
                      period: _periodLabel(s, package.storeProduct.identifier),
                      busy: _busy,
                      onPressed: () => _buy(package),
                    ),
                  ),
              if (_packages.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  _disclosure(s, _packages.first),
                  style: theme.textTheme.bodySmall,
                ),
              ],
              TextButton(
                onPressed: _busy ? null : _restore,
                child: Text(s.t('proRestore')),
              ),
              TextButton(
                onPressed: _busy ? null : () => Navigator.of(context).pop(PaywallOutcome.closed),
                child: Text(s.t('notNow')),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// The trial and renewal terms in plain words, with the store's own price in
  /// them. The first package with a trial is the one described, because that is
  /// the one the wall puts first; a wall of products with no trial says so.
  String _disclosure(L s, Package first) {
    for (final package in _packages) {
      final days = IapConfig.trialDaysFor(package.storeProduct.identifier);
      if (days > 0) {
        final price = package.storeProduct.priceString;
        final monthly = IapConfig.trialDaysFor(package.storeProduct.identifier) == 3;
        return s.t(
          monthly ? 'trialDisclosureMonth' : 'trialDisclosureYear',
          {'price': price},
        );
      }
    }
    return s.t('noTrial');
  }
}

class _PackageButton extends StatelessWidget {
  const _PackageButton({
    required this.package,
    required this.period,
    required this.busy,
    required this.onPressed,
  });

  final Package package;
  final String period;
  final bool busy;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = Palette.of(theme.brightness);
    final s = AppScope.of(context).strings;
    final days = IapConfig.trialDaysFor(package.storeProduct.identifier);
    return Container(
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.line),
      ),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${package.storeProduct.priceString} · $period',
                  style: theme.textTheme.titleMedium,
                ),
              ),
              if (days > 0)
                Pill(
                  text: s.t('trialDays', {'n': '$days'}),
                  tone: PillTone.accent,
                )
              else
                Pill(text: s.t('noTrial'), tone: PillTone.quiet),
            ],
          ),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: busy ? null : onPressed,
            child: Text(s.t('proCta')),
          ),
        ],
      ),
    );
  }
}

/// The launch price, shown once, to someone who has already closed the wall.
/// Every number comes from the store: the price from the offer product itself,
/// and no crossed-out figure beside it.
class LaunchOfferSheet extends StatefulWidget {
  const LaunchOfferSheet({super.key});

  @override
  State<LaunchOfferSheet> createState() => _LaunchOfferSheetState();
}

class _LaunchOfferSheetState extends State<LaunchOfferSheet> {
  Package? _offer;
  bool _loading = true;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final packages = await Billing.packages();
    if (!mounted) return;
    setState(() {
      for (final package in packages) {
        if (Billing.isLaunchOffer(package)) _offer ??= package;
      }
      _loading = false;
    });
    if (_offer == null && !Billing.proofPricesVisible && mounted) {
      Navigator.of(context).maybePop();
    }
  }

  Future<void> _buy() async {
    final offer = _offer;
    if (offer == null) return;
    setState(() => _busy = true);
    final ok = await Billing.purchase(offer);
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppScope.of(context).strings.t('proThanks'))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    final s = c.strings;
    final theme = Theme.of(context);
    final p = Palette.of(theme.brightness);
    final offer = _offer;

    return Container(
      decoration: BoxDecoration(
        color: p.paper,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: p.line,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Pill(text: s.t('offerKicker'), tone: PillTone.accent),
            ),
            const SizedBox(height: 14),
            if (_loading)
              const Center(child: CircularProgressIndicator())
            else if (offer == null && Billing.proofPricesVisible)
              _ProofState(
                label: s.t('proofPricesTitle'),
                note: s.t('proofPricesBody'),
              )
            else if (offer == null)
              const SizedBox.shrink()
            else ...[
              Text(
                offer.storeProduct.priceString,
                style: theme.textTheme.displaySmall?.copyWith(
                  color: p.accent,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                s.t('offerBody', {'price': offer.storeProduct.priceString}),
                style: theme.textTheme.bodyLarge,
              ),
              const SizedBox(height: 10),
              Text(
                s.t('trialDisclosureYear', {'price': offer.storeProduct.priceString}),
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 18),
              FilledButton(
                onPressed: _busy ? null : _buy,
                child: Text(s.t('proCta')),
              ),
            ],
            TextButton(
              onPressed: _busy ? null : () => Navigator.of(context).pop(),
              child: Text(s.t('offerDecline')),
            ),
          ],
        ),
      ),
    );
  }
}

/// A proof build with no products yet: the wall keeps its shape, carries no
/// figure, and says why.
class _ProofState extends StatelessWidget {
  const _ProofState({required this.label, required this.note});

  final String label;
  final String note;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = Palette.of(theme.brightness);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: Pill(text: label, tone: PillTone.quiet),
        ),
        const SizedBox(height: 10),
        Text(note, style: theme.textTheme.bodyMedium?.copyWith(color: p.inkSoft)),
      ],
    );
  }
}

class _Benefit extends StatelessWidget {
  const _Benefit({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = Palette.of(theme.brightness);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.check_circle, size: 20, color: p.primary),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: theme.textTheme.bodyLarge)),
        ],
      ),
    );
  }
}
