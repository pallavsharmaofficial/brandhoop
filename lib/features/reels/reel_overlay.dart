import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';

import 'reel_commands.dart';

/// Draws the words and the logo for a reel as pictures. FFmpeg then lays these
/// over the photos and clips. Drawing them here, rather than with FFmpeg's own
/// text filter, is what makes Hindi look right: the phone's text engine shapes
/// the Devanagari letters properly.
class ReelOverlay {
  const ReelOverlay._();

  static const double w = 1080;
  static const double h = 1920;

  /// The watermark is deliberately faint. It is always there, on every slide,
  /// and cannot be switched off from the app.
  static const double watermarkOpacity = 0.30;

  static const List<String> _fallback = <String>['Noto Sans Devanagari', 'Noto Sans', 'sans-serif'];
  static const Color navy = Color(0xFF1F2744);
  static const Color orange = Color(0xFFFF6A00);
  static const Color gold = Color(0xFFFFD84D);

  static Future<ui.Image> loadAsset(String path) async {
    final ByteData data = await rootBundle.load(path);
    final ui.Codec codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
    return (await codec.getNextFrame()).image;
  }

  static TextPainter _text(
    String s,
    double size, {
    Color color = const Color(0xFFFFFFFF),
    FontWeight weight = FontWeight.w800,
    double maxWidth = 900,
    TextAlign align = TextAlign.center,
    int maxLines = 3,
    Paint? foreground,
    double height = 1.18,
  }) {
    final TextPainter p = TextPainter(
      text: TextSpan(
        text: s,
        style: TextStyle(fontFamily: 'Montserrat', fontFamilyFallback: _fallback, fontSize: size, fontWeight: weight, height: height, color: foreground == null ? color : null, foreground: foreground),
      ),
      textAlign: align,
      textDirection: TextDirection.ltr,
      maxLines: maxLines,
      ellipsis: '…',
    )..layout(maxWidth: maxWidth);
    return p;
  }

  /// Outlined text: a dark edge first, then the colour on top, so it reads over any photo.
  static void _outlined(Canvas c, String s, double size, Offset centre, {Color color = const Color(0xFFFFFFFF), double maxWidth = 900, int maxLines = 3}) {
    final Paint edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = size * 0.16
      ..strokeJoin = StrokeJoin.round
      ..color = const Color(0xE6000000);
    final TextPainter back = _text(s, size, foreground: edge, maxWidth: maxWidth, maxLines: maxLines);
    final TextPainter front = _text(s, size, color: color, maxWidth: maxWidth, maxLines: maxLines);
    final Offset at = Offset(centre.dx - front.width / 2, centre.dy - front.height / 2);
    back.paint(c, at);
    front.paint(c, at);
  }

  /// The faint logo, top left, clear of Instagram's own buttons.
  static void _watermark(Canvas c, ui.Image logo) {
    const double size = 132;
    final Paint p = Paint()
      ..filterQuality = FilterQuality.high
      ..color = const Color(0xFFFFFFFF).withValues(alpha: watermarkOpacity);
    c.drawImageRect(logo, Rect.fromLTWH(0, 0, logo.width.toDouble(), logo.height.toDouble()), const Rect.fromLTWH(56, 250, size, size), p);
  }

  static Future<Uint8List> _png(ui.Picture pic) async {
    final ui.Image img = await pic.toImage(w.toInt(), h.toInt());
    final ByteData? bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    img.dispose();
    return bytes!.buffer.asUint8List();
  }

  /// A transparent picture for one slide: a soft shade, the line of text, an
  /// optional price tag, and the faint watermark.
  static Future<Uint8List> slide({required String text, required ui.Image logo, bool hook = false, String? badge}) async {
    final ui.PictureRecorder rec = ui.PictureRecorder();
    final Canvas c = Canvas(rec, const Rect.fromLTWH(0, 0, w, h));
    // Shade under the words so they stay readable over bright photos.
    final double top = hook ? 560 : 1020;
    final Rect shade = Rect.fromLTWH(0, top - 160, w, hook ? 700 : 600);
    c.drawRect(shade, Paint()..shader = ui.Gradient.linear(shade.topCenter, shade.bottomCenter, const <Color>[Color(0x00000000), Color(0x99000000), Color(0x00000000)], const <double>[0, .5, 1]));
    final double size = hook ? 104 : 84;
    _outlined(c, text, size, Offset(w / 2 - 20, hook ? 760 : 1290), color: hook ? gold : const Color(0xFFFFFFFF), maxWidth: 880);
    if (badge != null && badge.trim().isNotEmpty) {
      final TextPainter t = _text(badge.trim(), 64, color: navy, maxWidth: 760, maxLines: 1);
      final Rect r = Rect.fromCenter(center: Offset(w / 2 - 20, hook ? 980 : 1010), width: t.width + 90, height: t.height + 34);
      c.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(40)), Paint()..color = gold);
      t.paint(c, Offset(r.center.dx - t.width / 2, r.center.dy - t.height / 2));
    }
    _watermark(c, logo);
    return _png(rec.endRecording());
  }

  /// The closing card, full screen: logo, name, where to find the shop.
  static Future<Uint8List> endCard({required ui.Image logo, required ui.Image horizontalLogo}) async {
    final ui.PictureRecorder rec = ui.PictureRecorder();
    final Canvas c = Canvas(rec, const Rect.fromLTWH(0, 0, w, h));
    c.drawRect(const Rect.fromLTWH(0, 0, w, h), Paint()..shader = ui.Gradient.linear(Offset.zero, const Offset(w, h), const <Color>[Color(0xFF1F2744), Color(0xFF0B0F1C)]));
    c.drawCircle(const Offset(w, 0), 620, Paint()..shader = ui.Gradient.radial(const Offset(w, 0), 620, const <Color>[Color(0x88FF6A00), Color(0x00FF6A00)]));
    final Paint hq = Paint()..filterQuality = FilterQuality.high;
    const double lw = 380;
    final double lh = lw * logo.height / logo.width;
    c.drawImageRect(logo, Rect.fromLTWH(0, 0, logo.width.toDouble(), logo.height.toDouble()), Rect.fromLTWH((w - lw) / 2, 330, lw, lh), hq);
    _outlined(c, 'BRANDHOOP', 92, const Offset(w / 2, 780), maxLines: 1);
    _outlined(c, 'MOBILE POINT', 52, const Offset(w / 2, 870), color: orange, maxLines: 1);
    _outlined(c, 'नया फ़ोन • EMI • रिपेयर • एक्सचेंज', 44, const Offset(w / 2, 1020), color: gold, maxWidth: 940);
    _outlined(c, 'गेट नं. 5, कमला मोदी मार्केट\nनीम का थाना, राजस्थान', 46, const Offset(w / 2, 1180), maxWidth: 940, maxLines: 2);
    final Rect bar = Rect.fromCenter(center: const Offset(w / 2, 1400), width: 900, height: 120);
    c.drawRRect(RRect.fromRectAndRadius(bar, const Radius.circular(60)), Paint()..color = orange);
    final TextPainter ph = _text('86197 67291 • 72399 38540', 50, maxWidth: 860, maxLines: 1);
    ph.paint(c, Offset(bar.center.dx - ph.width / 2, bar.center.dy - ph.height / 2));
    _outlined(c, 'फ़ॉलो करो  @brandhoop_mobile', 44, const Offset(w / 2, 1530), maxWidth: 940, maxLines: 1);
    return _png(rec.endRecording());
  }
}

/// Everything the maker needs for one reel.
class ReelProject {
  const ReelProject({required this.media, required this.slideTexts, this.badge, this.secondsPerSlide = 2.6, this.cardSeconds = 2.6});
  final List<ReelMedia> media;
  final List<String> slideTexts;
  final String? badge;
  final double secondsPerSlide;
  final double cardSeconds;

  int get slideCount => media.length;
  double get seconds => ReelCommands.totalSeconds(slideCount, secondsPerSlide, cardSeconds);
}
