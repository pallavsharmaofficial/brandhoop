import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../app/routes.dart';
import '../../app/theme.dart';
import '../../services/owner_session.dart';
import '../../services/shop_inbox.dart';
import '../../state/data_cubits.dart';
import '../../l10n/l10n.dart';
import '../../util/launch.dart';
import '../../widgets/common.dart';
import 'sales_tips.dart';

/// The shop owner's day in one screen: today's tip, the open and close
/// checklist, and shortcuts to the things that bring customers in.
class OwnerHomeScreen extends StatefulWidget {
  const OwnerHomeScreen({super.key});

  @override
  State<OwnerHomeScreen> createState() => _OwnerHomeScreenState();
}

class _OwnerHomeScreenState extends State<OwnerHomeScreen> {
  static const List<({String hi, String en})> _open = <({String hi, String en})>[
    (hi: 'दुकान खोलो, सफ़ाई करो, डिस्प्ले सीधा लगाओ', en: 'Open up, clean, straighten the display'),
    (hi: 'डेमो फ़ोन चार्ज पर लगाओ', en: 'Put demo phones on charge'),
    (hi: 'गल्ले में खुले पैसे रखो', en: 'Keep change in the till'),
    (hi: 'आज की स्कीम और गिफ़्ट बाहर दिखाओ', en: 'Display today\'s scheme and gifts'),
    (hi: 'WhatsApp और ऐप पर रात के ऑर्डर देखो', en: 'Check overnight WhatsApp and app orders'),
  ];
  static const List<({String hi, String en})> _close = <({String hi, String en})>[
    (hi: 'गल्ला मिलाओ और बिक्री लिखो', en: 'Reconcile the till and record sales'),
    (hi: 'तैयार रिपेयर वालों को सूचना दो', en: 'Tell customers their repairs are ready'),
    (hi: 'आज पूछकर गए ग्राहकों के नाम-नंबर लिखो', en: 'Note names and numbers of today\'s enquiries'),
    (hi: 'कल के लिए स्टॉक देखो', en: 'Check tomorrow\'s stock'),
    (hi: 'दुकान लॉक करो, महँगे फ़ोन अंदर रखो', en: 'Lock up, put valuable phones away'),
  ];

  late final SharedPreferences _prefs;
  Set<String> _done = <String>{};
  bool _loaded = false;

  String get _key => 'bh.owner.check.${DateFormat('yyyy-MM-dd').format(DateTime.now())}';

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((SharedPreferences p) {
      _prefs = p;
      final String? raw = p.getString(_key);
      if (raw != null) _done = (jsonDecode(raw) as List<dynamic>).cast<String>().toSet();
      // Yesterday's ticks are not needed any more.
      for (final String k in p.getKeys().where((String k) => k.startsWith('bh.owner.check.') && k != _key).toList()) {
        p.remove(k);
      }
      if (mounted) setState(() => _loaded = true);
    });
  }

  void _toggle(String id) {
    setState(() => _done.contains(id) ? _done.remove(id) : _done.add(id));
    _prefs.setString(_key, jsonEncode(_done.toList()));
  }

  @override
  Widget build(BuildContext context) {
    final bool hi = context.isHindi;
    final DateTime now = DateTime.now();
    final Tip tip = SalesTips.today(now);
    final int hour = now.hour;
    final String greet = hour < 12
        ? (hi ? 'सुप्रभात' : 'Good morning')
        : hour < 17
            ? (hi ? 'नमस्ते' : 'Hello')
            : (hi ? 'शुभ संध्या' : 'Good evening');
    final bool evening = hour >= 17;
    final List<({String hi, String en})> list = evening ? _close : _open;
    final String prefix = evening ? 'c' : 'o';
    final int ticked = List<int>.generate(list.length, (int i) => i).where((int i) => _done.contains('$prefix$i')).length;

    return Scaffold(
      appBar: AppBar(
        title: Text(hi ? 'मेरी दुकान' : 'My shop'),
        actions: const <Widget>[LanguageButton(), SizedBox(width: 12)],
      ),
      body: MaxWidth(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: <Widget>[
            const _CloudCard(),
            const SizedBox(height: 8),
            Text('$greet 👋', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900)),
            Text(DateFormat.yMMMMEEEEd(hi ? 'hi' : 'en_IN').format(now), style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 14),
            Card(
              color: BrandColors.saffron.withValues(alpha: 0.12),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(children: <Widget>[
                      const Icon(Icons.lightbulb_outline, color: BrandColors.saffron),
                      const SizedBox(width: 8),
                      Text(hi ? 'आज की टिप' : 'Today\'s tip', style: const TextStyle(fontWeight: FontWeight.w900)),
                      const Spacer(),
                      Chip(label: Text(SalesTips.topics[tip.topic]!.hi == '' ? '' : (hi ? SalesTips.topics[tip.topic]!.hi : SalesTips.topics[tip.topic]!.en)), visualDensity: VisualDensity.compact),
                    ]),
                    const SizedBox(height: 8),
                    Text(tip.text(hi), style: Theme.of(context).textTheme.bodyLarge?.copyWith(height: 1.45)),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(onPressed: () => context.push(Routes.ownerPlaybook), child: Text(hi ? 'सारी टिप्स देखो' : 'See all tips')),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 12, 8, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Row(children: <Widget>[
                        Icon(evening ? Icons.nights_stay_outlined : Icons.wb_sunny_outlined, color: BrandColors.indigo),
                        const SizedBox(width: 8),
                        Expanded(child: Text(evening ? (hi ? 'दुकान बंद करने की चेकलिस्ट' : 'Closing checklist') : (hi ? 'दुकान खोलने की चेकलिस्ट' : 'Opening checklist'), style: const TextStyle(fontWeight: FontWeight.w900))),
                        Text('$ticked/${list.length}', style: const TextStyle(fontWeight: FontWeight.w800)),
                      ]),
                    ),
                    if (_loaded)
                      for (int i = 0; i < list.length; i++)
                        CheckboxListTile(
                          dense: true,
                          value: _done.contains('$prefix$i'),
                          onChanged: (_) => _toggle('$prefix$i'),
                          controlAffinity: ListTileControlAffinity.leading,
                          title: Text(hi ? list[i].hi : list[i].en),
                        ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            _Quick(
              icon: Icons.campaign_outlined,
              title: hi ? 'दुकान का लिंक WhatsApp पर भेजो' : 'Share the shop link on WhatsApp',
              sub: hi ? 'ग्राहकों को ऐप और भाव का लिंक भेजो' : 'Send customers the app and price link',
              onTap: () => Launch.shareText(hi
                  ? 'ब्रांडहूप मोबाइल पॉइंट, नीम का थाना\nनए फ़ोन, EMI, रिपेयर और एक्सेसरी। आज के भाव और ऑफ़र देखो:\nhttps://pallavsharmaofficial.github.io/brandhoop/app/'
                  : 'Brandhoop Mobile Point, Neem Ka Thana\nNew phones, EMI, repair and accessories. See today\'s prices and offers:\nhttps://pallavsharmaofficial.github.io/brandhoop/app/'),
            ),
            _Quick(
              icon: Icons.star_outline,
              title: hi ? 'Google रिव्यू का लिंक भेजो' : 'Send the Google review link',
              sub: hi ? 'ख़ुश ग्राहक से 5 स्टार माँगो' : 'Ask a happy customer for five stars',
              onTap: () => Launch.shareText(hi
                  ? 'हमारी दुकान को Google पर रेटिंग दें, बहुत मदद होगी: ${context.read<StoreCubit>().state.mapsLink}'
                  : 'Please rate our shop on Google, it helps a lot: ${context.read<StoreCubit>().state.mapsLink}'),
            ),
            _Quick(
              icon: Icons.menu_book_outlined,
              title: hi ? 'सेल्स टिप्स और प्लेबुक' : 'Sales tips and playbook',
              sub: hi ? 'EMI, गिफ़्ट, रिपेयर, सोशल मीडिया, हिसाब' : 'EMI, gifts, repair, social media, money',
              onTap: () => context.push(Routes.ownerPlaybook),
            ),
            _Quick(
              icon: Icons.movie_creation_outlined,
              title: hi ? 'रील बनाओ' : 'Make a reel',
              sub: hi ? 'फ़ोटो-वीडियो से Instagram रील, ट्रेंड के साथ' : 'Instagram reels from photos and clips, with trends',
              onTap: () => context.push(Routes.reels),
            ),
            _Quick(
              icon: Icons.system_update_alt,
              title: hi ? 'ऐप अपडेट' : 'App updates',
              sub: hi ? 'नया वर्ज़न देखो और सब फ़ोन को अपडेट रखो' : 'Check for a new version and keep every phone current',
              onTap: () => context.push(Routes.ownerUpdates),
            ),
            _Quick(
              icon: Icons.notifications_active_outlined,
              title: hi ? 'नोटिफ़िकेशन और रिमाइंडर' : 'Notifications and reminders',
              sub: hi ? 'कौन सा रिमाइंडर कब आए, यह चुनो' : 'Choose which reminder comes and when',
              onTap: () => context.push(Routes.ownerReminders),
            ),
          ],
        ),
      ),
    );
  }
}

class _Quick extends StatelessWidget {
  const _Quick({required this.icon, required this.title, required this.sub, required this.onTap});

  final IconData icon;
  final String title;
  final String sub;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
        margin: const EdgeInsets.only(bottom: 8),
        child: ListTile(
          leading: Icon(icon, color: BrandColors.indigo),
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
          subtitle: Text(sub),
          trailing: const Icon(Icons.chevron_right),
          onTap: onTap,
        ),
      );
}

/// Where the owner signs in and, once signed in, reaches the order inbox.
class _CloudCard extends StatelessWidget {
  const _CloudCard();

  @override
  Widget build(BuildContext context) {
    final bool hi = context.isHindi;
    final OwnerSession s = context.read<OwnerSession>();
    return ListenableBuilder(
      listenable: s,
      builder: (BuildContext context, _) {
        if (!s.available) {
          return Card(
            color: Colors.orange.withValues(alpha: 0.12),
            child: ListTile(
              leading: const Icon(Icons.cloud_off_outlined),
              title: Text(hi ? 'ऑर्डर इनबॉक्स अभी बंद है' : 'Order inbox is not switched on yet'),
              subtitle: Text(hi ? 'Firebase सेटअप के बाद ऑर्डर यहाँ और नोटिफ़िकेशन में आएँगे।' : 'After the Firebase setup, orders arrive here and as notifications.'),
            ),
          );
        }
        if (!s.isOwner) {
          return Card(
            child: ListTile(
              leading: const Icon(Icons.lock_outline, color: BrandColors.indigo),
              title: Text(hi ? 'मालिक लॉगिन करो' : 'Owner sign-in', style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text(hi ? 'ऑर्डर और नोटिफ़िकेशन पाने के लिए OTP से लॉगिन।' : 'Sign in with an OTP to get orders and notifications.'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push(Routes.ownerLogin),
            ),
          );
        }
        return Card(
          color: BrandColors.indigo.withValues(alpha: 0.08),
          child: StreamBuilder<int>(
            stream: ShopInbox.instance.watchNewCount(),
            builder: (BuildContext context, AsyncSnapshot<int> snap) {
              final int n = snap.data ?? 0;
              return ListTile(
                leading: Badge(isLabelVisible: n > 0, label: Text('$n'), child: const Icon(Icons.inbox_outlined, color: BrandColors.indigo)),
                title: Text(hi ? 'ऑर्डर और पूछताछ' : 'Orders and enquiries', style: const TextStyle(fontWeight: FontWeight.w900)),
                subtitle: Text(n == 0 ? (hi ? 'कोई नया नहीं' : 'Nothing new') : (hi ? '$n नए, देखने के लिए टैप करो' : '$n new, tap to open')),
                trailing: PopupMenuButton<String>(
                  onSelected: (String v) async {
                    if (v == 'out') await s.signOut();
                  },
                  itemBuilder: (_) => <PopupMenuEntry<String>>[PopupMenuItem<String>(value: 'out', child: Text(hi ? 'लॉग आउट' : 'Sign out'))],
                ),
                onTap: () => context.push(Routes.ownerInbox),
              );
            },
          ),
        );
      },
    );
  }
}
