import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';

import '../../app/theme.dart';
import '../../l10n/l10n.dart';
import 'reel_commands.dart';
import 'reel_concepts.dart';
import 'reel_maker.dart';
import 'reel_overlay.dart';
import 'reel_trends.dart';

/// Makes a vertical reel from the person's own photos and clips, in the
/// shop's colours with the faint Brandhoop logo on every frame. It runs
/// on the phone: nothing is uploaded and no account is needed.
class ReelMakerScreen extends StatefulWidget {
  const ReelMakerScreen({super.key, this.maker});

  /// Replaced in tests.
  final ReelMaker? maker;

  @override
  State<ReelMakerScreen> createState() => _ReelMakerScreenState();
}

enum _Step { idea, media, making, done }

class _ReelMakerScreenState extends State<ReelMakerScreen> {
  late final ReelMaker _maker = widget.maker ?? ReelMaker();
  final TextEditingController _name = TextEditingController();
  final TextEditingController _price = TextEditingController();
  final TextEditingController _offer = TextEditingController();
  final ImagePicker _picker = ImagePicker();

  _Step _step = _Step.idea;
  ReelTrends? _trends;
  ReelConcept _concept = ReelConcepts.all.first;
  ReelTrend? _trend;
  final List<ReelMedia> _media = <ReelMedia>[];
  double _progress = 0;
  String? _error;
  ReelResult? _result;
  ReelScript? _script;
  VideoPlayerController? _video;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((SharedPreferences p) => ReelTrends.load(p)).then((ReelTrends t) {
      if (mounted) setState(() => _trends = t);
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    _offer.dispose();
    _video?.dispose();
    super.dispose();
  }

  ReelFill get _fill => ReelFill(name: _name.text, price: _price.text, offer: _offer.text);

  Future<void> _pick() async {
    try {
      final List<XFile> files = await _picker.pickMultipleMedia(limit: _concept.maxMedia - _media.length);
      if (files.isEmpty) return;
      setState(() {
        for (final XFile f in files) {
          if (_media.length < _concept.maxMedia) _media.add(ReelMedia.fromPath(f.path));
        }
      });
    } catch (_) {
      if (mounted) setState(() => _error = context.isHindi ? 'फ़ोटो नहीं खुल पाईं। गैलरी की इजाज़त देकर दोबारा कोशिश करें।' : 'Could not open photos. Allow gallery access and try again.');
    }
  }

  Future<void> _make() async {
    final ReelScript script = ReelScript.build(_concept, _fill, _media.length, hookOverride: _trend?.hook, extraTags: _trend?.hashtags ?? const <String>[]);
    setState(() {
      _step = _Step.making;
      _progress = 0;
      _error = null;
      _script = script;
    });
    try {
      final String? badge = _price.text.trim().isEmpty ? null : (_price.text.trim().startsWith('₹') ? _price.text.trim() : '₹${_price.text.trim()}');
      final ReelResult r = await _maker.make(
        ReelProject(media: List<ReelMedia>.of(_media), slideTexts: script.slides, badge: badge, secondsPerSlide: _concept.secondsPerSlide),
        progress: (double p, String _) {
          if (mounted) setState(() => _progress = p);
        },
      );
      await _video?.dispose();
      final VideoPlayerController v = VideoPlayerController.file(r.file);
      await v.initialize();
      await v.setLooping(true);
      await v.play();
      if (!mounted) return;
      setState(() {
        _result = r;
        _video = v;
        _step = _Step.done;
      });
    } on ReelException catch (e) {
      if (!mounted) return;
      setState(() {
        _step = _Step.media;
        _error = e.message == 'cancelled' ? null : (context.isHindi ? 'रील नहीं बन पाई। कम या छोटी क्लिप लेकर दोबारा कोशिश करें।' : 'Could not make the reel. Try fewer or shorter clips.');
      });
      debugPrint('Reel failed: $e');
    }
  }

  Future<void> _share() async {
    final ReelResult? r = _result;
    if (r == null) return;
    await Clipboard.setData(ClipboardData(text: _script?.caption ?? ''));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.isHindi ? 'कैप्शन कॉपी हो गया। Instagram में चिपकाओ।' : 'Caption copied. Paste it in Instagram.')));
    await SharePlus.instance.share(
      ShareParams(
        files: <XFile>[XFile(r.file.path, mimeType: 'video/mp4')],
        text: _script?.caption,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool hi = context.isHindi;
    return PopScope(
      canPop: _step != _Step.making,
      child: Scaffold(
        appBar: AppBar(title: Text(hi ? 'रील मेकर' : 'Reel maker')),
        body: SafeArea(
          child: switch (_step) {
            _Step.idea => _idea(hi),
            _Step.media => _mediaStep(hi),
            _Step.making => _making(hi),
            _Step.done => _done(hi),
          },
        ),
      ),
    );
  }

  Widget _idea(bool hi) {
    final ReelTrends? t = _trends;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        Text(hi ? 'पहले आइडिया चुनो' : 'Pick an idea first', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
        const SizedBox(height: 4),
        Text(hi ? 'हर रील में हल्का Brandhoop लोगो अपने आप लग जाता है।' : 'Every reel gets the faint Brandhoop logo automatically.'),
        if (t != null && t.items.isNotEmpty) ...<Widget>[
          const SizedBox(height: 16),
          Row(
            children: <Widget>[
              const Icon(Icons.local_fire_department, color: Color(0xFFFF6A00)),
              const SizedBox(width: 6),
              Expanded(
                child: Text(hi ? 'इस हफ़्ते के ट्रेंड' : 'Trending this week', style: const TextStyle(fontWeight: FontWeight.w900)),
              ),
              if (t.updated.isNotEmpty) Text(t.isAi ? 'AI · ${t.updated}' : t.updated, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
          const SizedBox(height: 8),
          for (final ReelTrend x in t.items)
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(color: _trend?.id == x.id ? BrandColors.saffron : Colors.transparent, width: 2),
              ),
              child: ListTile(
                title: Text(x.title(hi), style: const TextStyle(fontWeight: FontWeight.w800)),
                subtitle: Text(x.why(hi)),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => setState(() {
                  _trend = x;
                  _concept = ReelConcepts.byId(x.conceptId);
                  _step = _Step.media;
                }),
              ),
            ),
          for (final ReelTips tip in t.tips.take(3))
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text('• ${tip.text(hi)}', style: Theme.of(context).textTheme.bodySmall),
            ),
        ],
        const SizedBox(height: 16),
        Text(hi ? 'या अपना फ़ॉर्मैट चुनो' : 'Or choose a format', style: const TextStyle(fontWeight: FontWeight.w900)),
        const SizedBox(height: 8),
        for (final ReelConcept c in ReelConcepts.all)
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              title: Text(c.title(hi), style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text(c.why(hi)),
              onTap: () => setState(() {
                _trend = null;
                _concept = c;
                _step = _Step.media;
              }),
            ),
          ),
      ],
    );
  }

  Widget _mediaStep(bool hi) {
    final bool ready = _media.length >= _concept.minMedia;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        Row(
          children: <Widget>[
            IconButton(onPressed: () => setState(() => _step = _Step.idea), icon: const Icon(Icons.arrow_back)),
            Expanded(
              child: Text(_trend?.title(hi) ?? _concept.title(hi), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          hi
              ? '${_concept.minMedia} से ${_concept.maxMedia} फ़ोटो या वीडियो चुनो (अभी ${_media.length})'
              : 'Choose ${_concept.minMedia} to ${_concept.maxMedia} photos or videos (now ${_media.length})',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 120,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: <Widget>[
              for (int i = 0; i < _media.length; i++)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Stack(
                    children: <Widget>[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: SizedBox(
                          width: 90,
                          height: 120,
                          child: _media[i].isVideo
                              ? const ColoredBox(
                                  color: Colors.black87,
                                  child: Center(child: Icon(Icons.videocam, color: Colors.white)),
                                )
                              : Image.file(
                                  File(_media[i].path),
                                  fit: BoxFit.cover,
                                  cacheWidth: 240,
                                  errorBuilder: (_, _, _) => const ColoredBox(color: Colors.black12),
                                ),
                        ),
                      ),
                      Positioned(
                        left: 4,
                        top: 4,
                        child: CircleAvatar(
                          radius: 11,
                          backgroundColor: Colors.black54,
                          child: Text('${i + 1}', style: const TextStyle(color: Colors.white, fontSize: 12)),
                        ),
                      ),
                      Positioned(
                        right: 0,
                        top: 0,
                        child: GestureDetector(
                          onTap: () => setState(() => _media.removeAt(i)),
                          child: const CircleAvatar(
                            radius: 12,
                            backgroundColor: Colors.black54,
                            child: Icon(Icons.close, size: 14, color: Colors.white),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              if (_media.length < _concept.maxMedia)
                InkWell(
                  onTap: _pick,
                  child: Container(
                    width: 90,
                    height: 120,
                    decoration: BoxDecoration(
                      border: Border.all(color: BrandColors.saffron, width: 2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.add_photo_alternate_outlined, size: 32, color: BrandColors.saffron),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Text(
          hi ? 'जैसे क्रम में चुनोगे, वैसे ही दिखेंगी। असली दुकान की सादी फ़ोटो-वीडियो ज़्यादा भरोसा बनाती हैं।' : 'They play in the order you pick. Real, plain shop footage builds the most trust.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _name,
          decoration: InputDecoration(labelText: hi ? 'फ़ोन / प्रोडक्ट का नाम' : 'Phone / product name', hintText: 'realme C83 5G'),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _price,
          decoration: InputDecoration(labelText: hi ? 'दाम (ज़रूरी हो तो)' : 'Price (if needed)', hintText: '23,999'),
          keyboardType: TextInputType.text,
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _offer,
          decoration: InputDecoration(labelText: hi ? 'ऑफ़र / गिफ़्ट' : 'Offer / gift', hintText: hi ? 'पर्ची उठाओ, इनाम पक्का' : 'Free gift on every phone'),
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error, fontWeight: FontWeight.w700),
            ),
          ),
        const SizedBox(height: 20),
        FilledButton.icon(
          onPressed: ready ? _make : null,
          icon: const Icon(Icons.movie_creation_outlined),
          label: Text(ready ? (hi ? 'रील बनाओ' : 'Make the reel') : (hi ? 'पहले ${_concept.minMedia - _media.length} और चुनो' : 'Add ${_concept.minMedia - _media.length} more')),
        ),
      ],
    );
  }

  Widget _making(bool hi) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const Icon(Icons.movie_creation, size: 56, color: BrandColors.saffron),
          const SizedBox(height: 16),
          Text(hi ? 'रील बन रही है…' : 'Making your reel…', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
          const SizedBox(height: 12),
          LinearProgressIndicator(value: _progress <= 0 ? null : _progress),
          const SizedBox(height: 8),
          Text(hi ? 'फ़ोन पर ही बन रही है। ऐप बंद मत करना।' : 'Made on your phone. Keep the app open.'),
          const SizedBox(height: 16),
          TextButton(
            onPressed: () {
              _maker.cancel();
            },
            child: Text(hi ? 'रोको' : 'Cancel'),
          ),
        ],
      ),
    ),
  );

  Widget _done(bool hi) {
    final VideoPlayerController? v = _video;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        if (v != null && v.value.isInitialized)
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 460),
              child: AspectRatio(
                aspectRatio: v.value.aspectRatio,
                child: ClipRRect(borderRadius: BorderRadius.circular(16), child: VideoPlayer(v)),
              ),
            ),
          ),
        const SizedBox(height: 12),
        Text(
          hi ? 'रील तैयार है (${_result?.seconds.toStringAsFixed(0)} सेकंड)' : 'Reel ready (${_result?.seconds.toStringAsFixed(0)} sec)',
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(onPressed: _share, icon: const Icon(Icons.share), label: Text(hi ? 'Instagram / WhatsApp पर भेजो' : 'Share to Instagram / WhatsApp')),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: _script?.caption ?? ''));
            if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(hi ? 'कैप्शन कॉपी हो गया' : 'Caption copied')));
          },
          icon: const Icon(Icons.copy),
          label: Text(hi ? 'कैप्शन + हैशटैग कॉपी करो' : 'Copy caption + hashtags'),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(padding: const EdgeInsets.all(12), child: SelectableText(_script?.caption ?? '')),
        ),
        const SizedBox(height: 8),
        Card(
          child: ListTile(
            leading: const Icon(Icons.music_note),
            title: Text(hi ? 'गाना कैसे जोड़ें' : 'Adding a song'),
            subtitle: Text(_trend?.audio.isNotEmpty == true ? _trend!.audio : _concept.audioTip),
          ),
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: () async {
            await _video?.pause();
            if (mounted) setState(() => _step = _Step.media);
          },
          child: Text(hi ? 'बदलकर फिर से बनाओ' : 'Change and make again'),
        ),
        Text('${_result?.encoder ?? ''} · ${ReelCommands.width}×${ReelCommands.height} · ${ReelOverlay.watermarkOpacity.toStringAsFixed(2)}', style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}
