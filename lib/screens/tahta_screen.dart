import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../app_state.dart';

class TahtaTerim {
  TahtaTerim(this.t, this.anlam, this.islev, this.ornek, this.madde);
  final String t, anlam, islev, ornek, madde;
}

class TahtaKonu {
  TahtaKonu(this.id, this.t, this.ic, this.renk, this.terimler);
  final String id, t, ic;
  final Color renk;
  final List<TahtaTerim> terimler;
}

class TahtaVeri {
  TahtaVeri(this.id, this.t, this.renk, this.konular);
  final String id, t;
  final Color renk;
  final List<TahtaKonu> konular;

  static Color _renk(String h) => Color(int.parse('FF${h.replaceAll('#', '')}', radix: 16));
  static List<TahtaVeri>? _cache;

  static Future<List<TahtaVeri>> load() async {
    if (_cache != null) return _cache!;
    final j = jsonDecode(await rootBundle.loadString('assets/content/tahta.json')) as Map<String, dynamic>;
    return _cache = [
      for (final b in j['b'] as List)
        TahtaVeri(b['id'] as String, b['t'] as String, _renk(b['c'] as String), [
          for (final k in b['k'] as List)
            TahtaKonu(k['id'] as String, k['t'] as String, k['ic'] as String, _renk(k['c'] as String), [
              for (final x in k['x'] as List) TahtaTerim(x['t'] as String, x['a'] as String, x['n'] as String, x['o'] as String, x['m'] as String),
            ]),
        ]),
    ];
  }
}

/// Beyaz tahta: fıkıh ve hadis konuları sırayla, yakınlaştır/uzaklaştır, terime dokun.
class TahtaScreen extends StatefulWidget {
  const TahtaScreen({super.key});

  @override
  State<TahtaScreen> createState() => _TahtaScreenState();
}

class _TahtaScreenState extends State<TahtaScreen> {
  final _ctl = TransformationController();
  final _key = GlobalKey();
  List<TahtaVeri>? _veri;
  int _sec = 0;
  Size? _viewport;
  bool _fitted = false;

  static const double _kolonW = 230;
  static const double _ok = 36;
  static const int _satirdaKonu = 4;
  static const double _tuvalW = _kolonW * _satirdaKonu + _ok * (_satirdaKonu - 1) + 48;

  @override
  void initState() {
    super.initState();
    TahtaVeri.load().then((v) {
      if (mounted) setState(() => _veri = v);
    });
  }

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  void _sigdir() {
    final box = _key.currentContext?.findRenderObject() as RenderBox?;
    final vp = _viewport;
    if (box == null || vp == null || !box.hasSize) return;
    final s = (vp.width / box.size.width).clamp(0.05, 1.0);
    final dx = (vp.width - box.size.width * s) / 2;
    _ctl.value = Matrix4.identity()
      ..translate(dx, 0.0)
      ..scale(s);
  }

  @override
  Widget build(BuildContext context) {
    final v = _veri;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Beyaz tahta'),
        actions: [
          IconButton(tooltip: 'Hepsini sığdır', icon: const Icon(Icons.fit_screen), onPressed: _sigdir),
        ],
      ),
      body: v == null
          ? const Center(child: CircularProgressIndicator())
          : Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                child: SegmentedButton<int>(
                  segments: [for (var i = 0; i < v.length; i++) ButtonSegment(value: i, label: Text(v[i].t))],
                  selected: {_sec},
                  onSelectionChanged: (s) => setState(() {
                    _sec = s.first;
                    _fitted = false;
                  }),
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 14),
                child: Text('İki parmakla yakınlaştır, kaydır. Bir terime dokun: anlamı, işe yaradığı yer ve örnek açılır.', style: TextStyle(fontSize: 12.5)),
              ),
              Expanded(
                child: LayoutBuilder(builder: (context, c) {
                  _viewport = Size(c.maxWidth, c.maxHeight);
                  if (!_fitted) {
                    _fitted = true;
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted) _sigdir();
                    });
                  }
                  return Container(
                    margin: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(color: const Color(0xFFB0B6BC), width: 3),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: InteractiveViewer(
                      transformationController: _ctl,
                      constrained: false,
                      minScale: 0.05,
                      maxScale: 4,
                      boundaryMargin: const EdgeInsets.all(400),
                      child: SizedBox(key: _key, width: _tuvalW, child: _tuval(v[_sec])),
                    ),
                  );
                }),
              ),
            ]),
    );
  }

  Widget _tuval(TahtaVeri b) {
    final satirlar = <List<TahtaKonu>>[];
    for (var i = 0; i < b.konular.length; i += _satirdaKonu) {
      satirlar.add(b.konular.sublist(i, (i + _satirdaKonu).clamp(0, b.konular.length)));
    }
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(b.t, style: TextStyle(fontSize: 44, fontWeight: FontWeight.w900, color: b.renk, letterSpacing: 2)),
        Container(height: 5, width: 220, margin: const EdgeInsets.only(top: 4, bottom: 18), color: b.renk),
        for (var r = 0; r < satirlar.length; r++) ...[
          IntrinsicHeight(
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              for (var i = 0; i < satirlar[r].length; i++) ...[
                SizedBox(width: _kolonW, child: _KonuKarti(satirlar[r][i], no: r * _satirdaKonu + i + 1)),
                if (i < _satirdaKonu - 1)
                  SizedBox(
                    width: _ok,
                    child: i < satirlar[r].length - 1
                        ? Icon(Icons.arrow_forward_rounded, size: 30, color: b.renk)
                        : null,
                  ),
              ],
            ]),
          ),
          if (r < satirlar.length - 1)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Align(alignment: Alignment.centerRight, child: Icon(Icons.subdirectory_arrow_left_rounded, size: 34, color: b.renk)),
            ),
        ],
      ]),
    );
  }
}

class _KonuKarti extends StatelessWidget {
  const _KonuKarti(this.k, {required this.no});
  final TahtaKonu k;
  final int no;

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
          color: k.renk.withOpacity(0.07),
          border: Border.all(color: k.renk, width: 3),
          borderRadius: BorderRadius.circular(14),
        ),
        padding: const EdgeInsets.all(10),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('${k.ic} ${k.t}', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: k.renk, height: 1.2)),
          const SizedBox(height: 8),
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final t in k.terimler)
              InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () => terimKartiAc(context, k, t),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: k.renk.withOpacity(0.55), width: 1.4),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(t.t, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF1B1B1B))),
                ),
              ),
          ]),
        ]),
      );
}

void terimKartiAc(BuildContext context, TahtaKonu k, TahtaTerim t) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (ctx) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Text(t.t, style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: k.renk)),
          Text('${k.ic} ${k.t}', style: const TextStyle(fontSize: 12.5, color: Colors.black54)),
          const SizedBox(height: 14),
          _blok('Anlamı', t.anlam, Icons.menu_book),
          _blok('Ne işe yarar?', t.islev, Icons.build_circle_outlined),
          _blok('Örnek', t.ornek, Icons.lightbulb_outline),
          if (t.madde.isNotEmpty && entryExists(t.madde)) ...[
            const SizedBox(height: 6),
            FilledButton.icon(
              icon: const Icon(Icons.open_in_new),
              label: const Text('Maddeyi aç (sahne, soru, not)'),
              onPressed: () {
                Navigator.of(ctx).pop();
                openEntry(context, t.madde);
              },
            ),
          ],
        ]),
      ),
    ),
  );
}

Widget _blok(String baslik, String metin, IconData ic) => Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(ic, size: 22, color: const Color(0xFF0F5C63)),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(baslik, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: Color(0xFF0F5C63))),
            Text(metin, style: const TextStyle(fontSize: 16, height: 1.4)),
          ]),
        ),
      ]),
    );
