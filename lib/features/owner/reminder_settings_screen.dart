import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../l10n/l10n.dart';
import '../../services/reminders.dart';
import '../../widgets/common.dart';

/// Switch each reminder on or off and choose its time.
class ReminderSettingsScreen extends StatefulWidget {
  const ReminderSettingsScreen({super.key});

  @override
  State<ReminderSettingsScreen> createState() => _ReminderSettingsScreenState();
}

class _ReminderSettingsScreenState extends State<ReminderSettingsScreen> {
  bool? _granted;

  @override
  void initState() {
    super.initState();
    context.read<ReminderService>().permissionGranted().then((bool g) {
      if (mounted) setState(() => _granted = g);
    });
  }

  static const List<String> _daysHi = <String>['', 'सोमवार', 'मंगलवार', 'बुधवार', 'गुरुवार', 'शुक्रवार', 'शनिवार', 'रविवार'];
  static const List<String> _daysEn = <String>['', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

  String _when(Reminder r, bool hi, ({int hour, int minute}) t) {
    final String clock = TimeOfDay(hour: t.hour, minute: t.minute).format(context);
    if (r.dayOfMonth != null) return hi ? 'हर महीने की ${r.dayOfMonth} तारीख़, $clock' : 'Monthly on day ${r.dayOfMonth}, $clock';
    if (r.weekday != null) return hi ? 'हर ${_daysHi[r.weekday!]}, $clock' : 'Every ${_daysEn[r.weekday!]}, $clock';
    return hi ? 'रोज़, $clock' : 'Daily, $clock';
  }

  @override
  Widget build(BuildContext context) {
    final bool hi = context.isHindi;
    final ReminderService svc = context.read<ReminderService>();
    return Scaffold(
      appBar: AppBar(title: Text(hi ? 'नोटिफ़िकेशन और रिमाइंडर' : 'Notifications and reminders')),
      body: MaxWidth(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: <Widget>[
            if (!ReminderService.supported)
              InfoBanner(
                text: hi ? 'रिमाइंडर सिर्फ़ Android ऐप में चलते हैं। APK इंस्टॉल करो।' : 'Reminders work only in the Android app. Install the APK.',
                icon: Icons.info_outline,
                color: Colors.orange,
              )
            else if (_granted == false)
              Card(
                color: Colors.orange.withValues(alpha: 0.12),
                child: ListTile(
                  leading: const Icon(Icons.notifications_off_outlined),
                  title: Text(hi ? 'नोटिफ़िकेशन बंद हैं' : 'Notifications are off'),
                  subtitle: Text(hi ? 'रिमाइंडर पाने के लिए इजाज़त दो।' : 'Allow them to receive reminders.'),
                  trailing: FilledButton(
                    onPressed: () async {
                      final bool g = await svc.askPermission();
                      if (g) await svc.reschedule(hindi: hi);
                      if (mounted) setState(() => _granted = g);
                    },
                    child: Text(hi ? 'इजाज़त दो' : 'Allow'),
                  ),
                ),
              ),
            SwitchListTile(
              title: Text(hi ? 'सारे रिमाइंडर' : 'All reminders', style: const TextStyle(fontWeight: FontWeight.w900)),
              value: svc.masterOn,
              onChanged: (bool v) async {
                await svc.setMaster(v);
                if (mounted) setState(() {});
              },
            ),
            const Divider(),
            for (final Reminder r in Reminders.all)
              Builder(builder: (BuildContext context) {
                final ({int hour, int minute}) t = svc.timeOf(r);
                return ListTile(
                  enabled: svc.masterOn,
                  title: Text(r.title(hi), style: const TextStyle(fontWeight: FontWeight.w800)),
                  subtitle: Text(_when(r, hi, t)),
                  onTap: !svc.masterOn
                      ? null
                      : () async {
                          final TimeOfDay? picked = await showTimePicker(context: context, initialTime: TimeOfDay(hour: t.hour, minute: t.minute));
                          if (picked != null) {
                            await svc.setTime(r, picked.hour, picked.minute, hindi: hi);
                            if (mounted) setState(() {});
                          }
                        },
                  trailing: Switch(
                    value: svc.enabled(r),
                    onChanged: !svc.masterOn
                        ? null
                        : (bool v) async {
                            await svc.setEnabled(r, v, hindi: hi);
                            if (mounted) setState(() {});
                          },
                  ),
                );
              }),
            const SizedBox(height: 12),
            Text(
              hi ? 'समय बदलने के लिए रिमाइंडर पर टैप करो। रिमाइंडर फ़ोन में ही चलते हैं, इंटरनेट नहीं चाहिए।' : 'Tap a reminder to change its time. Reminders run on the phone and need no internet.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
