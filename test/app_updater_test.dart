import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:brandhoop/services/app_updater.dart';

String _json({int code = 5, int min = 0, String apk = 'brandhoop.apk', String? sha}) => jsonEncode(<String, Object?>{
  'versionCode': code,
  'versionName': '0.1.$code',
  'apk': apk,
  'sha256': sha ?? 'a' * 64,
  'sizeBytes': 70 * 1024 * 1024,
  'minVersionCode': min,
  'notes': <String, String>{'hi': 'नया', 'en': 'New'},
});

final Uri _src = Uri.parse('https://pallavsharmaofficial.github.io/brandhoop/download/version.json');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('UpdateInfo.parse', () {
    test('reads a good file and resolves the apk next to it', () {
      final UpdateInfo? i = UpdateInfo.parse(_json(), _src);
      expect(i, isNotNull);
      expect(i!.versionCode, 5);
      expect(i.apkUrl, 'https://pallavsharmaofficial.github.io/brandhoop/download/brandhoop.apk');
      expect(i.notes(true), 'नया');
      expect(i.notes(false), 'New');
    });

    test('refuses an apk on another host or over http', () {
      expect(UpdateInfo.parse(_json(apk: 'https://evil.example/x.apk'), _src), isNull);
      expect(UpdateInfo.parse(_json(), Uri.parse('http://pallavsharmaofficial.github.io/brandhoop/download/version.json')), isNull);
    });

    test('refuses a missing or short fingerprint, and junk', () {
      expect(UpdateInfo.parse(_json(sha: 'abc'), _src), isNull);
      expect(UpdateInfo.parse('not json', _src), isNull);
      expect(UpdateInfo.parse('[]', _src), isNull);
      expect(UpdateInfo.parse('{"versionCode":1}', _src), isNull);
    });
  });

  group('AppUpdater.check', () {
    late SharedPreferences prefs;

    setUp(() async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      SharedPreferences.setMockInitialValues(<String, Object>{});
      prefs = await SharedPreferences.getInstance();
      PackageInfo.setMockInitialValues(appName: 'Brandhoop', packageName: 'in.pallavsharma.brandhoop', version: '0.1.3', buildNumber: '3', buildSignature: '');
    });
    tearDown(() => debugDefaultTargetPlatformOverride = null);

    AppUpdater make(String body, {int status = 200}) => AppUpdater(prefs, client: MockClient((http.Request _) async => http.Response.bytes(utf8.encode(body), status)), source: _src);

    test('offers a newer version', () async {
      final AppUpdater u = make(_json(code: 5));
      await u.loadInstalled();
      await u.check();
      expect(u.state, UpdateState.available);
      expect(u.installedCode, 3);
    });

    test('says nothing when already current', () async {
      final AppUpdater u = make(_json(code: 3));
      await u.loadInstalled();
      await u.check();
      expect(u.state, UpdateState.none);
    });

    test('blocks a phone older than minVersionCode', () async {
      final AppUpdater u = make(_json(code: 6, min: 5));
      await u.loadInstalled();
      await u.check();
      expect(u.state, UpdateState.required);
    });

    test('"later" is remembered for that version, but a manual check still shows it', () async {
      final AppUpdater u = make(_json(code: 5));
      await u.loadInstalled();
      await u.check();
      u.later();
      expect(u.state, UpdateState.none);

      final AppUpdater again = make(_json(code: 5));
      await again.loadInstalled();
      await again.check(force: true);
      expect(again.state, UpdateState.available);
    });

    test('a newer version after "later" is offered again', () async {
      final AppUpdater u = make(_json(code: 5));
      await u.loadInstalled();
      await u.check();
      u.later();
      final AppUpdater next = make(_json(code: 6));
      await next.loadInstalled();
      await next.check(force: true);
      expect(next.state, UpdateState.available);
    });

    test('a server error or bad file leaves the app alone', () async {
      final AppUpdater u = make('oops', status: 500);
      await u.loadInstalled();
      await u.check();
      expect(u.state, UpdateState.none);
      final AppUpdater v = make('{"nope":1}');
      await v.loadInstalled();
      await v.check();
      expect(v.state, UpdateState.none);
    });

    test('checks at most every six hours unless forced', () async {
      int calls = 0;
      final AppUpdater u = AppUpdater(
        prefs,
        client: MockClient((http.Request _) async {
          calls++;
          return http.Response.bytes(utf8.encode(_json(code: 3)), 200);
        }),
        source: _src,
      );
      await u.loadInstalled();
      await u.check();
      await u.check();
      expect(calls, 1);
      await u.check(force: true);
      expect(calls, 2);
    });

    test('is off outside Android', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      expect(AppUpdater.supported, isFalse);
      final AppUpdater u = make(_json(code: 9));
      await u.check();
      expect(u.state, UpdateState.none);
    });
  });
}
