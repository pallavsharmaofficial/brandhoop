import 'package:flutter/material.dart';

import '../../l10n/l10n.dart';
import '../../widgets/common.dart';
import 'sales_tips.dart';

/// Every tip, grouped by what the owner is trying to do.
class PlaybookScreen extends StatelessWidget {
  const PlaybookScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final bool hi = context.isHindi;
    return Scaffold(
      appBar: AppBar(title: Text(hi ? 'सेल्स प्लेबुक' : 'Sales playbook')),
      body: MaxWidth(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: <Widget>[
            for (final TipTopic t in TipTopic.values)
              Card(
                child: ExpansionTile(
                  initiallyExpanded: t == TipTopic.sales,
                  title: Text(hi ? SalesTips.topics[t]!.hi : SalesTips.topics[t]!.en, style: const TextStyle(fontWeight: FontWeight.w900)),
                  subtitle: Text(hi ? '${SalesTips.byTopic(t).length} टिप्स' : '${SalesTips.byTopic(t).length} tips'),
                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  children: <Widget>[
                    for (final Tip tip in SalesTips.byTopic(t))
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            const Padding(padding: EdgeInsets.only(top: 3, right: 8), child: Icon(Icons.check_circle_outline, size: 18)),
                            Expanded(child: Text(tip.text(hi), style: const TextStyle(height: 1.4))),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
