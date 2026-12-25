import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'reel_concepts.dart';

class ReelTrend {
  const ReelTrend({
    required this.id,
    required this.conceptId,
    required this.titleHi,
    required this.titleEn,
    required this.whyHi,
    required this.whyEn,
    required this.hook,
    required this.hashtags,
    required this.audio,
  });

  final String id;
  final String conceptId;
  final String titleHi;
  final String titleEn;
  final String whyHi;
  final String whyEn;
  final String hook;
  final List<String> hashtags;
  final String audio;

  String title(bool hi) => hi ? titleHi : titleEn;
  String why(bool hi) => hi ? whyHi : whyEn;

  static String _s(Object? v, [int max = 400]) {
    final String s = v is String ? v.trim() : '';
    return s.length > max ? s.substring(0, max) : s;
  }

  /// Returns null for anything incomplete, so a bad entry never breaks the board.
  static ReelTrend? fromJson(Object? j) {
    if (j is! Map) return null;
    final String id = _s(j['id'], 60);
    final String hook = _s(j['hook'], 120);
    final String titleHi = _s(j['titleHi'], 80);
    if (id.isEmpty || hook.isEmpty || titleHi.isEmpty) return null;
    final String concept = _s(j['conceptId'], 40);
    final Object? tags = j['hashtags'];
    return ReelTrend(
      id: id,
      conceptId: ReelConcepts.all.any((ReelConcept c) => c.id == concept) ? concept : ReelConcepts.all.first.id,
      titleHi: titleHi,
      titleEn: _s(j['titleEn'], 80).isEmpty ? titleHi : _s(j['titleEn'], 80),
      whyHi: _s(j['whyHi']),
      whyEn: _s(j['whyEn']),
      hook: hook,
      hashtags: tags is List
          ? tags.whereType<String>().map((String t) => t.trim()).where((String t) => RegExp(r'^#[\p{L}\p{N}_]{2,40}$', unicode: true).hasMatch(t)).take(6).toList()
          : const <String>[],
      audio: _s(j['audio'], 200),
    );
  }
}

class ReelTips {
  const ReelTips(this.hi, this.en);
  final String hi;
  final String en;
  String text(bool hindi) => hindi ? hi : en;
}

class ReelTrends {
  const ReelTrends({required this.updated, required this.source, required this.items, required this.tips});
  final String updated;

  /// "starter" for the built-in list, "ai" once the weekly refresh has run.
  final String source;
  final List<ReelTrend> items;
  final List<ReelTips> tips;

  bool get isAi => source == 'ai';

  static ReelTrends? parse(String body) {
    try {
      final Object? j = jsonDecode(body);
      if (j is! Map) return null;
      final Object? raw = j['trends'];
      final List<ReelTrend> items = raw is List ? raw.map(ReelTrend.fromJson).whereType<ReelTrend>().take(12).toList() : <ReelTrend>[];
      if (items.isEmpty) return null;
      final Object? t = j['tips'];
      final List<ReelTips> tips = t is List
          ? t.whereType<Map<String, dynamic>>().map((Map<String, dynamic> m) => ReelTips(ReelTrend._s(m['hi']), ReelTrend._s(m['en']))).where((ReelTips x) => x.hi.isNotEmpty).take(8).toList()
          : <ReelTips>[];
      return ReelTrends(updated: ReelTrend._s(j['updated'], 20), source: ReelTrend._s(j['source'], 12), items: items, tips: tips);
    } catch (_) {
      return null;
    }
  }

  static const String url = 'https://pallavsharmaofficial.github.io/brandhoop/live/trends.json';
  static const String _cacheKey = 'bh.reels.trends';

  /// The newest list the website has, else the last one seen, else the bundled one.
  static Future<ReelTrends> load(SharedPreferences prefs, {http.Client? client}) async {
    final http.Client c = client ?? http.Client();
    try {
      final http.Response r = await c.get(Uri.parse(url)).timeout(const Duration(seconds: 6));
      if (r.statusCode == 200) {
        final ReelTrends? t = parse(utf8.decode(r.bodyBytes));
        if (t != null) {
          await prefs.setString(_cacheKey, utf8.decode(r.bodyBytes));
          return t;
        }
      }
    } catch (e) {
      debugPrint('Trends fetch failed: $e');
    } finally {
      if (client == null) c.close();
    }
    final String? cached = prefs.getString(_cacheKey);
    final ReelTrends? fromCache = cached == null ? null : parse(cached);
    if (fromCache != null) return fromCache;
    return parse(await rootBundle.loadString('assets/live/trends.json')) ?? const ReelTrends(updated: '', source: 'starter', items: <ReelTrend>[], tips: <ReelTips>[]);
  }
}
