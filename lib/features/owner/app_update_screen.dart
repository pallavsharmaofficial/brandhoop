import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../l10n/l10n.dart';
import '../../services/app_updater.dart';

/// The owner's update panel: what is installed, what is the newest, and a
/// button to look now. New versions reach every phone from here.
class AppUpdateScreen extends StatefulWidget {
  const AppUpdateScreen({super.key});

  @override
  State<AppUpdateScreen> createState() => _AppUpdateScreenState();
}

class _AppUpdateScreenState extends State<AppUpdateScreen> {
  bool _checking = false;
  bool _checked = false;

  Future<void> _check(AppUpdater u) async {
    setState(() => _checking = true);
    await u.loadInstalled();
    await u.check(force: true);
    if (mounted) {
      setState(() {
        _checking = false;
        _checked = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool hi = context.isHindi;
    final AppUpdater? u = context.read<AppUpdater?>();
    return Scaffold(
      appBar: AppBar(title: Text(hi ? 'ऐप अपडेट' : 'App updates')),
      body: u == null
          ? Padding(
              padding: const EdgeInsets.all(20),
              child: Text(hi ? 'अपडेट की सुविधा सिर्फ़ Android ऐप में है। वेबसाइट हमेशा नई रहती है।' : 'Updates are for the Android app. The website is always current.'),
            )
          : ListenableBuilder(
              listenable: u,
              builder: (BuildContext context, _) {
                final UpdateInfo? i = u.info;
                final bool newer = i != null && AppUpdater.isNewer(i, u.installedCode);
                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: <Widget>[
                    Card(
                      child: ListTile(
                        leading: const Icon(Icons.phone_android),
                        title: Text(hi ? 'इस फ़ोन पर वर्ज़न' : 'Installed on this phone'),
                        subtitle: Text('${u.installedName.isEmpty ? '–' : u.installedName}  (build ${u.installedCode})'),
                      ),
                    ),
                    Card(
                      child: ListTile(
                        leading: Icon(newer ? Icons.system_update : Icons.check_circle_outline, color: newer ? const Color(0xFFFF6A00) : Colors.green),
                        title: Text(
                          i == null ? (hi ? 'अभी जाँचा नहीं' : 'Not checked yet') : (newer ? (hi ? 'नया वर्ज़न मौजूद है' : 'A newer version is out') : (hi ? 'ऐप नई है' : 'You are up to date')),
                        ),
                        subtitle: Text(i == null ? '' : '${i.versionName}  (build ${i.versionCode}, ${i.sizeMb.toStringAsFixed(0)} MB)${i.notes(hi).isEmpty ? '' : '\n${i.notes(hi)}'}'),
                      ),
                    ),
                    if (_checked && i == null)
                      Padding(padding: const EdgeInsets.all(8), child: Text(hi ? 'इंटरनेट से जानकारी नहीं मिली। थोड़ी देर बाद फिर देखें।' : 'Could not reach the update server. Try again shortly.')),
                    const SizedBox(height: 8),
                    FilledButton.icon(onPressed: _checking ? null : () => _check(u), icon: const Icon(Icons.refresh), label: Text(hi ? 'अभी जाँचो' : 'Check now')),
                    if (newer) ...<Widget>[
                      const SizedBox(height: 8),
                      FilledButton.tonalIcon(
                        onPressed: u.state == UpdateState.downloading ? null : u.install,
                        icon: const Icon(Icons.download),
                        label: Text(u.state == UpdateState.downloading ? '${u.progress}%' : (hi ? 'अपडेट करो' : 'Update now')),
                      ),
                    ],
                    const SizedBox(height: 20),
                    Text(hi ? 'सब फ़ोन अपने-आप कैसे अपडेट होते हैं' : 'How every phone stays current', style: const TextStyle(fontWeight: FontWeight.w900)),
                    const SizedBox(height: 6),
                    Text(
                      hi
                          ? '• ऐप खुलते ही (और हर 6 घंटे में) नया वर्ज़न देखती है।\n• नया मिले तो नीचे कार्ड आता है, एक टैप में डाउनलोड और इंस्टॉल।\n• Android हर इंस्टॉल पर एक बार पूछता है। यह उसका नियम है, ऐप इसे हटा नहीं सकती।\n• ज़रूरी बदलाव हो तो पुराने वर्ज़न को रोका जा सकता है (नीचे लिखा तरीका)।'
                          : '• The app looks for a new version when opened, and every 6 hours.\n• When there is one, a card appears: one tap to download and install.\n• Android asks to confirm each install. That is Android\'s rule; the app cannot skip it.\n• For an urgent fix, old versions can be blocked (see below).',
                    ),
                    const SizedBox(height: 16),
                    Text(hi ? 'नया वर्ज़न कैसे निकलता है' : 'How a new version goes out', style: const TextStyle(fontWeight: FontWeight.w900)),
                    const SizedBox(height: 6),
                    const SelectableText('assets/live/release.json\n{ "minVersionCode": 0, "notes": {"hi": "...", "en": "..."} }'),
                    const SizedBox(height: 6),
                    Text(
                      hi
                          ? 'main में बदलाव जाते ही नया APK बनता है और वर्ज़न नंबर अपने-आप बढ़ता है। minVersionCode को नए build नंबर से ऊपर कर दो तो उससे पुराने फ़ोन में अपडेट ज़रूरी हो जाता है।'
                          : 'Each change merged to main builds a new APK and raises the version number. Set minVersionCode to a build number to force older phones to update.',
                    ),
                    TextButton.icon(
                      onPressed: () => Clipboard.setData(const ClipboardData(text: 'https://pallavsharmaofficial.github.io/brandhoop/download/brandhoop.apk')),
                      icon: const Icon(Icons.link),
                      label: Text(hi ? 'APK का लिंक कॉपी करो' : 'Copy the APK link'),
                    ),
                  ],
                );
              },
            ),
    );
  }
}
