import 'package:brandhoop/services/app_updater.dart';
import 'package:brandhoop/widgets/update_gate.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/app_harness.dart';

UpdateInfo _info({int code = 9, int min = 0}) => UpdateInfo(
  versionCode: code,
  versionName: '0.1.$code',
  apkUrl: 'https://pallavsharmaofficial.github.io/brandhoop/download/brandhoop.apk',
  sha256: 'a' * 64,
  sizeBytes: 70 * 1024 * 1024,
  minVersionCode: min,
  notesHi: 'नए फ़ीचर',
  notesEn: 'New features',
);

Future<AppUpdater> _updater(UpdateState state, UpdateInfo info) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final AppUpdater u = AppUpdater(await SharedPreferences.getInstance());
  u.installedCode = 3;
  u.info = info;
  u.state = state;
  return u;
}

Widget _host(AppUpdater u, {bool hindi = false}) => MaterialApp(
  home: UpdateGate(
    updater: u,
    hindi: hindi,
    child: const Scaffold(body: Center(child: Text('the app'))),
  ),
);

void main() {
  testWidgets('a normal update is a card over the app, with Later', (WidgetTester tester) async {
    await tester.pumpWidget(_host(await _updater(UpdateState.available, _info())));
    expect(find.text('the app'), findsOneWidget);
    expect(find.text('A new update is ready'), findsOneWidget);
    expect(find.textContaining('New features'), findsOneWidget);
    expect(find.textContaining('70 MB'), findsOneWidget);
    expect(find.text('Update now'), findsOneWidget);
    expect(find.text('Later'), findsOneWidget);
  });

  testWidgets('a required update replaces the app and has no Later', (WidgetTester tester) async {
    await tester.pumpWidget(_host(await _updater(UpdateState.required, _info(code: 9, min: 8))));
    expect(find.text('the app'), findsNothing);
    expect(find.text('Update required'), findsOneWidget);
    expect(find.text('Later'), findsNothing);
  });

  testWidgets('shows download progress, and Hindi when asked', (WidgetTester tester) async {
    final AppUpdater u = await _updater(UpdateState.downloading, _info());
    u.progress = 42;
    await tester.pumpWidget(_host(u, hindi: true));
    expect(find.text('नया अपडेट आया है'), findsOneWidget);
    expect(find.text('42%'), findsOneWidget);
    expect(find.text('बाद में'), findsNothing);
  });

  testWidgets('nothing shows when there is no update', (WidgetTester tester) async {
    await tester.pumpWidget(_host(await _updater(UpdateState.none, _info())));
    expect(find.text('the app'), findsOneWidget);
    expect(find.text('Update now'), findsNothing);
  });

  testWidgets('the reel maker opens from Account, lists trends and formats, and asks for media', (WidgetTester tester) async {
    await AppUnderTest.pump(tester);
    await tester.tapText('Account');
    await tester.reveal('Make a reel (with Brandhoop)');
    await tester.tapText('Make a reel (with Brandhoop)');
    await AppUnderTest.settle(tester, 30);
    expect(find.text('Pick an idea first'), findsOneWidget);
    expect(find.textContaining('faint Brandhoop logo'), findsOneWidget);
    expect(find.text('Trending this week'), findsOneWidget);
    await tester.reveal('Price shock');
    await tester.tapText('Price shock');
    await AppUnderTest.settle(tester);
    expect(find.textContaining('Choose 3 to 7 photos or videos'), findsOneWidget);
    // Not enough media yet, so the button says what is missing instead of making a reel.
    expect(find.text('Add 3 more'), findsOneWidget);
    expect(tester.widget<FilledButton>(find.byType(FilledButton).last).onPressed, isNull);
  });
}
