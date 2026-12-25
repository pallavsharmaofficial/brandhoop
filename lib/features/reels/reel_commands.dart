import 'dart:io';

/// A photo or a video the person picked.
class ReelMedia {
  const ReelMedia(this.path, {this.isVideo = false});
  final String path;
  final bool isVideo;

  static const Set<String> _videoExt = <String>{'mp4', 'mov', 'm4v', 'webm', '3gp', 'mkv'};
  factory ReelMedia.fromPath(String path) {
    final int dot = path.lastIndexOf('.');
    final String ext = dot < 0 ? '' : path.substring(dot + 1).toLowerCase();
    return ReelMedia(path, isVideo: _videoExt.contains(ext));
  }
}

/// How the phone encodes H.264. The phone's own video chip is used, which is
/// fast and needs no extra codec library in the app.
class ReelEncoder {
  const ReelEncoder(this.name, this.args);
  final String name;
  final List<String> args;

  static const ReelEncoder hardware = ReelEncoder('h264_mediacodec', <String>['-c:v', 'h264_mediacodec', '-b:v', '7M']);
  static const ReelEncoder software = ReelEncoder('mpeg4', <String>['-c:v', 'mpeg4', '-q:v', '3', '-pix_fmt', 'yuv420p']);

  /// For tests and desktop checks.
  static const ReelEncoder x264 = ReelEncoder('libx264', <String>['-c:v', 'libx264', '-preset', 'ultrafast', '-crf', '23', '-pix_fmt', 'yuv420p']);
}

/// Builds the FFmpeg commands that turn pictures, clips and prepared overlay
/// images into a 1080 x 1920 reel. Kept free of any plugin so it can be unit
/// tested and the very same arguments run against a desktop FFmpeg.
class ReelCommands {
  const ReelCommands._();

  static const int width = 1080;
  static const int height = 1920;
  static const int fps = 30;

  /// Gentle zoom on photos, so a still never feels frozen.
  static const double zoomEnd = 0.08;

  /// A short dip in from black at each cut.
  static const double fadeIn = 0.18;

  static String _num(double v) => v.toStringAsFixed(3);

  /// The picture (or clip) filling the screen: scaled to cover, centred, cropped.
  static String _cover(bool isVideo, double seconds) {
    const String cover = 'scale=$width:$height:force_original_aspect_ratio=increase,crop=$width:$height,setsar=1';
    if (isVideo) return '$cover,fps=$fps';
    // Slow zoom: the picture grows a little while a fixed frame crops it back.
    final String d = _num(seconds);
    return '$cover,fps=$fps,'
        "scale=w='trunc($width*(1+$zoomEnd*t/$d)/2)*2':h=-2:eval=frame,"
        'crop=$width:$height';
  }

  /// One slide: the media, with its overlay picture on top.
  static List<String> segment({required ReelMedia media, required String overlayPng, required double seconds, required String out, ReelEncoder encoder = ReelEncoder.hardware}) {
    final String d = _num(seconds);
    return <String>[
      '-y',
      if (media.isVideo) ...<String>['-stream_loop', '-1', '-t', d, '-i', media.path] else ...<String>['-loop', '1', '-framerate', '$fps', '-t', d, '-i', media.path],
      '-loop',
      '1',
      '-framerate',
      '$fps',
      '-t',
      d,
      '-i',
      overlayPng,
      '-filter_complex',
      '[0:v]${_cover(media.isVideo, seconds)}[bg];'
          '[bg][1:v]overlay=0:0:format=auto,fade=t=in:st=0:d=${_num(fadeIn)},format=yuv420p[v]',
      '-map',
      '[v]',
      '-an',
      '-r',
      '$fps',
      ...encoder.args,
      '-t',
      d,
      out,
    ];
  }

  /// The closing card: a finished picture held for a few seconds.
  static List<String> card({required String png, required double seconds, required String out, ReelEncoder encoder = ReelEncoder.hardware}) {
    final String d = _num(seconds);
    return <String>[
      '-y',
      '-loop',
      '1',
      '-framerate',
      '$fps',
      '-t',
      d,
      '-i',
      png,
      '-vf',
      'scale=$width:$height,setsar=1,fps=$fps,fade=t=in:st=0:d=${_num(fadeIn)},format=yuv420p',
      '-an',
      '-r',
      '$fps',
      ...encoder.args,
      '-t',
      d,
      out,
    ];
  }

  /// Joins the finished slides without re-encoding.
  static List<String> concat({required String listFile, required String out}) => <String>['-y', '-f', 'concat', '-safe', '0', '-i', listFile, '-c', 'copy', '-movflags', '+faststart', out];

  /// The text file that the concat step reads.
  static String concatList(List<String> segments) => segments.map((String p) => "file '${p.replaceAll("'", r"'\''")}'").join('\n');

  /// Total length, for the progress bar and the summary.
  static double totalSeconds(int slides, double perSlide, double cardSeconds) => slides * perSlide + cardSeconds;

  /// Runs the same arguments against a desktop FFmpeg (tests only).
  static Future<ProcessResult> runOnDesktop(List<String> args) => Process.run('ffmpeg', <String>['-hide_banner', '-loglevel', 'error', ...args]);
}
