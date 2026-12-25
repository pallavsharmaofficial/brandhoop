import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../app/theme.dart';
import '../../l10n/l10n.dart';
import '../../services/shop_inbox.dart';
import '../../util/launch.dart';
import '../../widgets/common.dart';

/// Every order and enquiry customers sent from the app, newest first.
class OwnerInboxScreen extends StatefulWidget {
  const OwnerInboxScreen({super.key});

  @override
  State<OwnerInboxScreen> createState() => _OwnerInboxScreenState();
}

class _OwnerInboxScreenState extends State<OwnerInboxScreen> {
  EnquiryKind? _filter;
  bool _hideDone = true;

  static const Map<EnquiryKind, ({String hi, String en, IconData icon})> _kinds = <EnquiryKind, ({String hi, String en, IconData icon})>{
    EnquiryKind.order: (hi: 'ऑर्डर', en: 'Order', icon: Icons.shopping_bag_outlined),
    EnquiryKind.repair: (hi: 'रिपेयर', en: 'Repair', icon: Icons.build_outlined),
    EnquiryKind.exchange: (hi: 'एक्सचेंज', en: 'Exchange', icon: Icons.swap_horiz),
    EnquiryKind.service: (hi: 'सर्विस', en: 'Service', icon: Icons.miscellaneous_services_outlined),
    EnquiryKind.product: (hi: 'फ़ोन पूछताछ', en: 'Phone enquiry', icon: Icons.smartphone_outlined),
    EnquiryKind.other: (hi: 'दूसरा', en: 'Other', icon: Icons.chat_bubble_outline),
  };

  @override
  Widget build(BuildContext context) {
    final bool hi = context.isHindi;
    return Scaffold(
      appBar: AppBar(title: Text(hi ? 'ऑर्डर और पूछताछ' : 'Orders and enquiries')),
      body: MaxWidth(
        child: StreamBuilder<List<Enquiry>>(
          stream: ShopInbox.instance.watch(),
          builder: (BuildContext context, AsyncSnapshot<List<Enquiry>> snap) {
            if (snap.hasError) {
              return Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(hi ? 'इनबॉक्स नहीं खुला। लॉगिन और इंटरनेट देखो।' : 'Could not open the inbox. Check sign-in and internet.', textAlign: TextAlign.center)));
            }
            if (!snap.hasData) return const Center(child: CircularProgressIndicator());
            final List<Enquiry> all = snap.data!;
            final List<Enquiry> shown = all.where((Enquiry e) => (_filter == null || e.kind == _filter) && (!_hideDone || e.status != 'done')).toList();
            return Column(
              children: <Widget>[
                SizedBox(
                  height: 52,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    children: <Widget>[
                      Padding(padding: const EdgeInsets.only(right: 6), child: ChoiceChip(label: Text(hi ? 'सब' : 'All'), selected: _filter == null, onSelected: (_) => setState(() => _filter = null))),
                      for (final EnquiryKind k in EnquiryKind.values)
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(label: Text(hi ? _kinds[k]!.hi : _kinds[k]!.en), selected: _filter == k, onSelected: (_) => setState(() => _filter = _filter == k ? null : k)),
                        ),
                    ],
                  ),
                ),
                SwitchListTile(dense: true, title: Text(hi ? 'पूरे हो चुके छिपाओ' : 'Hide finished'), value: _hideDone, onChanged: (bool v) => setState(() => _hideDone = v)),
                Expanded(
                  child: shown.isEmpty
                      ? Center(child: Text(hi ? 'अभी कुछ नहीं है।' : 'Nothing here yet.'))
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
                          itemCount: shown.length,
                          itemBuilder: (BuildContext context, int i) => _EnquiryCard(e: shown[i], kinds: _kinds),
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _EnquiryCard extends StatelessWidget {
  const _EnquiryCard({required this.e, required this.kinds});

  final Enquiry e;
  final Map<EnquiryKind, ({String hi, String en, IconData icon})> kinds;

  @override
  Widget build(BuildContext context) {
    final bool hi = context.isHindi;
    final ({String hi, String en, IconData icon}) k = kinds[e.kind]!;
    final String when = e.createdAt == null ? '' : DateFormat('d MMM, h:mm a', hi ? 'hi' : 'en_IN').format(e.createdAt!.toLocal());
    final Color accent = e.isNew ? BrandColors.saffron : Theme.of(context).colorScheme.outline;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: BorderSide(color: accent, width: e.isNew ? 1.6 : 0.6)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(children: <Widget>[
              Icon(k.icon, size: 18, color: BrandColors.indigo),
              const SizedBox(width: 6),
              Text(hi ? k.hi : k.en, style: const TextStyle(fontWeight: FontWeight.w900)),
              if (e.isNew) ...<Widget>[const SizedBox(width: 8), Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2), decoration: BoxDecoration(color: BrandColors.saffron, borderRadius: BorderRadius.circular(8)), child: Text(hi ? 'नया' : 'NEW', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w900)))],
              const Spacer(),
              Text(when, style: Theme.of(context).textTheme.bodySmall),
            ]),
            const SizedBox(height: 8),
            SelectableText(e.text, style: const TextStyle(height: 1.4)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: <Widget>[
                if (e.isNew) OutlinedButton.icon(onPressed: () => ShopInbox.instance.setStatus(e.id, 'seen'), icon: const Icon(Icons.visibility_outlined, size: 16), label: Text(hi ? 'देख लिया' : 'Seen')),
                if (e.status != 'done') FilledButton.icon(onPressed: () => ShopInbox.instance.setStatus(e.id, 'done'), icon: const Icon(Icons.check, size: 16), label: Text(hi ? 'पूरा हुआ' : 'Done')),
                if (e.status == 'done') OutlinedButton(onPressed: () => ShopInbox.instance.setStatus(e.id, 'seen'), child: Text(hi ? 'फिर खोलो' : 'Reopen')),
                IconButton(
                  tooltip: hi ? 'हटाओ' : 'Delete',
                  onPressed: () async {
                    final bool ok = await showDialog<bool>(
                          context: context,
                          builder: (BuildContext ctx) => AlertDialog(
                            title: Text(hi ? 'यह संदेश हटाएँ?' : 'Delete this message?'),
                            actions: <Widget>[TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ctx.tr.cancel)), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(hi ? 'हटाओ' : 'Delete'))],
                          ),
                        ) ??
                        false;
                    if (ok) await ShopInbox.instance.remove(e.id);
                  },
                  icon: const Icon(Icons.delete_outline),
                ),
                IconButton(tooltip: hi ? 'कॉपी करके WhatsApp पर भेजो' : 'Share', onPressed: () => Launch.shareText(e.text), icon: const Icon(Icons.share_outlined)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
