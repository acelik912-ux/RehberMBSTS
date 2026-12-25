import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:video_player/video_player.dart';

/// Kudsî hadis konusuna bağlı kısa görsel ders.
/// Video sessizdir; anlatım uygulamanın Türkçe TTS motoruyla okunur.
class KudsiVideoDers extends StatefulWidget {
  const KudsiVideoDers({super.key});

  @override
  State<KudsiVideoDers> createState() => _KudsiVideoDersState();
}

class _KudsiVideoDersState extends State<KudsiVideoDers> {
  late final VideoPlayerController _video;
  final FlutterTts _tts = FlutterTts();
  bool _hazir = false;
  bool _hata = false;
  bool _seslendiriyor = false;

  static const _anlatim =
      'Kudsî hadis, manası Allah’a, lafzı Peygamberimize ait olan hadistir. '
      'Merfû, Peygamberimize nispet edilen söz, fiil veya takrirdir. '
      'Mevkûf, sahabeye ait söz veya fiildir. '
      'Maktû ise tâbiûna ait söz veya fiildir. '
      'Unutma: Kudsî hadis Kur’an değildir ve sırf kudsî olması sahih olduğu anlamına gelmez.';

  @override
  void initState() {
    super.initState();
    _video = VideoPlayerController.asset('assets/videos/kudsi_hadis_dersi.mp4')
      ..initialize().then((_) {
        if (mounted) setState(() => _hazir = true);
      }).catchError((_) {
        if (mounted) setState(() => _hata = true);
      });
    _video.setLooping(false);
    _tts.setLanguage('tr-TR');
    _tts.setSpeechRate(0.48);
    _video.addListener(_videoChanged);
  }

  void _videoChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _oynat() async {
    if (!_hazir) return;
    if (_video.value.isPlaying) {
      await _video.pause();
      await _tts.stop();
      if (mounted) setState(() => _seslendiriyor = false);
      return;
    }
    if (_video.value.position >= _video.value.duration) {
      await _video.seekTo(Duration.zero);
    }
    await _video.play();
    if (!_seslendiriyor) {
      _seslendiriyor = true;
      await _tts.speak(_anlatim);
      _seslendiriyor = false;
    }
  }

  @override
  void dispose() {
    _video.removeListener(_videoChanged);
    _video.dispose();
    _tts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Card(
        margin: const EdgeInsets.only(top: 12, bottom: 12),
        clipBehavior: Clip.antiAlias,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            color: const Color(0xFF173F33),
            child: const Row(children: [
              Icon(Icons.play_circle_fill, color: Color(0xFFE7C66A)),
              SizedBox(width: 8),
              Expanded(child: Text('Kısa görsel ders · 4 hadis türü',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800))),
            ]),
          ),
          AspectRatio(
            aspectRatio: 9 / 16,
            child: _hata
                ? const Center(child: Text('Video yüklenemedi.'))
                : !_hazir
                    ? const Center(child: CircularProgressIndicator())
                    : Stack(alignment: Alignment.center, children: [
                        VideoPlayer(_video),
                        IconButton.filledTonal(
                          iconSize: 42,
                          onPressed: _oynat,
                          icon: Icon(_video.value.isPlaying ? Icons.pause : Icons.play_arrow),
                        ),
                        Positioned(
                          left: 10, right: 10, bottom: 8,
                          child: VideoProgressIndicator(_video, allowScrubbing: true,
                              colors: const VideoProgressColors(
                                playedColor: Color(0xFFE7C66A),
                                bufferedColor: Colors.white54,
                                backgroundColor: Colors.white24,
                              )),
                        ),
                      ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Hatırlama kodu', style: TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              const Text('Allah → Peygamber → Sahabe → Tâbiûn',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Color(0xFF173F33))),
              const SizedBox(height: 5),
              const Text('Kudsî · Merfû · Mevkûf · Maktû',
                  style: TextStyle(fontSize: 13, color: Colors.black87)),
              if (_hazir)
                TextButton.icon(
                  onPressed: () async {
                    await _video.seekTo(Duration.zero);
                    await _video.pause();
                    await _tts.stop();
                    if (mounted) setState(() => _seslendiriyor = false);
                  },
                  icon: const Icon(Icons.replay),
                  label: const Text('Baştan başlat'),
                ),
            ]),
          ),
        ]),
      );
}
