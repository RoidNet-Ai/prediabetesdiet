import 'package:material_ui/material_ui.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

import '../../core/services/pro_service.dart';
import '../../l10n/strings.dart';

class PaywallPage extends StatefulWidget {
  const PaywallPage({super.key});

  @override
  State<PaywallPage> createState() => _PaywallPageState();
}

class _PaywallPageState extends State<PaywallPage> {
  late final Future<Offering?> _offering = ProService.offering();
  bool _busy = false;

  Future<void> _buy(Package p) async {
    setState(() => _busy = true);
    final ok = await ProService.purchase(p);
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(S.t('proTitle'))),
      body: FutureBuilder<Offering?>(
        future: _offering,
        builder: (context, snap) {
          final offering = snap.data;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              ListTile(
                  leading: const Icon(Icons.favorite),
                  title: Text(S.t('proSupport'))),
              ListTile(
                  leading: const Icon(Icons.history),
                  title: Text(S.t('proFeature1'))),
              ListTile(
                  leading: const Icon(Icons.show_chart),
                  title: Text(S.t('proFeature2'))),
              const SizedBox(height: 24),
              if (snap.connectionState == ConnectionState.waiting)
                const Center(child: CircularProgressIndicator())
              else if (offering == null)
                Center(child: Text(S.t('proUnavailable')))
              else
                for (final p in offering.availablePackages)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: FilledButton(
                      onPressed: _busy ? null : () => _buy(p),
                      child: Text(
                          '${p.storeProduct.title} - ${p.storeProduct.priceString}'),
                    ),
                  ),
              TextButton(
                onPressed: _busy
                    ? null
                    : () async {
                        setState(() => _busy = true);
                        await ProService.restore();
                        if (mounted) setState(() => _busy = false);
                      },
                child: Text(S.t('paywallRestore')),
              ),
            ],
          );
        },
      ),
    );
  }
}
