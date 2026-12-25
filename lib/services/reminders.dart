import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../features/owner/sales_tips.dart';

/// One recurring nudge for the shop owner.
class Reminder {
  const Reminder({
    required this.id,
    required this.titleHi,
    required this.titleEn,
    required this.bodyHi,
    required this.bodyEn,
    required this.hour,
    required this.minute,
    this.weekday,
    this.dayOfMonth,
    this.tipOfTheDay = false,
    this.onByDefault = true,
  });

  /// Stable, because it is also the notification id. Never reuse a number.
  final int id;
  final String titleHi;
  final String titleEn;
  final String bodyHi;
  final String bodyEn;
  final int hour;
  final int minute;

  /// 1 = Monday ... 7 = Sunday. Null means every day (unless [dayOfMonth] is set).
  final int? weekday;
  final int? dayOfMonth;

  /// The body is replaced by the day's sales tip.
  final bool tipOfTheDay;
  final bool onByDefault;

  String title(bool hindi) => hindi ? titleHi : titleEn;
  String body(bool hindi) => hindi ? bodyHi : bodyEn;
}

/// The reminders the app ships with. They are the shop's weekly rhythm: open,
/// follow up, close, and the weekly and monthly jobs people forget.
class Reminders {
  const Reminders._();

  static const List<Reminder> all = <Reminder>[
    Reminder(
      id: 1001,
      titleHi: 'सुप्रभात! आज की टिप',
      titleEn: 'Good morning! Today\'s tip',
      bodyHi: '',
      bodyEn: '',
      hour: 9,
      minute: 30,
      tipOfTheDay: true,
    ),
    Reminder(
      id: 1002,
      titleHi: 'ग्राहकों को फ़ॉलो-अप करो',
      titleEn: 'Follow up with customers',
      bodyHi: 'कल जो ग्राहक पूछकर गए थे उन्हें WhatsApp या फ़ोन करो। एक मैसेज से बिक्री पक्की हो सकती है।',
      bodyEn: 'Message or call yesterday\'s enquiries. One message can close the sale.',
      hour: 16,
      minute: 30,
    ),
    Reminder(
      id: 1003,
      titleHi: 'दुकान बंद करने से पहले',
      titleEn: 'Before you close',
      bodyHi: 'गल्ला मिलाओ, आज की बिक्री लिखो, जो फ़ोन तैयार हैं उनके ग्राहकों को बताओ, और कल का स्टॉक देखो।',
      bodyEn: 'Reconcile the till, record today\'s sales, tell customers their repairs are ready, and check tomorrow\'s stock.',
      hour: 20,
      minute: 30,
    ),
    Reminder(
      id: 1004,
      titleHi: 'फ़ोन के भाव अपडेट करो',
      titleEn: 'Update phone prices',
      bodyHi: 'हर सोमवार भाव बदलते हैं। डिस्ट्रीब्यूटर से नए भाव लेकर ऐप में अपडेट करो ताकि ग्राहक को सही दाम दिखे।',
      bodyEn: 'Prices move every week. Get fresh rates and update them so customers see the right price.',
      hour: 10,
      minute: 0,
      weekday: 1,
    ),
    Reminder(
      id: 1005,
      titleHi: 'Instagram / स्टेटस डालो',
      titleEn: 'Post on Instagram / status',
      bodyHi: 'आज एक रील या स्टेटस डालो: नया फ़ोन, ख़ुश ग्राहक, या आज की स्कीम। नियमित पोस्ट से दुकान याद रहती है।',
      bodyEn: 'Post one reel or status today: a new arrival, a happy customer or today\'s offer.',
      hour: 18,
      minute: 0,
      weekday: 2,
    ),
    Reminder(
      id: 1006,
      titleHi: 'Instagram / स्टेटस डालो',
      titleEn: 'Post on Instagram / status',
      bodyHi: 'वीकेंड से पहले एक पोस्ट डालो: शनिवार-रविवार को भीड़ ज़्यादा होती है।',
      bodyEn: 'Post before the weekend; Saturday and Sunday are busier.',
      hour: 18,
      minute: 0,
      weekday: 5,
    ),
    Reminder(
      id: 1007,
      titleHi: 'Google रिव्यू माँगो',
      titleEn: 'Ask for Google reviews',
      bodyHi: 'आज 5 ख़ुश ग्राहकों से Google पर रिव्यू माँगो। काउंटर के QR से 20 सेकंड लगते हैं।',
      bodyEn: 'Ask five happy customers for a Google review today; the counter QR takes twenty seconds.',
      hour: 12,
      minute: 0,
      weekday: 3,
    ),
    Reminder(
      id: 1008,
      titleHi: 'हफ़्ते का हिसाब',
      titleEn: 'Weekly review',
      bodyHi: 'इस हफ़्ते क्या बिका, क्या नहीं बिका? सबसे ज़्यादा बिकने वाले का स्टॉक भरो, पड़े माल पर स्कीम सोचो।',
      bodyEn: 'What sold and what did not this week? Restock the best seller; plan a scheme for slow stock.',
      hour: 20,
      minute: 0,
      weekday: 7,
    ),
    Reminder(
      id: 1009,
      titleHi: 'महीने का हिसाब',
      titleEn: 'Monthly review',
      bodyHi: 'नया महीना शुरू: पिछले महीने की कमाई, ख़र्च, बाक़ी उधार और EMI की वसूली देखो। स्कीम और भाव दोबारा तय करो।',
      bodyEn: 'New month: check last month\'s profit, costs, pending credit and EMI collections, then reset schemes and prices.',
      hour: 10,
      minute: 30,
      dayOfMonth: 1,
    ),
    Reminder(
      id: 1010,
      titleHi: 'पुराने ग्राहकों को याद दिलाओ',
      titleEn: 'Message old customers',
      bodyHi: 'पिछले महीने जिन्होंने फ़ोन लिया उन्हें हाल पूछने का मैसेज भेजो और नई स्कीम बताओ।',
      bodyEn: 'Message last month\'s buyers: ask how the phone is, and mention the new offer.',
      hour: 11,
      minute: 0,
      weekday: 4,
      onByDefault: false,
    ),
  ];
}

/// Schedules and cancels the reminders, and shows the immediate ones such as a
/// new order. Reminders are local to the phone, so they work with no internet
/// and no server.
class ReminderService {
  ReminderService(this._prefs);

  final SharedPreferences _prefs;
  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();

  static const String _enabledKey = 'bh.rem.enabled.';
  static const String _timeKey = 'bh.rem.time.';
  static const String _masterKey = 'bh.rem.master';
  static const String _channelId = 'bh_reminders';
  static const String _orderChannelId = 'bh_orders';

  bool _ready = false;

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  /// Reminders work only inside the Android app.
  static bool get supported => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  bool get masterOn => _prefs.getBool(_masterKey) ?? true;

  bool enabled(Reminder r) => _prefs.getBool('$_enabledKey${r.id}') ?? r.onByDefault;

  ({int hour, int minute}) timeOf(Reminder r) {
    final String? raw = _prefs.getString('$_timeKey${r.id}');
    if (raw != null) {
      final List<String> p = raw.split(':');
      final int? h = int.tryParse(p.first);
      final int? m = p.length > 1 ? int.tryParse(p[1]) : null;
      if (h != null && m != null && h >= 0 && h < 24 && m >= 0 && m < 60) return (hour: h, minute: m);
    }
    return (hour: r.hour, minute: r.minute);
  }

  Future<void> init() async {
    if (!supported || _ready) return;
    tzdata.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Kolkata'));
    await _plugin.initialize(settings: const InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher')));
    _ready = true;
  }

  /// Asks Android 13+ for permission to show notifications. Returns whether
  /// notifications may be shown.
  Future<bool> askPermission() async {
    if (!supported) return false;
    await init();
    return await _android?.requestNotificationsPermission() ?? false;
  }

  Future<bool> permissionGranted() async {
    if (!supported) return false;
    await init();
    return await _android?.areNotificationsEnabled() ?? false;
  }

  Future<void> setMaster(bool on) async {
    await _prefs.setBool(_masterKey, on);
    await reschedule(hindi: _hindi);
  }

  Future<void> setEnabled(Reminder r, bool on, {required bool hindi}) async {
    await _prefs.setBool('$_enabledKey${r.id}', on);
    await reschedule(hindi: hindi);
  }

  Future<void> setTime(Reminder r, int hour, int minute, {required bool hindi}) async {
    await _prefs.setString('$_timeKey${r.id}', '$hour:$minute');
    await reschedule(hindi: hindi);
  }

  bool get _hindi => (_prefs.getString('bh.lang') ?? 'hi') == 'hi';

  /// The next time a reminder fires, for showing on screen and for tests.
  static tz.TZDateTime nextFire(Reminder r, tz.TZDateTime now, {int? hour, int? minute}) {
    final int h = hour ?? r.hour;
    final int m = minute ?? r.minute;
    tz.TZDateTime t = tz.TZDateTime(now.location, now.year, now.month, now.day, h, m);
    if (r.dayOfMonth != null) {
      t = tz.TZDateTime(now.location, now.year, now.month, r.dayOfMonth!, h, m);
      if (!t.isAfter(now)) t = tz.TZDateTime(now.location, now.year, now.month + 1, r.dayOfMonth!, h, m);
      return t;
    }
    if (r.weekday != null) {
      while (t.weekday != r.weekday || !t.isAfter(now)) {
        t = t.add(const Duration(days: 1));
      }
      return t;
    }
    if (!t.isAfter(now)) t = t.add(const Duration(days: 1));
    return t;
  }

  /// Cancels everything and schedules what is switched on. Safe to call every
  /// time the app opens; it also refreshes the tip text for the new day.
  Future<void> reschedule({required bool hindi}) async {
    if (!supported) return;
    await init();
    await _android?.cancelAllPendingNotifications();
    if (!masterOn) return;
    final tz.TZDateTime now = tz.TZDateTime.now(tz.local);
    for (final Reminder r in Reminders.all) {
      if (!enabled(r)) continue;
      final ({int hour, int minute}) at = timeOf(r);
      if (r.tipOfTheDay) {
        // A different tip each morning: the next fortnight is scheduled one by
        // one, and refreshed every time the app opens.
        for (int i = 0; i < 14; i++) {
          final tz.TZDateTime d = tz.TZDateTime(now.location, now.year, now.month, now.day + i, at.hour, at.minute);
          if (!d.isAfter(now)) continue;
          await _android?.zonedSchedule(
            id: 2000 + i,
            title: r.title(hindi),
            body: SalesTips.today(d).text(hindi),
            scheduledDate: d,
            scheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            notificationDetails: _reminderDetails,
          );
        }
        continue;
      }
      await _android?.zonedSchedule(
        id: r.id,
        title: r.title(hindi),
        body: r.body(hindi),
        scheduledDate: nextFire(r, now, hour: at.hour, minute: at.minute),
        scheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: r.dayOfMonth != null
            ? DateTimeComponents.dayOfMonthAndTime
            : r.weekday != null
                ? DateTimeComponents.dayOfWeekAndTime
                : DateTimeComponents.time,
        notificationDetails: _reminderDetails,
      );
    }
  }

  static const AndroidNotificationDetails _reminderDetails = AndroidNotificationDetails(
    _channelId,
    'Reminders',
    channelDescription: 'Daily and weekly nudges for the shop',
    importance: Importance.defaultImportance,
    priority: Priority.defaultPriority,
    styleInformation: BigTextStyleInformation(''),
  );

  /// A notification now, for something that just happened (a new order).
  Future<void> showNow({required int id, required String title, required String body, String? payload}) async {
    if (!supported) return;
    await init();
    await _android?.show(
      id: id,
      title: title,
      body: body,
      payload: payload,
      notificationDetails: const AndroidNotificationDetails(
        _orderChannelId,
        'New orders',
        channelDescription: 'Orders and enquiries from customers',
        importance: Importance.high,
        priority: Priority.high,
        styleInformation: BigTextStyleInformation(''),
      ),
    );
  }
}
