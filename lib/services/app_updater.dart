import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:ota_update/ota_update.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// What the website says the newest app is (download/version.json, written by
/// the build that publishes the APK).
class UpdateInfo {
  const UpdateInfo({
    required this.versionCode,
    required this.versionName,
    required this.apkUrl,
    required this.sha256,
    required this.sizeBytes,
    required this.minVersionCode,
    required this.notesHi,
    required this.notesEn,
  });

  final int versionCode;
  final String versionName;
  final String apkUrl;
  final String sha256;
  final int sizeBytes;

  /// Phones older than this must update before using the app.
  final int minVersionCode;
  final String notesHi;
  final String notesEn;

  String notes(bool hindi) => (hindi ? notesHi : notesEn).trim();
  double get sizeMb => sizeBytes / (1024 * 1024);

  static UpdateInfo? parse(String body, Uri base) {
    try {
      final Object? j = jsonDecode(body);
      if (j is! Map) return null;
      final int? code = (j['versionCode'] as num?)?.toInt();
      final String? apk = j['apk'] as String?;
      final String? sha = j['sha256'] as String?;
      if (code == null || apk == null || sha == null || sha.length != 64) return null;
      final Object? notes = j['notes'];
      final Uri url = base.resolve(apk);
      // Only ever download from the shop's own site, over https.
      if (url.scheme != 'https' || url.host != base.host) return null;
      return UpdateInfo(
        versionCode: code,
        versionName: (j['versionName'] as String?) ?? '$code',
        apkUrl: url.toString(),
        sha256: sha.toLowerCase(),
        sizeBytes: (j['sizeBytes'] as num?)?.toInt() ?? 0,
        minVersionCode: (j['minVersionCode'] as num?)?.toInt() ?? 0,
        notesHi: notes is Map ? (notes['hi'] as String? ?? '') : '',
        notesEn: notes is Map ? (notes['en'] as String? ?? '') : '',
      );
    } catch (_) {
      return null;
    }
  }
}

enum UpdateState { none, available, required, downloading, installing, failed }

/// Keeps the Android app current. The website is the update server: the phone
/// reads version.json, downloads the new APK, checks it matches the published
/// fingerprint, and hands it to Android to install over the old one.
///
/// Android always asks the person to confirm an install, so this cannot be fully
/// silent. The app does everything else itself, so a new version is one tap.
class AppUpdater extends ChangeNotifier {
  AppUpdater(this._prefs, {http.Client? client, Uri? source}) : _client = client ?? http.Client(), _source = source ?? defaultSource;

  static final Uri defaultSource = Uri.parse('https://pallavsharmaofficial.github.io/brandhoop/download/version.json');

  final SharedPreferences _prefs;
  final http.Client _client;
  final Uri _source;

  static const String _lastCheckKey = 'bh.update.lastCheck';
  static const String _snoozeKey = 'bh.update.snoozeCode';
  static const Duration every = Duration(hours: 6);

  UpdateState state = UpdateState.none;
  UpdateInfo? info;
  int installedCode = 0;
  String installedName = '';
  int progress = 0;
  String? error;
  StreamSubscription<OtaEvent>? _sub;

  /// Updates are delivered to the Android app only; the website is always current.
  static bool get supported => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  bool get visible => state != UpdateState.none;

  /// Whether a newer app than [installedCode] is described by [i].
  static bool isNewer(UpdateInfo i, int installed) => i.versionCode > installed;
  static bool isForced(UpdateInfo i, int installed) => i.minVersionCode > installed;

  Future<void> loadInstalled() async {
    if (!supported) return;
    try {
      final PackageInfo p = await PackageInfo.fromPlatform();
      installedCode = int.tryParse(p.buildNumber) ?? 0;
      installedName = p.version;
    } catch (_) {}
  }

  /// Looks for a newer version. [force] ignores the six-hour pause and a
  /// "later" the person chose, for the "Check for updates" button.
  Future<void> check({bool force = false}) async {
    if (!supported) return;
    if (installedCode == 0) await loadInstalled();
    if (installedCode == 0) return;
    if (state == UpdateState.downloading || state == UpdateState.installing) return;
    final int now = DateTime.now().millisecondsSinceEpoch;
    if (!force && now - (_prefs.getInt(_lastCheckKey) ?? 0) < every.inMilliseconds && state == UpdateState.none) return;
    try {
      final http.Response r = await _client.get(_source.replace(queryParameters: <String, String>{'t': '$now'})).timeout(const Duration(seconds: 8));
      if (r.statusCode != 200) return;
      await _prefs.setInt(_lastCheckKey, now);
      final UpdateInfo? i = UpdateInfo.parse(utf8.decode(r.bodyBytes, allowMalformed: true), _source);
      if (i == null || !isNewer(i, installedCode)) {
        if (force) {
          state = UpdateState.none;
          info = i;
          notifyListeners();
        }
        return;
      }
      info = i;
      if (isForced(i, installedCode)) {
        state = UpdateState.required;
      } else if (!force && _prefs.getInt(_snoozeKey) == i.versionCode) {
        return; // the person chose "later" for this very version
      } else {
        state = UpdateState.available;
      }
      notifyListeners();
    } catch (e) {
      debugPrint('Update check failed: $e');
    }
  }

  bool get upToDate => info != null && !isNewer(info!, installedCode);

  void later() {
    if (state != UpdateState.available || info == null) return;
    _prefs.setInt(_snoozeKey, info!.versionCode);
    state = UpdateState.none;
    notifyListeners();
  }

  /// Downloads the new APK and starts Android's installer.
  Future<void> install() async {
    final UpdateInfo? i = info;
    if (i == null || !supported) return;
    error = null;
    progress = 0;
    state = UpdateState.downloading;
    notifyListeners();
    await _sub?.cancel();
    _sub = OtaUpdate()
        .execute(i.apkUrl, destinationFilename: 'brandhoop-${i.versionCode}.apk', sha256checksum: i.sha256)
        .listen(
          (OtaEvent e) {
            switch (e.status) {
              case OtaStatus.DOWNLOADING:
                progress = int.tryParse(e.value ?? '') ?? progress;
                state = UpdateState.downloading;
              case OtaStatus.INSTALLING:
                state = UpdateState.installing;
              case OtaStatus.INSTALLATION_DONE:
                state = UpdateState.none;
              case OtaStatus.CHECKSUM_ERROR:
                _fail('checksum');
              case OtaStatus.PERMISSION_NOT_GRANTED_ERROR:
                _fail('permission');
              default:
                _fail(e.value ?? 'download');
            }
            notifyListeners();
          },
          onError: (Object e) {
            _fail('$e');
            notifyListeners();
          },
        );
  }

  void _fail(String why) {
    error = why;
    state = info != null && isForced(info!, installedCode) ? UpdateState.required : UpdateState.failed;
  }

  void dismissFailure() {
    if (state == UpdateState.failed) {
      state = UpdateState.available;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    _client.close();
    super.dispose();
  }
}
