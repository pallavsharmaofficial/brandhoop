import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'package:brandhoop/features/owner/sales_tips.dart';
import 'package:brandhoop/services/reminders.dart';

void main() {
  tzdata.initializeTimeZones();

  test('every tip has Hindi and English text and a topic', () {
    for (final Tip t in SalesTips.all) {
      expect(t.hi.trim(), isNotEmpty);
      expect(t.en.trim(), isNotEmpty);
      expect(SalesTips.topics.containsKey(t.topic), isTrue);
    }
    for (final TipTopic t in TipTopic.values) {
      expect(SalesTips.byTopic(t), isNotEmpty, reason: '$t has no tips');
    }
  });

  test('the tip changes every day and cycles through the whole list', () {
    final Set<String> seen = <String>{};
    for (int i = 0; i < SalesTips.all.length; i++) {
      seen.add(SalesTips.today(DateTime(2026, 1, 1).add(Duration(days: i))).hi);
    }
    expect(seen.length, SalesTips.all.length);
    expect(SalesTips.today(DateTime(2026, 3, 3)).hi, isNot(SalesTips.today(DateTime(2026, 3, 4)).hi));
  });

  test('reminder ids are unique and below the tip range', () {
    final List<int> ids = Reminders.all.map((Reminder r) => r.id).toList();
    expect(ids.toSet().length, ids.length);
    expect(ids.every((int i) => i < 2000), isTrue);
  });

  group('next fire time', () {
    final tz.Location ist = tz.getLocation('Asia/Kolkata');
    final Reminder daily = Reminders.all.firstWhere((Reminder r) => r.id == 1003);
    final Reminder monday = Reminders.all.firstWhere((Reminder r) => r.weekday == 1);
    final Reminder first = Reminders.all.firstWhere((Reminder r) => r.dayOfMonth == 1);

    test('daily: later today, or tomorrow once passed', () {
      expect(ReminderService.nextFire(daily, tz.TZDateTime(ist, 2026, 5, 10, 8)), tz.TZDateTime(ist, 2026, 5, 10, 20, 30));
      expect(ReminderService.nextFire(daily, tz.TZDateTime(ist, 2026, 5, 10, 21)), tz.TZDateTime(ist, 2026, 5, 11, 20, 30));
    });

    test('weekly lands on the right weekday', () {
      final tz.TZDateTime t = ReminderService.nextFire(monday, tz.TZDateTime(ist, 2026, 5, 10, 9)); // a Sunday
      expect(t.weekday, DateTime.monday);
      expect(t, tz.TZDateTime(ist, 2026, 5, 11, 10));
    });

    test('monthly rolls into next month, including over the year end', () {
      expect(ReminderService.nextFire(first, tz.TZDateTime(ist, 2026, 5, 1, 11)), tz.TZDateTime(ist, 2026, 6, 1, 10, 30));
      expect(ReminderService.nextFire(first, tz.TZDateTime(ist, 2026, 12, 15, 9)), tz.TZDateTime(ist, 2027, 1, 1, 10, 30));
    });

    test('a custom time is honoured', () {
      expect(ReminderService.nextFire(daily, tz.TZDateTime(ist, 2026, 5, 10, 8), hour: 22, minute: 15), tz.TZDateTime(ist, 2026, 5, 10, 22, 15));
    });
  });
}
