// Konu haritası (aşama 1): 8 alan, 66 alt konu; ön koşul, sonra, ilişkili ve karşılaştırılacak bağlar.
// Veri: assets/content/konu_agaci.json, soru_konu.json, soru_kume.json, karisan.json (tool/konu_analiz.py).
import 'dart:math';

import 'package:flutter/material.dart';

import '../app_state.dart';
import '../content.dart';
import '../konu.dart';
import 'sinavlar_screen.dart' show sinavYukle;

void konuAc(BuildContext context, String id) => Navigator.push(
      context,
      MaterialPageRoute(settings: RouteSettings(name: 'konu:$id'), builder: (_) => KonuScreen(id: id)),
    );

/// Alan kimliğinden Area (renk, ad). Konu ağacında mezhep ve dinler de ayrı alandır.
Area _alan(String id) => areaById(id);

class KonuHaritasiScreen extends StatefulWidget {
  final String alan;
  const KonuHaritasiScreen({super.key, this.alan = 'fikih'});

  @override
  State<KonuHaritasiScreen> createState() => _KonuHaritasiScreenState();
}

class _KonuHaritasiScreenState extends State<KonuHaritasiScreen> {
  late String _alanId = widget.alan;
  String? _secili;
  bool _liste = false;

  @override
  void didUpdateWidget(covariant KonuHaritasiScreen old) {
    super.didUpdateWidget(old);
    if (old.alan != widget.alan) {
      _alanId = widget.alan;
      _secili = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Konu haritası', style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          IconButton(
            tooltip: _liste ? 'Harita görünümü' : 'Sıra görünümü',
            icon: Icon(_liste ? Icons.account_tree_outlined : Icons.format_list_numbered),
            onPressed: () => setState(() => _liste = !_liste),
          ),
        ],
      ),
      body: FutureBuilder<KonuAgaci>(
        future: KonuAgaci.yukle(),
        initialData: KonuAgaci.hazir,
        builder: (context, snap) {
          final agac = snap.data;
          if (agac == null) return const Center(child: CircularProgressIndicator());
          final konular = agac.alanKonulari(_alanId);
          final secili = _secili == null ? null : agac.konu(_secili!);
          return Column(children: [
            SizedBox(
              height: 52,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                children: [
                  for (final id in agac.alanSirasi.keys)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        label: Text(_alan(id).name),
                        selected: id == _alanId,
                        selectedColor: _alan(id).color.withValues(alpha: 0.22),
                        onSelected: (_) => setState(() {
                          _alanId = id;
                          _secili = null;
                        }),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: _liste
                  ? _SiraListesi(agac: agac, konular: konular)
                  : _Harita(
                      agac: agac,
                      konular: konular,
                      secili: _secili,
                      onSec: (id) => setState(() => _secili = _secili == id ? null : id),
                    ),
            ),
            if (!_liste && secili != null) _SeciliPanel(agac: agac, konu: secili, onKapat: () => setState(() => _secili = null)),
          ]);
        },
      ),
    );
  }
}

/// Öğrenme sırasıyla numaralı liste.
class _SiraListesi extends StatelessWidget {
  final KonuAgaci agac;
  final List<Konu> konular;
  const _SiraListesi({required this.agac, required this.konular});

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
      itemCount: konular.length,
      itemBuilder: (context, i) {
        final k = konular[i];
        final renk = _alan(k.alan).color;
        final once = [for (final o in k.onKosul) agac.konu(o)?.ad ?? o];
        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: ListTile(
            leading: CircleAvatar(backgroundColor: renk, foregroundColor: Colors.white, child: Text('${i + 1}')),
            title: Text(k.ad, style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text([
              '${k.soruSayisi} soru · ${k.maddeler.length} madde',
              if (once.isNotEmpty) 'Önce: ${once.join(', ')}',
            ].join('\n')),
            isThreeLine: once.isNotEmpty,
            trailing: const Icon(Icons.chevron_right),
            onTap: () => konuAc(context, k.id),
          ),
        );
      },
    );
  }
}

/// Basamaklı harita: her basamak, ön koşulları bir önceki basamaklarda olan konulardır.
/// Çizgiler ön koşul bağlarıdır; seçili konunun bağları vurgulanır.
class _Harita extends StatefulWidget {
  final KonuAgaci agac;
  final List<Konu> konular;
  final String? secili;
  final ValueChanged<String> onSec;
  const _Harita({required this.agac, required this.konular, required this.secili, required this.onSec});

  @override
  State<_Harita> createState() => _HaritaState();
}

class _HaritaState extends State<_Harita> {
  final _tuval = GlobalKey();
  final _anahtar = <String, GlobalKey>{};

  GlobalKey _k(String id) => _anahtar.putIfAbsent(id, GlobalKey.new);

  /// Alan içindeki en uzun ön koşul zinciri (0 = başlangıç).
  Map<String, int> _basamaklar() {
    final ids = {for (final k in widget.konular) k.id};
    final b = <String, int>{};
    int hesap(String id, Set<String> yol) {
      if (b.containsKey(id)) return b[id]!;
      if (!yol.add(id)) return 0; // döngü olmamalı; derleme engelliyor
      final k = widget.agac.konu(id)!;
      var m = 0;
      for (final o in k.onKosul.where(ids.contains)) {
        m = max(m, hesap(o, yol) + 1);
      }
      return b[id] = m;
    }

    for (final k in widget.konular) {
      hesap(k.id, {});
    }
    return b;
  }

  @override
  Widget build(BuildContext context) {
    final b = _basamaklar();
    final enCok = b.values.fold(0, max);
    final renk = _alan(widget.konular.isEmpty ? 'fikih' : widget.konular.first.alan).color;
    final sec = widget.secili == null ? null : widget.agac.konu(widget.secili!);
    final once = {...?sec?.onKosul};
    final sonra = {...?sec?.sonra};
    final kars = {...?sec?.karsilastir};
    final disOn = [
      for (final k in widget.konular)
        for (final o in k.onKosul)
          if (widget.agac.konu(o)?.alan != k.alan) (k, widget.agac.konu(o)!),
    ];
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
      child: CustomPaint(
        key: _tuval,
        painter: _CizgiBoyasi(
          tuval: _tuval,
          anahtar: _anahtar,
          konular: widget.konular,
          agac: widget.agac,
          secili: widget.secili,
          renk: renk,
          cizgi: Theme.of(context).colorScheme.outlineVariant,
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: Text('Yukarıdan aşağı öğrenme basamakları. Çizgi: ön koşul. Bir konuya dokun; neyin önce, neyin sonra geldiği vurgulanır.',
                style: TextStyle(fontSize: 12.5, color: Colors.black54)),
          ),
          for (var s = 0; s <= enCok; s++) ...[
            Padding(
              padding: const EdgeInsets.only(top: 6, bottom: 4),
              child: Text('Basamak ${s + 1}', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: renk)),
            ),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final k in widget.konular.where((k) => b[k.id] == s))
                  _Dugum(
                    key: _k(k.id),
                    konu: k,
                    renk: renk,
                    durum: k.id == widget.secili
                        ? _Durum.secili
                        : once.contains(k.id)
                            ? _Durum.once
                            : sonra.contains(k.id)
                                ? _Durum.sonra
                                : kars.contains(k.id)
                                    ? _Durum.kars
                                    : (sec == null ? _Durum.normal : _Durum.soluk),
                    onTap: () => widget.onSec(k.id),
                  ),
              ],
            ),
            const SizedBox(height: 22),
          ],
          if (disOn.isNotEmpty) ...[
            const Text('Başka alandan ön koşullar', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            for (final (k, o) in disOn)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: InkWell(
                  onTap: () => konuAc(context, o.id),
                  child: Text('• ${k.ad} ← ${_alan(o.alan).name}: ${o.ad}', style: const TextStyle(fontSize: 13)),
                ),
              ),
          ],
          const SizedBox(height: 8),
          const _Lejant(),
        ]),
      ),
    );
  }
}

enum _Durum { normal, secili, once, sonra, kars, soluk }

class _Dugum extends StatelessWidget {
  final Konu konu;
  final Color renk;
  final _Durum durum;
  final VoidCallback onTap;
  const _Dugum({super.key, required this.konu, required this.renk, required this.durum, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final w = (MediaQuery.of(context).size.width - 24 - 10) / 2;
    final cs = Theme.of(context).colorScheme;
    final (Color zemin, Color kenar, String? rozet) = switch (durum) {
      _Durum.secili => (renk.withValues(alpha: 0.20), renk, null),
      _Durum.once => (const Color(0xFFFFF3E0), const Color(0xFFE08A00), 'önce'),
      _Durum.sonra => (const Color(0xFFE8F5E9), const Color(0xFF2E7D32), 'sonra'),
      _Durum.kars => (const Color(0xFFF3E5F5), const Color(0xFF7B1FA2), 'karşılaştır'),
      _Durum.soluk => (cs.surface, cs.outlineVariant.withValues(alpha: 0.5), null),
      _Durum.normal => (cs.surface, cs.outlineVariant, null),
    };
    return Opacity(
      opacity: durum == _Durum.soluk ? 0.45 : 1,
      child: SizedBox(
        width: max(140, min(w, 220)),
        child: Material(
          color: zemin,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: kenar, width: durum == _Durum.secili ? 2 : 1.2)),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(konu.ad, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, height: 1.2)),
                const SizedBox(height: 4),
                Row(children: [
                  Flexible(child: Text('${konu.soruSayisi} soru', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5, color: Colors.black54))),
                  if (rozet != null) ...[
                    const SizedBox(width: 6),
                    Flexible(child: Text(rozet, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.end, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: kenar))),
                  ],
                ]),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

/// Ön koşul çizgileri: ön koşulun alt ortasından konunun üst ortasına.
class _CizgiBoyasi extends CustomPainter {
  final GlobalKey tuval;
  final Map<String, GlobalKey> anahtar;
  final List<Konu> konular;
  final KonuAgaci agac;
  final String? secili;
  final Color renk, cizgi;
  _CizgiBoyasi({required this.tuval, required this.anahtar, required this.konular, required this.agac, required this.secili, required this.renk, required this.cizgi});

  Rect? _kutu(String id) {
    final ro = tuval.currentContext?.findRenderObject();
    final rb = anahtar[id]?.currentContext?.findRenderObject();
    if (ro is! RenderBox || rb is! RenderBox || !rb.attached || !ro.attached) return null;
    final o = rb.localToGlobal(Offset.zero, ancestor: ro);
    return o & rb.size;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final ids = {for (final k in konular) k.id};
    for (final k in konular) {
      for (final o in k.onKosul.where(ids.contains)) {
        final a = _kutu(o), b = _kutu(k.id);
        if (a == null || b == null) continue;
        final vurgu = secili != null && (k.id == secili || o == secili);
        final p = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = vurgu ? 2.2 : 1.1
          ..color = vurgu ? renk : cizgi.withValues(alpha: secili == null ? 0.9 : 0.35);
        final s = a.bottomCenter, e = b.topCenter;
        final my = (s.dy + e.dy) / 2;
        canvas.drawPath(Path()..moveTo(s.dx, s.dy)..cubicTo(s.dx, my, e.dx, my, e.dx, e.dy), p);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _CizgiBoyasi old) => true;
}

class _Lejant extends StatelessWidget {
  const _Lejant();

  @override
  Widget build(BuildContext context) {
    Widget l(Color c, String t) => Padding(
          padding: const EdgeInsets.only(right: 12, bottom: 4),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 12, height: 12, decoration: BoxDecoration(border: Border.all(color: c, width: 2), borderRadius: BorderRadius.circular(3))),
            const SizedBox(width: 4),
            Text(t, style: const TextStyle(fontSize: 12)),
          ]),
        );
    return Wrap(children: [
      l(const Color(0xFFE08A00), 'önce öğrenilecek'),
      l(const Color(0xFF2E7D32), 'sonra gelecek'),
      l(const Color(0xFF7B1FA2), 'karşılaştırılacak'),
    ]);
  }
}

class _SeciliPanel extends StatelessWidget {
  final KonuAgaci agac;
  final Konu konu;
  final VoidCallback onKapat;
  const _SeciliPanel({required this.agac, required this.konu, required this.onKapat});

  @override
  Widget build(BuildContext context) {
    final renk = _alan(konu.alan).color;
    String adlar(List<String> l) => l.map((x) => agac.konu(x)?.ad ?? x).join(', ');
    return Material(
      elevation: 8,
      color: Theme.of(context).colorScheme.surfaceContainerHigh,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                Text(konu.ad, style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: renk)),
                const SizedBox(height: 2),
                Text('${konu.soruSayisi} soru · ${konu.maddeler.length} madde', style: const TextStyle(fontSize: 12.5)),
                if (konu.onKosul.isNotEmpty) Text('Önce: ${adlar(konu.onKosul)}', style: const TextStyle(fontSize: 12.5)),
                if (konu.sonra.isNotEmpty) Text('Sonra: ${adlar(konu.sonra)}', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5)),
              ]),
            ),
            Column(children: [
              FilledButton(onPressed: () => konuAc(context, konu.id), child: const Text('Konuyu aç')),
              TextButton(onPressed: onKapat, child: const Text('Kapat')),
            ]),
          ]),
        ),
      ),
    );
  }
}

/// Alt konu sayfası: öğrenme sırası, bağlı konular, karışan kavramlar, maddeler ve konu testi.
class KonuScreen extends StatelessWidget {
  final String id;
  const KonuScreen({super.key, required this.id});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<KonuAgaci>(
      future: KonuAgaci.yukle(),
        initialData: KonuAgaci.hazir,
      builder: (context, snap) {
        final agac = snap.data;
        final k = agac?.konu(id);
        if (agac == null || k == null) {
          return Scaffold(appBar: AppBar(), body: Center(child: agac == null ? const CircularProgressIndicator() : const Text('Konu bulunamadı.')));
        }
        final a = _alan(k.alan);
        final sira = agac.alanSirasi[k.alan]!.indexOf(k.id) + 1;
        final kar = agac.konuKarisanlari(k.id);
        final maddeler = [for (final m in k.maddeler) if (entryExists(m)) store.resolve(content, m)!];
        final kume = agac.konuKumeSayisi(k.id);
        Widget baslik(String t) => Padding(
              padding: const EdgeInsets.only(top: 18, bottom: 6),
              child: Text(t, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
            );
        Widget cipler(List<String> l, {Color? c}) => Wrap(spacing: 6, runSpacing: 6, children: [
              for (final x in l)
                if (agac.konu(x) != null)
                  ActionChip(
                    visualDensity: VisualDensity.compact,
                    side: c == null ? null : BorderSide(color: c),
                    label: Text(
                      agac.konu(x)!.alan == k.alan ? agac.konu(x)!.ad : '${_alan(agac.konu(x)!.alan).name} › ${agac.konu(x)!.ad}',
                      style: const TextStyle(fontSize: 12.5),
                    ),
                    onPressed: () => konuAc(context, x),
                  ),
            ]);
        return Scaffold(
          appBar: AppBar(title: Text(k.ad, maxLines: 1, overflow: TextOverflow.ellipsis)),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: a.color.withValues(alpha: 0.10), border: Border(left: BorderSide(color: a.color, width: 5))),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${a.name} · $sira. konu', style: TextStyle(color: a.color, fontWeight: FontWeight.w800, fontSize: 12.5)),
                  const SizedBox(height: 4),
                  Text(k.ad, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, height: 1.2)),
                  const SizedBox(height: 8),
                  Wrap(spacing: 14, runSpacing: 4, children: [
                    _Sayi('${k.soruSayisi}', 'sınav sorusu'),
                    _Sayi('${maddeler.length}', 'madde'),
                    if (kume > 0) _Sayi('$kume', 'tekrar sorulan bilgi'),
                    if (kar.isNotEmpty) _Sayi('${kar.length}', 'karışan grup'),
                  ]),
                ]),
              ),
              ),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: k.soruSayisi == 0 ? null : () => _testAc(context, agac, k, 10),
                    icon: const Icon(Icons.quiz),
                    label: const Text('10 soruluk konu testi'),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton(onPressed: k.soruSayisi < 20 ? null : () => _testAc(context, agac, k, 20), child: const Text('20 soru')),
              ]),
              if (k.onKosul.isNotEmpty) ...[baslik('Önce bunlar'), cipler(k.onKosul, c: const Color(0xFFE08A00))],
              if (k.sonra.isNotEmpty) ...[baslik('Bu konudan sonra'), cipler(k.sonra, c: const Color(0xFF2E7D32))],
              if (k.karsilastir.isNotEmpty) ...[baslik('Karşılaştırılacak konular'), cipler(k.karsilastir, c: const Color(0xFF7B1FA2))],
              if (k.ilgili.isNotEmpty) ...[baslik('İlişkili konular'), cipler(k.ilgili)],
              if (kar.isNotEmpty) ...[
                baslik('Sınavda karıştırılan kavramlar'),
                const Text('Soruların şıklarında birbirinin yerine en sık konan kavramlar. Farklarını yan yana çalış.', style: TextStyle(fontSize: 12.5, color: Colors.black54)),
                const SizedBox(height: 6),
                for (final g in kar)
                  Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Wrap(spacing: 6, runSpacing: 6, children: [
                        for (final t in g.kavramlar)
                          Chip(visualDensity: VisualDensity.compact, label: Text(t, style: const TextStyle(fontSize: 12.5)), side: const BorderSide(color: Color(0xFF7B1FA2))),
                      ]),
                    ),
                  ),
              ],
              if (maddeler.isNotEmpty) ...[
                baslik('Konu maddeleri'),
                for (final e in maddeler)
                  Card(
                    margin: const EdgeInsets.only(bottom: 6),
                    child: ListTile(
                      leading: Text(e.icon.isEmpty ? '📄' : e.icon, style: const TextStyle(fontSize: 22)),
                      title: Text(e.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: e.summary.isEmpty ? null : Text(e.summary, maxLines: 2, overflow: TextOverflow.ellipsis),
                      onTap: () => openEntry(context, e.id),
                    ),
                  ),
              ] else ...[
                baslik('Konu maddeleri'),
                const Text('Bu konunun henüz kendi maddesi yok; sorular ve açıklamaları üzerinden çalışılır. İçerik planına eklendi.', style: TextStyle(fontSize: 13)),
              ],
              const SizedBox(height: 16),
              const Text('Soruların konuları otomatik eşlendi (elle kontrolde %86–91 doğru). Yanlış konuya düşmüş bir soru görürsen not al; düzeltme seçeneği sonraki aşamada gelecek.',
                  style: TextStyle(fontSize: 11.5, color: Colors.black45)),
            ],
          ),
        );
      },
    );
  }

  void _testAc(BuildContext context, KonuAgaci agac, Konu k, int adet) {
    final ids = agac.konuSorulari(k.id)..shuffle(Random());
    // Aynı bilgi kümesinden yalnız bir soru
    final secim = <String>[];
    final gorulen = <String>{};
    for (final s in ids) {
      if (gorulen.contains(s)) continue;
      secim.add(s);
      gorulen.addAll(agac.ayniBilgi(s));
      if (secim.length == adet) break;
    }
    Navigator.push(context, MaterialPageRoute(settings: RouteSettings(name: 'konu-test:${k.id}'), builder: (_) => KonuTestScreen(baslik: k.ad, soruIdleri: secim)));
  }
}

class _Sayi extends StatelessWidget {
  final String sayi, ad;
  const _Sayi(this.sayi, this.ad);

  @override
  Widget build(BuildContext context) => Text.rich(TextSpan(children: [
        TextSpan(text: sayi, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
        TextSpan(text: ' $ad', style: const TextStyle(fontSize: 12.5)),
      ]));
}

/// Konu testi: seçilen soruları sırayla sorar; madde testi sorularının yanlışları "Yanlışlarım"a düşer.
class KonuTestScreen extends StatefulWidget {
  final String baslik;
  final List<String> soruIdleri;
  const KonuTestScreen({super.key, required this.baslik, required this.soruIdleri});

  @override
  State<KonuTestScreen> createState() => _KonuTestScreenState();
}

class _KonuTestScreenState extends State<KonuTestScreen> {
  List<(String, Question)>? _qs;
  int _i = 0, _dogru = 0;
  int? _secim;
  final _yanlis = <(String, Question, int)>[];

  @override
  void initState() {
    super.initState();
    _yukle();
  }

  Future<void> _yukle() async {
    final out = <(String, Question)>[];
    for (final id in widget.soruIdleri) {
      final q = await soruGetir(id, sinavYukle, content.questions);
      if (q != null) out.add((id, q));
    }
    if (mounted) setState(() => _qs = out);
  }

  void _cevap(int k) {
    if (_secim != null) return;
    final (id, q) = _qs![_i];
    final ok = k == q.answer;
    if (id.startsWith('q:')) store.markQuiz(q, ok);
    setState(() {
      _secim = k;
      if (ok) {
        _dogru++;
      } else {
        _yanlis.add((id, q, k));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final qs = _qs;
    if (qs == null) return Scaffold(appBar: AppBar(title: Text(widget.baslik)), body: const Center(child: CircularProgressIndicator()));
    if (qs.isEmpty) return Scaffold(appBar: AppBar(title: Text(widget.baslik)), body: const Center(child: Text('Bu konuda soru yok.')));
    if (_i >= qs.length) return _sonuc(context, qs.length);
    final (id, q) = qs[_i];
    final a = areaById(q.area);
    const harf = ['A', 'B', 'C', 'D', 'E'];
    final kaynak = id.startsWith('s:') ? 'Hazır sınav ${id.split(':')[1]}, soru ${int.parse(id.split(':')[2]) + 1}' : 'Madde testi';
    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.baslik} · ${_i + 1}/${qs.length}', maxLines: 1, overflow: TextOverflow.ellipsis),
        bottom: PreferredSize(preferredSize: const Size.fromHeight(4), child: LinearProgressIndicator(value: (_i + 1) / qs.length, color: a.color)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(kaynak, style: TextStyle(color: a.color, fontWeight: FontWeight.w700, fontSize: 12.5)),
          const SizedBox(height: 6),
          Text(q.text, style: const TextStyle(fontSize: 18, height: 1.45, fontWeight: FontWeight.w600)),
          const SizedBox(height: 14),
          for (var k = 0; k < q.options.length; k++)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Material(
                color: _secim == null
                    ? Theme.of(context).colorScheme.surfaceContainerHigh
                    : k == q.answer
                        ? const Color(0xFF3F7A3A).withValues(alpha: 0.25)
                        : k == _secim
                            ? const Color(0xFFA8402F).withValues(alpha: 0.25)
                            : Theme.of(context).colorScheme.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => _cevap(k),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(children: [
                      CircleAvatar(radius: 13, backgroundColor: a.color, child: Text(harf[k], style: const TextStyle(color: Colors.white, fontSize: 12))),
                      const SizedBox(width: 12),
                      Expanded(child: Text(q.options[k], style: const TextStyle(fontSize: 16))),
                    ]),
                  ),
                ),
              ),
            ),
          if (_secim != null) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: a.color.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(12)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(_secim == q.answer ? 'Doğru!' : 'Doğru cevap: ${harf[q.answer]}', style: const TextStyle(fontWeight: FontWeight.w800)),
                if (q.explanation.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: Text(q.explanation)),
              ]),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () => setState(() {
                _i++;
                _secim = null;
              }),
              child: Text(_i + 1 < qs.length ? 'Sonraki soru' : 'Sonucu gör'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _sonuc(BuildContext context, int n) {
    const harf = ['A', 'B', 'C', 'D', 'E'];
    return Scaffold(
      appBar: AppBar(title: const Text('Sonuç')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(child: Text('$_dogru / $n', style: const TextStyle(fontSize: 48, fontWeight: FontWeight.w900))),
          const SizedBox(height: 6),
          Center(child: Text(widget.baslik, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700))),
          const SizedBox(height: 16),
          if (_yanlis.isNotEmpty) ...[
            const Text('Yanlışların', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            for (final (_, q, k) in _yanlis)
              Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(q.text, style: const TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 4),
                    Text('Senin cevabın: ${harf[k]}) ${q.options[k]}', style: const TextStyle(color: Color(0xFFA8402F))),
                    Text('Doğru: ${harf[q.answer]}) ${q.options[q.answer]}', style: const TextStyle(color: Color(0xFF3F7A3A), fontWeight: FontWeight.w700)),
                  ]),
                ),
              ),
          ],
          const SizedBox(height: 8),
          FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Bitir')),
        ],
      ),
    );
  }
}

/// Soru açıklamasında: sorunun alt konusu, dokununca konu sayfası.
class KonuCipi extends StatelessWidget {
  final String soruId;
  const KonuCipi({super.key, required this.soruId});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<KonuAgaci>(
      future: KonuAgaci.yukle(),
        initialData: KonuAgaci.hazir,
      builder: (context, snap) {
        final agac = snap.data;
        final kid = agac?.soruKonusu(soruId);
        final k = kid == null ? null : agac!.konu(kid);
        if (k == null) return const SizedBox.shrink();
        final diger = agac!.ayniBilgi(soruId).length;
        return Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Wrap(spacing: 6, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
            ActionChip(
              visualDensity: VisualDensity.compact,
              avatar: const Icon(Icons.account_tree_outlined, size: 16),
              label: Text('Konu: ${k.ad}', style: const TextStyle(fontSize: 12.5)),
              onPressed: () => konuAc(context, k.id),
            ),
            if (diger > 0) Text('Bu bilgi $diger soruda daha soruluyor', style: const TextStyle(fontSize: 12, color: Colors.black54)),
          ]),
        );
      },
    );
  }
}
