// Dil bölümü – Hikâyeler: kısa hikâyeler üç dilde; her kelimeye dokununca Türkçesi, açıklaması ve resmi.
import 'package:flutter/material.dart';

import '../dil.dart';
import '../dil_hikaye.dart';
import '../tts.dart';
import '../widgets/read_bar.dart';
import 'dil_screen.dart' show arapcaYazi;

const _krem = Color(0xFFFFFBF2);
const _baslikRengi = Color(0xFFD81B60);
const _dilRenk = [Color(0xFF2B5FA8), Color(0xFFB3402F), Color(0xFF3F7A3A)];

Future<void> _soyle(String metin, int dil) {
  final d = dilTanimlari[dil];
  return reader.sayPhrase(metin, d.voice, fallback: d.fallback);
}

class HikayelerScreen extends StatelessWidget {
  const HikayelerScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Hikâyeler')),
        body: FutureBuilder<List<Hikaye>>(
          future: Hikaye.yukle(),
          builder: (context, snap) {
            if (!snap.hasData) return const Center(child: CircularProgressIndicator());
            final l = snap.data!;
            return ListView(padding: const EdgeInsets.all(12), children: [
              const Text(
                'Kısa hikâyeler Boşnakça, İngilizce ve Arapça. Okurken bilmediğin kelimeye dokun: Türkçesi, gerekirse açıklaması ve resmi çıkar. 🔊 ile dinle.',
                style: TextStyle(fontSize: 13.5, height: 1.4),
              ),
              const SizedBox(height: 10),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 0.78,
                children: [
                  for (final h in l)
                    Card(
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => Navigator.push(context, MaterialPageRoute(settings: RouteSettings(name: 'hikaye:${h.id}'), builder: (_) => HikayeScreen(hikaye: h))),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                          Expanded(child: _Kapak(h: h, pad: 10)),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text('${h.ikon} ${h.baslik[0]}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                              Text('${h.baslik[2]} · ${h.cumleler.length} cümle', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: Colors.black54)),
                            ]),
                          ),
                        ]),
                      ),
                    ),
                ],
              ),
            ]);
          },
        ),
      );
}

class _Kapak extends StatelessWidget {
  final Hikaye h;
  final double pad;
  const _Kapak({required this.h, this.pad = 6});

  @override
  Widget build(BuildContext context) => Container(
        color: _krem,
        padding: EdgeInsets.all(pad),
        child: h.kapak.isEmpty ? Center(child: Text(h.ikon, style: const TextStyle(fontSize: 64))) : Image.asset(h.kapak, fit: BoxFit.contain),
      );
}

/// Seçili dil hikâyeler arasında hatırlanır (uygulama açık kaldıkça).
int _sonDil = 1;

class HikayeScreen extends StatefulWidget {
  final Hikaye hikaye;
  const HikayeScreen({super.key, required this.hikaye});

  @override
  State<HikayeScreen> createState() => _HikayeScreenState();
}

class _HikayeScreenState extends State<HikayeScreen> {
  int _dil = _sonDil; // 0 Boşnakça, 1 İngilizce, 2 Arapça, 3 üçü birden
  bool _hepsiTurkce = false;
  final Set<int> _acikTurkce = {};
  int _okunan = -1; // dinlenen cümle
  int _oturum = 0;

  Hikaye get h => widget.hikaye;

  @override
  void dispose() {
    _oturum++;
    if (_okunan >= 0) reader.stop();
    super.dispose();
  }

  Future<void> _hepsiniDinle() async {
    if (_okunan >= 0) {
      _oturum++;
      setState(() => _okunan = -1);
      await reader.stop();
      return;
    }
    final o = ++_oturum;
    final dil = _dil == 3 ? 1 : _dil;
    for (var i = 0; i < h.cumleler.length; i++) {
      if (!mounted || o != _oturum) return;
      setState(() => _okunan = i);
      await _soyle(h.cumleler[i].metin[dil], dil);
    }
    if (mounted && o == _oturum) setState(() => _okunan = -1);
  }

  @override
  Widget build(BuildContext context) => Readable(
        label: 'hikâyenin Türkçesi',
        items: () => [ReadItem(h.baslik[0], h.cumleler.map((c) => c.tr).join(' '))],
        child: Scaffold(
          backgroundColor: _krem,
          appBar: AppBar(
            backgroundColor: _krem,
            title: Text('${h.ikon} ${h.baslik[0]}'),
            actions: [
              IconButton(
                tooltip: _hepsiTurkce ? 'Türkçeleri gizle' : 'Bütün cümlelerin Türkçesi',
                icon: Icon(_hepsiTurkce ? Icons.translate : Icons.translate_outlined),
                onPressed: () => setState(() {
                  _hepsiTurkce = !_hepsiTurkce;
                  _acikTurkce.clear();
                }),
              ),
              IconButton(
                tooltip: _okunan >= 0 ? 'Durdur' : 'Hikâyeyi dinle',
                icon: Icon(_okunan >= 0 ? Icons.stop_circle : Icons.play_circle),
                onPressed: _hepsiniDinle,
              ),
            ],
          ),
          body: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 32), children: [
            SizedBox(height: 190, child: _Kapak(h: h)),
            const SizedBox(height: 8),
            Center(
              child: Text(
                _dil == 3 ? h.baslik[2] : h.baslik[_dil + 1],
                textAlign: TextAlign.center,
                textDirection: _dil == 2 ? TextDirection.rtl : TextDirection.ltr,
                style: _dil == 2 ? arapcaYazi.copyWith(color: _baslikRengi, fontSize: 32) : const TextStyle(fontSize: 30, fontWeight: FontWeight.w900, color: _baslikRengi),
              ),
            ),
            Center(child: Text(h.baslik[0], style: const TextStyle(fontSize: 13, color: Colors.black54))),
            const SizedBox(height: 10),
            SegmentedButton<int>(
              showSelectedIcon: false,
              segments: [
                for (var i = 0; i < 3; i++) ButtonSegment(value: i, label: Text('${dilTanimlari[i].flag} ${['Boş.', 'İng.', 'Arap.'][i]}')),
                const ButtonSegment(value: 3, label: Text('Üçü')),
              ],
              selected: {_dil},
              onSelectionChanged: (s) => setState(() => _dil = _sonDil = s.first),
            ),
            const SizedBox(height: 6),
            const Text('Kelimeye dokun: Türkçesi çıkar. TR: cümlenin Türkçesi. 🔊: dinle.', style: TextStyle(fontSize: 12, color: Colors.black54)),
            const SizedBox(height: 6),
            for (var i = 0; i < h.cumleler.length; i++) _cumle(context, i),
          ]),
        ),
      );

  Widget _cumle(BuildContext context, int i) {
    final c = h.cumleler[i];
    final turkce = _hepsiTurkce || _acikTurkce.contains(i);
    final diller = _dil == 3 ? const [0, 1, 2] : [_dil];
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.fromLTRB(10, 6, 4, 8),
      decoration: BoxDecoration(
        color: _okunan == i ? const Color(0xFFFFF0C2) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0x14000000)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (final d in diller)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (_dil == 3) Padding(padding: const EdgeInsets.only(top: 6, right: 6), child: Text(dilTanimlari[d].flag, style: const TextStyle(fontSize: 16))),
              Expanded(child: KelimeSatiri(kelimeler: c.kelimeler[d], dil: d, cumle: c)),
              IconButton(visualDensity: VisualDensity.compact, tooltip: 'Dinle', icon: Icon(Icons.volume_up, size: 20, color: _dilRenk[d]), onPressed: () => _soyle(c.metin[d], d)),
            ]),
          ),
        _resimler(context, c, diller),
        Row(children: [
          if (turkce)
            Expanded(
              child: Text('🇹🇷 ${c.tr}', style: const TextStyle(fontSize: 15, fontStyle: FontStyle.italic, color: Color(0xFF555555), height: 1.35)),
            )
          else
            const Spacer(),
          if (!_hepsiTurkce)
            TextButton(
              style: TextButton.styleFrom(visualDensity: VisualDensity.compact, minimumSize: const Size(40, 30)),
              onPressed: () => setState(() => turkce ? _acikTurkce.remove(i) : _acikTurkce.add(i)),
              child: Text(turkce ? 'gizle' : 'TR', style: const TextStyle(fontWeight: FontWeight.w800)),
            ),
        ]),
      ]),
    );
  }

  /// Cümledeki resimli kelimeler: küçük resimler (dokununca kelime penceresi).
  Widget _resimler(BuildContext context, HCumle c, List<int> diller) {
    final d = diller.first;
    final goruldu = <String>{};
    final l = [
      for (final k in c.kelimeler[d])
        if (k.r.isNotEmpty && goruldu.add(k.r)) k,
    ];
    if (l.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 2, bottom: 2),
      child: Wrap(spacing: 6, runSpacing: 6, textDirection: d == 2 ? TextDirection.rtl : TextDirection.ltr, children: [
        for (final k in l)
          InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () => kelimePenceresi(context, k, d, c),
            child: Container(
              width: 46,
              height: 46,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(color: _krem, borderRadius: BorderRadius.circular(8), border: Border.all(color: const Color(0x22000000))),
              child: Image.asset(k.r, fit: BoxFit.contain),
            ),
          ),
      ]),
    );
  }
}

/// Bir cümlenin kelimeleri; her kelime dokunulabilir.
class KelimeSatiri extends StatelessWidget {
  final List<HKelime> kelimeler;
  final int dil;
  final HCumle cumle;
  const KelimeSatiri({super.key, required this.kelimeler, required this.dil, required this.cumle});

  @override
  Widget build(BuildContext context) {
    final ar = dil == 2;
    final stil = ar ? arapcaYazi.copyWith(fontSize: 27) : const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, height: 1.35, color: Color(0xFF1E2430));
    return Wrap(
      textDirection: ar ? TextDirection.rtl : TextDirection.ltr,
      spacing: ar ? 6 : 5,
      runSpacing: 2,
      children: [
        for (final k in kelimeler)
          InkWell(
            borderRadius: BorderRadius.circular(6),
            onTap: k.anlamli ? () => kelimePenceresi(context, k, dil, cumle) : null,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 1, vertical: 1),
              child: Text(k.w, textDirection: ar ? TextDirection.rtl : TextDirection.ltr, style: stil),
            ),
          ),
      ],
    );
  }
}

/// Kelimeye dokununca: kelime, Türkçesi, açıklaması, (Arapçada) ek–gövde parçaları, resmi, dinleme.
Future<void> kelimePenceresi(BuildContext context, HKelime k, int dil, HCumle c) {
  final ar = dil == 2;
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.8),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Text(dilTanimlari[dil].flag, style: const TextStyle(fontSize: 22)),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                k.yalin,
                textDirection: ar ? TextDirection.rtl : TextDirection.ltr,
                style: ar ? arapcaYazi.copyWith(fontSize: 34) : const TextStyle(fontSize: 28, fontWeight: FontWeight.w900),
              ),
            ),
            IconButton.filledTonal(tooltip: 'Dinle', icon: const Icon(Icons.volume_up), onPressed: () => _soyle(k.yalin, dil)),
          ]),
          const SizedBox(height: 6),
          Text(k.g, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800, color: Color(0xFF0F5C63))),
          if (k.p.length > 1) ...[
            const SizedBox(height: 8),
            Wrap(spacing: 6, runSpacing: 6, textDirection: TextDirection.rtl, children: [
              for (final p in k.p)
                Container(
                  padding: const EdgeInsets.fromLTRB(10, 2, 10, 4),
                  decoration: BoxDecoration(color: const Color(0x143F7A3A), borderRadius: BorderRadius.circular(10)),
                  child: Column(children: [
                    Text(p.$1, textDirection: TextDirection.rtl, style: arapcaYazi.copyWith(fontSize: 24, height: 1.7)),
                    Text(p.$2, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                  ]),
                ),
            ]),
          ],
          if (k.n.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(k.n, style: const TextStyle(fontSize: 15, height: 1.4), textDirection: TextDirection.ltr),
          ],
          if (k.r.isNotEmpty) ...[
            const SizedBox(height: 10),
            Center(
              child: Container(
                width: 150,
                height: 150,
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: _krem, borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFF8D6E63), width: 1.4)),
                child: Image.asset(k.r, fit: BoxFit.contain),
              ),
            ),
          ],
          const Divider(height: 24),
          Text('Cümlenin Türkçesi', style: TextStyle(fontSize: 12, color: Colors.black.withValues(alpha: 0.55), fontWeight: FontWeight.w700)),
          Text(c.tr, style: const TextStyle(fontSize: 15.5, fontStyle: FontStyle.italic, height: 1.35)),
        ]),
      ),
    ),
  );
}
