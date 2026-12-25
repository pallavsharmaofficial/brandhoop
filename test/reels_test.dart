import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';

import 'package:brandhoop/features/reels/reel_commands.dart';
import 'package:brandhoop/features/reels/reel_concepts.dart';
import 'package:brandhoop/features/reels/reel_overlay.dart';
import 'package:brandhoop/features/reels/reel_trends.dart';

bool get _hasFfmpeg {
  try {
    return Process.runSync('ffmpeg', <String>['-version']).exitCode == 0;
  } catch (_) {
    return false;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('concepts and script', () {
    test('fills the shop words in and never leaves a placeholder', () {
      for (final ReelConcept c in ReelConcepts.all) {
        final ReelScript s = ReelScript.build(c, const ReelFill(), c.maxMedia);
        expect(s.slides.length, c.maxMedia, reason: c.id);
        for (final String t in <String>[...s.slides, s.caption]) {
          expect(t.contains('{'), isFalse, reason: '${c.id}: $t');
        }
      }
    });

    test('uses what was typed, and the trend hook when one is chosen', () {
      final ReelConcept c = ReelConcepts.byId('price-drop');
      const ReelFill f = ReelFill(name: 'realme C83 5G', price: '₹23,999', offer: 'गिफ़्ट पक्का');
      final ReelScript s = ReelScript.build(c, f, 4);
      expect(s.slides.first, contains('₹23,999'));
      expect(s.caption, contains('realme C83 5G'));
      final ReelScript t = ReelScript.build(c, f, 4, hookOverride: 'नया साल, नया फ़ोन: {price}', extraTags: <String>['#NewYear']);
      expect(t.slides.first, 'नया साल, नया फ़ोन: ₹23,999');
      expect(t.caption, contains('#NewYear'));
    });

    test('first slide is the hook, last is the call to action', () {
      final ReelConcept c = ReelConcepts.all.first;
      final ReelScript s = ReelScript.build(c, const ReelFill(name: 'X'), 5);
      expect(s.slides.first, contains('X'));
      expect(s.slides.last, c.cta);
    });

    test('hashtags: brand first, no repeats, between 5 and 15', () {
      for (final ReelConcept c in ReelConcepts.all) {
        final ReelScript s = ReelScript.build(c, const ReelFill(), 4, extraTags: <String>['#neemkathana', '#BrandhoopMobilePoint']);
        final List<String> tags = s.caption.split('\n').last.split(' ');
        expect(tags.first, '#BrandhoopMobilePoint');
        expect(tags.map((String t) => t.toLowerCase()).toSet().length, tags.length, reason: c.id);
        expect(tags.length, inInclusiveRange(5, 15), reason: c.id);
      }
    });

    test('every caption carries the address and both phone numbers', () {
      for (final ReelConcept c in ReelConcepts.all) {
        expect(c.caption, contains('86197 67291'), reason: c.id);
        expect(c.caption, contains('72399 38540'), reason: c.id);
        expect(c.caption, contains('नीम का थाना'), reason: c.id);
      }
    });
  });

  group('trends', () {
    test('the bundled list parses and points at real concepts', () {
      final ReelTrends? t = ReelTrends.parse(File('assets/live/trends.json').readAsStringSync());
      expect(t, isNotNull);
      expect(t!.items, isNotEmpty);
      expect(t.tips, isNotEmpty);
      for (final ReelTrend x in t.items) {
        expect(ReelConcepts.all.any((ReelConcept c) => c.id == x.conceptId), isTrue, reason: x.id);
      }
    });

    test('drops bad entries, fixes unknown concepts, filters hashtags', () {
      final String body = jsonEncode(<String, Object?>{
        'updated': '2027-01-05',
        'source': 'ai',
        'trends': <Object?>[
          <String, Object?>{
            'id': 'ok',
            'conceptId': 'does-not-exist',
            'titleHi': 'अच्छा',
            'hook': 'हुक',
            'hashtags': <String>['#good', 'bad tag', '<script>', '#x'],
          },
          <String, Object?>{'id': 'no-hook', 'titleHi': 'x'},
          'junk',
        ],
      });
      final ReelTrends t = ReelTrends.parse(body)!;
      expect(t.items.length, 1);
      expect(t.items.first.conceptId, ReelConcepts.all.first.id);
      expect(t.items.first.hashtags, <String>['#good']);
      expect(t.isAi, isTrue);
    });

    test('an empty or broken file is rejected so the bundled list is kept', () {
      expect(ReelTrends.parse('{"trends":[]}'), isNull);
      expect(ReelTrends.parse('nope'), isNull);
    });
  });

  group('commands', () {
    test('a photo slide loops the picture and overlays the words', () {
      final List<String> a = ReelCommands.segment(media: const ReelMedia('/a/p.jpg'), overlayPng: '/w/ov.png', seconds: 2.3, out: '/w/s.mp4');
      expect(a, containsAllInOrder(<String>['-loop', '1']));
      expect(a.where((String x) => x == '-i').length, 2);
      final String graph = a[a.indexOf('-filter_complex') + 1];
      expect(graph, contains('overlay=0:0'));
      expect(graph, contains('crop=1080:1920'));
      expect(graph, contains('eval=frame'));
      expect(a, contains('h264_mediacodec'));
      expect(a, contains('-an'));
    });

    test('a video slide loops short clips and does not zoom', () {
      final List<String> a = ReelCommands.segment(media: ReelMedia.fromPath('/a/c.MOV'), overlayPng: 'o.png', seconds: 2, out: 's.mp4');
      expect(a, containsAllInOrder(<String>['-stream_loop', '-1']));
      expect(a[a.indexOf('-filter_complex') + 1], isNot(contains('eval=frame')));
    });

    test('video files are told apart from photos', () {
      expect(ReelMedia.fromPath('a.MP4').isVideo, isTrue);
      expect(ReelMedia.fromPath('a.jpg').isVideo, isFalse);
      expect(ReelMedia.fromPath('noext').isVideo, isFalse);
    });

    test('the concat list quotes odd file names', () {
      expect(ReelCommands.concatList(<String>["/x/it's.mp4"]), r"file '/x/it'\''s.mp4'");
    });
  });

  group('overlay picture', () {
    testWidgets('has the faint logo on every slide, and the words', (WidgetTester tester) async {
      await tester.runAsync(() async {
        final ui.Image logo = await ReelOverlay.loadAsset('assets/branding/logo-mark.png');
        final Uint8List png = await ReelOverlay.slide(text: 'Hello', logo: logo, badge: '₹999');
        final ui.Codec codec = await ui.instantiateImageCodec(png);
        final ui.Image img = (await codec.getNextFrame()).image;
        expect(img.width, 1080);
        expect(img.height, 1920);
        final ByteData px = (await img.toByteData())!;
        int alphaAt(int x, int y) => px.getUint8((y * 1080 + x) * 4 + 3);

        // Somewhere inside the logo area there are visible pixels, none of them more than ~30% opaque.
        int most = 0;
        for (int y = 250; y < 382; y += 3) {
          for (int x = 56; x < 188; x += 3) {
            if (alphaAt(x, y) > most) most = alphaAt(x, y);
          }
        }
        expect(most, greaterThan(20), reason: 'the watermark is there');
        expect(most, lessThanOrEqualTo((ReelOverlay.watermarkOpacity * 255).round() + 3), reason: 'and it is faint');
        // Corners stay clear so the picture shows through.
        expect(alphaAt(1070, 20), 0);
        expect(alphaAt(10, 1900), 0);
        // The words made some solid pixels near the bottom text area.
        int solid = 0;
        for (int y = 1200; y < 1380; y += 2) {
          for (int x = 200; x < 880; x += 2) {
            if (alphaAt(x, y) == 255) solid++;
          }
        }
        expect(solid, greaterThan(50));
      });
    });

    testWidgets('end card is a full opaque picture', (WidgetTester tester) async {
      await tester.runAsync(() async {
        final ui.Image logo = await ReelOverlay.loadAsset('assets/branding/logo-mark.png');
        final ui.Image wide = await ReelOverlay.loadAsset('assets/branding/logo-horizontal.png');
        final ui.Image img = (await (await ui.instantiateImageCodec(await ReelOverlay.endCard(logo: logo, horizontalLogo: wide))).getNextFrame()).image;
        final ByteData px = (await img.toByteData())!;
        expect(px.getUint8(3), 255);
        expect(px.getUint8((1900 * 1080 + 1000) * 4 + 3), 255);
      });
    });
  });

  group('whole pipeline on desktop FFmpeg', () {
    testWidgets('photo + clip + card become one 1080x1920 reel of the right length', (WidgetTester tester) async {
      await tester.runAsync(() async {
        final Directory d = Directory.systemTemp.createTempSync('reel_test');
        addTearDown(() => d.deleteSync(recursive: true));
        File('assets/img/cat_phones.jpg').copySync('${d.path}/p.jpg');
        expect(Process.runSync('ffmpeg', <String>['-loglevel', 'error', '-f', 'lavfi', '-i', 'testsrc2=s=1280x720:r=25:d=1', '-pix_fmt', 'yuv420p', '${d.path}/c.mp4']).exitCode, 0);
        final ui.Image logo = await ReelOverlay.loadAsset('assets/branding/logo-mark.png');
        final ui.Image wide = await ReelOverlay.loadAsset('assets/branding/logo-horizontal.png');
        File('${d.path}/o0.png').writeAsBytesSync(await ReelOverlay.slide(text: 'Hook', logo: logo, hook: true));
        File('${d.path}/o1.png').writeAsBytesSync(await ReelOverlay.slide(text: 'Two', logo: logo));
        File('${d.path}/card.png').writeAsBytesSync(await ReelOverlay.endCard(logo: logo, horizontalLogo: wide));

        final List<List<String>> jobs = <List<String>>[
          ReelCommands.segment(media: ReelMedia('${d.path}/p.jpg'), overlayPng: '${d.path}/o0.png', seconds: 2.3, out: '${d.path}/s0.mp4', encoder: ReelEncoder.x264),
          ReelCommands.segment(media: ReelMedia.fromPath('${d.path}/c.mp4'), overlayPng: '${d.path}/o1.png', seconds: 2.3, out: '${d.path}/s1.mp4', encoder: ReelEncoder.x264),
          ReelCommands.card(png: '${d.path}/card.png', seconds: 2.6, out: '${d.path}/s2.mp4', encoder: ReelEncoder.x264),
        ];
        for (final List<String> j in jobs) {
          final ProcessResult r = await ReelCommands.runOnDesktop(j);
          expect(r.exitCode, 0, reason: '${r.stderr}');
        }
        File('${d.path}/list.txt').writeAsStringSync(ReelCommands.concatList(<String>['${d.path}/s0.mp4', '${d.path}/s1.mp4', '${d.path}/s2.mp4']));
        final ProcessResult c = await ReelCommands.runOnDesktop(ReelCommands.concat(listFile: '${d.path}/list.txt', out: '${d.path}/reel.mp4'));
        expect(c.exitCode, 0, reason: '${c.stderr}');
        final ProcessResult probe = Process.runSync('ffprobe', <String>[
          '-v',
          'error',
          '-select_streams',
          'v:0',
          '-show_entries',
          'stream=width,height,codec_name:format=duration',
          '-of',
          'json',
          '${d.path}/reel.mp4',
        ]);
        final Map<String, dynamic> j = jsonDecode(probe.stdout as String) as Map<String, dynamic>;
        final Map<String, dynamic> st = (j['streams'] as List<dynamic>).first as Map<String, dynamic>;
        expect(st['width'], 1080);
        expect(st['height'], 1920);
        expect(st['codec_name'], 'h264');
        expect(double.parse((j['format'] as Map<String, dynamic>)['duration'] as String), closeTo(ReelCommands.totalSeconds(2, 2.3, 2.6), 0.2));
      });
    }, skip: !_hasFfmpeg);
  });
}
