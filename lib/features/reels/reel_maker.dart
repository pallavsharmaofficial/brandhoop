import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:ffmpeg_kit_flutter_new_min/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_new_min/return_code.dart';
import 'package:ffmpeg_kit_flutter_new_min/session.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import 'reel_commands.dart';
import 'reel_overlay.dart';

class ReelResult {
  const ReelResult(this.file, this.seconds, this.encoder);
  final File file;
  final double seconds;
  final String encoder;
}

class ReelException implements Exception {
  const ReelException(this.message, [this.detail = '']);
  final String message;
  final String detail;
  @override
  String toString() => 'ReelException: $message $detail';
}

/// Makes the finished video on the phone, with no upload and no account.
class ReelMaker {
  ReelMaker({this.encoders = const <ReelEncoder>[ReelEncoder.hardware, ReelEncoder.software]});

  /// Tried in order. If the phone's video chip refuses, the next one is used.
  final List<ReelEncoder> encoders;
  bool _cancelled = false;

  void cancel() {
    _cancelled = true;
    FFmpegKit.cancel();
  }

  /// [progress] goes from 0 to 1.
  Future<ReelResult> make(ReelProject p, {void Function(double progress, String step)? progress}) async {
    _cancelled = false;
    if (p.media.isEmpty) throw const ReelException('no media');
    final Directory base = await getTemporaryDirectory();
    _sweep(base);
    final Directory work = await Directory('${base.path}/reel_${DateTime.now().millisecondsSinceEpoch}').create(recursive: true);
    final ui.Image logo = await ReelOverlay.loadAsset('assets/branding/logo-mark.png');
    final ui.Image horizontal = await ReelOverlay.loadAsset('assets/branding/logo-horizontal.png');
    try {
      // Pictures of the words first; they do not depend on the encoder.
      final List<String> overlays = <String>[];
      for (int i = 0; i < p.slideCount; i++) {
        final String text = i < p.slideTexts.length ? p.slideTexts[i] : '';
        final File f = File('${work.path}/ov_$i.png');
        await f.writeAsBytes(await ReelOverlay.slide(text: text, logo: logo, hook: i == 0, badge: i == 1 ? p.badge : null));
        overlays.add(f.path);
      }
      final File cardFile = File('${work.path}/card.png');
      await cardFile.writeAsBytes(await ReelOverlay.endCard(logo: logo, horizontalLogo: horizontal));

      Object? last;
      for (final ReelEncoder enc in encoders) {
        if (_cancelled) throw const ReelException('cancelled');
        try {
          final File out = await _encodeAll(p, enc, work, overlays, cardFile.path, progress);
          return ReelResult(out, p.seconds, enc.name);
        } on ReelException catch (e) {
          if (e.message == 'cancelled') rethrow;
          last = e;
          debugPrint('Encoder ${enc.name} failed, trying the next: $e');
        }
      }
      throw ReelException('encode failed', '$last');
    } finally {
      logo.dispose();
      horizontal.dispose();
      // Only the finished file is kept (it sits next to the work folder).
      for (final FileSystemEntity e in work.listSync()) {
        if (e is File && !e.path.endsWith('reel.mp4')) {
          try {
            e.deleteSync();
          } catch (_) {}
        }
      }
    }
  }

  /// Old reels in the cache are not kept; the shared copy lives with the app that received it.
  void _sweep(Directory base) {
    try {
      final DateTime cutoff = DateTime.now().subtract(const Duration(hours: 2));
      for (final FileSystemEntity e in base.listSync()) {
        if (e is Directory && e.path.contains('/reel_') && e.statSync().modified.isBefore(cutoff)) e.deleteSync(recursive: true);
      }
    } catch (_) {}
  }

  Future<File> _encodeAll(ReelProject p, ReelEncoder enc, Directory work, List<String> overlays, String cardPng, void Function(double, String)? progress) async {
    final int steps = p.slideCount + 2;
    int done = 0;
    void tick(String s) => progress?.call(done / steps, s);

    final List<String> parts = <String>[];
    for (int i = 0; i < p.slideCount; i++) {
      tick('slide ${i + 1}');
      final String out = '${work.path}/seg_$i.mp4';
      await _run(ReelCommands.segment(media: p.media[i], overlayPng: overlays[i], seconds: p.secondsPerSlide, out: out, encoder: enc));
      parts.add(out);
      done++;
    }
    tick('card');
    final String cardOut = '${work.path}/seg_card.mp4';
    await _run(ReelCommands.card(png: cardPng, seconds: p.cardSeconds, out: cardOut, encoder: enc));
    parts.add(cardOut);
    done++;

    tick('join');
    final File list = File('${work.path}/list.txt')..writeAsStringSync(ReelCommands.concatList(parts));
    final String finalPath = '${work.path}/reel.mp4';
    await _run(ReelCommands.concat(listFile: list.path, out: finalPath));
    done++;
    progress?.call(1, 'done');
    final File f = File(finalPath);
    if (!f.existsSync() || f.lengthSync() < 10 * 1024) throw const ReelException('empty output');
    return f;
  }

  Future<void> _run(List<String> args) async {
    if (_cancelled) throw const ReelException('cancelled');
    final Session s = await FFmpegKit.executeWithArguments(args);
    final ReturnCode? rc = await s.getReturnCode();
    if (ReturnCode.isCancel(rc) || _cancelled) throw const ReelException('cancelled');
    if (!ReturnCode.isSuccess(rc)) {
      final String? logs = await s.getAllLogsAsString();
      final String tail = (logs ?? '').split('\n').where((String l) => l.trim().isNotEmpty).toList().reversed.take(4).toList().reversed.join(' | ');
      throw ReelException('ffmpeg failed', tail);
    }
  }
}
