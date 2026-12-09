import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../app_state.dart';
import '../baglanti.dart';
import '../content.dart';
import '../tablolar.dart';
import 'sinavlar_screen.dart';
import 'tablolar_screen.dart';

const _turRenk = {
  'kisi': Color(0xFF2B4C7E),
  'mezhep': Color(0xFF5D4037),
  'din': Color(0xFF00695C),
  'eser': Color(0xFF6A1B9A),
  'kavram': Color(0xFF0F5C63),
  'olay': Color(0xFF8B4513),
};
Color _renk(String tur) => _turRenk[tur] ?? const Color(0xFF455A64);

void baglantiAc(BuildContext context, Baglanti b) =>
    Navigator.push(context, MaterialPageRoute(settings: RouteSettings(name: 'baglanti:${b.id}'), builder: (_) => BaglantiScreen(baglanti: b)));

/// Bir yerde (madde, tablo satırı) geçen kişi/kavramları gösteren alt pencere.
void baglantiPenceresi(BuildContext context, String yer, {String baslik = 'Bu satırdaki bağlantılar'}) {
  final l = Baglanti.yerde(yer);
  showModalBottomSheet(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.75),
    builder: (c) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(baslik, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          const SizedBox(height: 4),
          Text(
            l.isEmpty ? 'Burada bağlantı haritasındaki bir kişi, eser ya da kavram geçmiyor.' : 'Birine dokun: uygulamada geçtiği bütün yerler tek sayfada açılır.',
            style: const TextStyle(fontSize: 12.5, color: Colors.grey),
          ),
          const SizedBox(height: 10),
          Flexible(
            child: SingleChildScrollView(
              child: Wrap(spacing: 6, runSpacing: 6, children: [
                for (final b in l)
                  ActionChip(
                    avatar: Text(b.ikon),
                    label: Text('${b.ad} · ${b.yerler.length}'),
                    onPressed: () {
                      Navigator.pop(c);
                      baglantiAc(context, b);
                    },
                  ),
              ]),
            ),
          ),
        ]),
      ),
    ),
  );
}

/// Bağlantı haritası: bütün kişi, eser, mezhep ve kavramların listesi.
class BaglantilarScreen extends StatefulWidget {
  const BaglantilarScreen({super.key});
  @override
  State<BaglantilarScreen> createState() => _BaglantilarScreenState();
}

class _BaglantilarScreenState extends State<BaglantilarScreen> {
  String _q = '';
  String? _tur;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Bağlantı haritası')),
        body: FutureBuilder<List<Baglanti>>(
          future: Baglanti.yukle(),
          builder: (context, snap) {
            if (!snap.hasData) return const Center(child: CircularProgressIndicator());
            final q = norm(_q.trim());
            final l = snap.data!.where((b) => (_tur == null || b.tur == _tur) && (q.isEmpty || norm(b.ad).contains(q))).toList()
              ..sort((a, b) => b.yerler.length.compareTo(a.yerler.length));
            return ListView(padding: const EdgeInsets.all(14), children: [
              const Text(
                'Aynı kişi, eser, mezhep ya da kavram uygulamanın farklı yerlerinde (konu sayfaları, tablolar, sorular, sınavlar) geçiyorsa hepsi burada tek sayfada toplanır. Sayfada ayrıca onunla birlikte en çok geçenler bir ağ olarak görünür.',
                style: TextStyle(fontSize: 14, height: 1.4),
              ),
              const SizedBox(height: 10),
              TextField(
                decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Ara: Gazâlî, Mutezile, Keşşâf…', isDense: true, border: OutlineInputBorder()),
                onChanged: (v) => setState(() => _q = v),
              ),
              const SizedBox(height: 8),
              Wrap(spacing: 6, runSpacing: 4, children: [
                ChoiceChip(label: const Text('Hepsi'), selected: _tur == null, onSelected: (_) => setState(() => _tur = null)),
                for (final t in bagTurAd.entries)
                  ChoiceChip(label: Text('${bagTurIkon[t.key]} ${t.value}'), selected: _tur == t.key, onSelected: (_) => setState(() => _tur = t.key)),
              ]),
              const SizedBox(height: 8),
              Text('${l.length} kayıt', style: const TextStyle(fontSize: 12.5, color: Colors.grey)),
              for (final b in l)
                Card(
                  margin: const EdgeInsets.only(top: 6),
                  child: ListTile(
                    leading: CircleAvatar(backgroundColor: _renk(b.tur).withValues(alpha: 0.14), child: Text(b.ikon, style: const TextStyle(fontSize: 18))),
                    title: Text(b.ad, style: const TextStyle(fontWeight: FontWeight.w800)),
                    subtitle: Text(
                      [for (final x in b.birlikte.take(4)) Baglanti.bul(x.$1)?.ad].whereType<String>().join(' · '),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: Text('${b.yerler.length}', style: TextStyle(fontWeight: FontWeight.w900, color: _renk(b.tur))),
                    onTap: () => baglantiAc(context, b),
                  ),
                ),
            ]);
          },
        ),
      );
}

/// Tek varlık: geçtiği bütün yerler bir arada + bağlantı ağı.
class BaglantiScreen extends StatefulWidget {
  final Baglanti baglanti;
  const BaglantiScreen({super.key, required this.baglanti});
  @override
  State<BaglantiScreen> createState() => _BaglantiScreenState();
}

class _BaglantiScreenState extends State<BaglantiScreen> {
  late Future<Map<String, Tablo>> _tablolar;
  final _sinav = <String, Question>{};
  int _sinavGoster = 15;

  @override
  void initState() {
    super.initState();
    _tablolar = Tablo.yukle().then((l) => {for (final t in l) t.id: t});
    _sinavYukle();
  }

  Future<void> _sinavYukle() async {
    final istenen = widget.baglanti.tip('s:').take(_sinavGoster).where((k) => !_sinav.containsKey(k)).toList();
    final nolar = {for (final k in istenen) int.parse(k.split(':')[1])};
    for (final n in nolar) {
      final qs = await sinavYukle(n);
      for (var i = 0; i < qs.length; i++) {
        _sinav['s:$n:$i'] = qs[i];
      }
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.baglanti;
    final renk = _renk(b.tur);
    final maddeler = [for (final k in b.tip('m:')) k.substring(2)].where(entryExists).toList();
    final sorular = [for (final k in b.tip('q:')) int.parse(k.substring(2))].where((i) => i < content.questions.length).toList();
    final sinavlar = b.tip('s:').toList();
    return Scaffold(
      appBar: AppBar(backgroundColor: renk, foregroundColor: Colors.white, title: Text(b.ad)),
      body: FutureBuilder<Map<String, Tablo>>(
        future: _tablolar,
        builder: (context, snap) {
          final tablo = snap.data ?? const {};
          final satirlar = <(Tablo, TabloBolum, TabloSatir, int)>[];
          for (final k in b.tip('t:')) {
            final p = k.split(':');
            final t = tablo[p[1]];
            if (t == null) continue;
            final bo = t.bolumler[int.parse(p[2])];
            satirlar.add((t, bo, bo.satir[int.parse(p[3])], int.parse(p[2])));
          }
          return ListView(padding: const EdgeInsets.all(14), children: [
            Card(
              color: renk.withValues(alpha: 0.08),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(children: [
                  Text(b.ikon, style: const TextStyle(fontSize: 34)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(bagTurAd[b.tur] ?? '', style: TextStyle(color: renk, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 2),
                      Text(
                        '${b.yerler.length} yerde geçiyor: ${maddeler.length} konu sayfası · ${satirlar.length} tablo satırı · ${sorular.length} soru · ${sinavlar.length} sınav sorusu',
                        style: const TextStyle(fontSize: 13.5, height: 1.35),
                      ),
                      if (b.madde.isNotEmpty && entryExists(b.madde))
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: FilledButton.tonalIcon(
                            onPressed: () => openEntry(context, b.madde),
                            icon: const Icon(Icons.menu_book, size: 18),
                            label: Text('Konu sayfası: ${store.resolve(content, b.madde)!.title}'),
                          ),
                        ),
                    ]),
                  ),
                ]),
              ),
            ),
            if (b.birlikte.isNotEmpty) ...[
              _baslik('🕸️ Bağlantı ağı', 'Ortada bu sayfa; çevresinde en çok birlikte geçtikleri. Çizgi kalınlaştıkça ortak yer artar. Birine dokun.', renk),
              _Ag(merkez: b),
            ],
            if (satirlar.isNotEmpty) ...[
              _baslik('📋 Tablolarda bir arada', 'Bütün tablolarda geçtiği satırlar alt alta.', renk),
              for (final (t, bo, r, bi) in satirlar) _tabloSatiri(context, t, bo, r, bi, renk),
            ],
            if (maddeler.isNotEmpty) ...[
              _baslik('📖 Geçtiği konu sayfaları', '', renk),
              Wrap(spacing: 6, runSpacing: 6, children: [
                for (final id in maddeler)
                  ActionChip(
                    avatar: Text(store.resolve(content, id)!.icon.isEmpty ? '📘' : store.resolve(content, id)!.icon),
                    label: Text(store.resolve(content, id)!.title),
                    onPressed: () => openEntry(context, id),
                  ),
              ]),
            ],
            if (sorular.isNotEmpty) ...[
              _baslik('❓ Uygulamanın sorularında', '', renk),
              for (final i in sorular) _soru(content.questions[i].text, content.questions[i].options[content.questions[i].answer], 'Konu testi', renk),
            ],
            if (sinavlar.isNotEmpty) ...[
              _baslik('📝 Deneme sınavlarında (${sinavlar.length} soru)', '', renk),
              for (final k in sinavlar.take(_sinavGoster))
                if (_sinav[k] case final q?)
                  _soru(q.text, q.options[q.answer], 'Sınav ${k.split(':')[1]} · ${int.parse(k.split(':')[2]) + 1}. soru', renk),
              if (sinavlar.length > _sinavGoster)
                TextButton.icon(
                  onPressed: () {
                    setState(() => _sinavGoster += 15);
                    _sinavYukle();
                  },
                  icon: const Icon(Icons.expand_more),
                  label: Text('${sinavlar.length - _sinavGoster} soru daha göster'),
                ),
            ],
            const SizedBox(height: 24),
          ]);
        },
      ),
    );
  }

  Widget _baslik(String t, String alt, Color renk) => Padding(
        padding: const EdgeInsets.only(top: 18, bottom: 6),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(t, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16.5, color: renk)),
          if (alt.isNotEmpty) Text(alt, style: const TextStyle(fontSize: 12.5, color: Colors.grey)),
        ]),
      );

  Widget _tabloSatiri(BuildContext context, Tablo t, TabloBolum bo, TabloSatir r, int bi, Color renk) => Card(
        margin: const EdgeInsets.only(bottom: 6),
        child: InkWell(
          onTap: () => Navigator.push(context, MaterialPageRoute(settings: RouteSettings(name: 'tablo:${t.id}'), builder: (_) => TabloScreen(tablo: t))),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(
                '${t.ikon} ${t.ad} · ${t.bizim ? 'bizim' : 'DKAB'}${bo.baslik.isEmpty ? '' : ' · ${bo.baslik}'} · ${r.no}',
                style: const TextStyle(fontSize: 11.5, color: Colors.grey),
              ),
              const SizedBox(height: 3),
              Text.rich(TextSpan(children: [
                TextSpan(text: '${r.ikon} ${r.hucre.first}', style: const TextStyle(fontWeight: FontWeight.w800)),
                for (var i = 1; i < r.hucre.length; i++)
                  if (r.hucre[i].isNotEmpty)
                    TextSpan(
                      text: i == 1 ? '  →  ${r.hucre[i]}' : '\n${bo.sutun[i]}: ${r.hucre[i]}',
                      style: i == 1 ? const TextStyle(color: Color(0xFF8B1E1E), fontWeight: FontWeight.w700) : const TextStyle(fontSize: 13, color: Colors.grey),
                    ),
              ]), style: const TextStyle(fontSize: 14.5, height: 1.35)),
            ]),
          ),
        ),
      );

  Widget _soru(String soru, String cevap, String kaynak, Color renk) => Card(
        margin: const EdgeInsets.only(bottom: 6),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(kaynak, style: const TextStyle(fontSize: 11.5, color: Colors.grey)),
            const SizedBox(height: 2),
            Text(soru, style: const TextStyle(fontSize: 14, height: 1.35)),
            const SizedBox(height: 3),
            Text('✔ $cevap', style: const TextStyle(fontSize: 14, color: Color(0xFF2E7D32), fontWeight: FontWeight.w700)),
          ]),
        ),
      );
}

/// Merkezde varlık, çevresinde birlikte en çok geçtiği 8 varlık.
class _Ag extends StatelessWidget {
  final Baglanti merkez;
  const _Ag({required this.merkez});

  @override
  Widget build(BuildContext context) {
    final komsu = [for (final x in merkez.birlikte) if (Baglanti.bul(x.$1) case final b?) (b, x.$2)].take(8).toList();
    final diger = [for (final x in merkez.birlikte.skip(8)) Baglanti.bul(x.$1)].whereType<Baglanti>().toList();
    final enCok = komsu.fold(1, (m, x) => x.$2 > m ? x.$2 : m);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      LayoutBuilder(builder: (context, c) {
        final w = c.maxWidth;
        const h = 340.0;
        const kw = 96.0;
        final rx = w / 2 - kw / 2 - 4, ry = h / 2 - 26;
        final yer = [
          for (var i = 0; i < komsu.length; i++)
            Offset(w / 2 + rx * math.cos(-math.pi / 2 + 2 * math.pi * i / komsu.length), h / 2 + ry * math.sin(-math.pi / 2 + 2 * math.pi * i / komsu.length)),
        ];
        return SizedBox(
          height: h,
          child: Stack(children: [
            Positioned.fill(
              child: CustomPaint(painter: _CizgiBoyasi(Offset(w / 2, h / 2), yer, [for (final k in komsu) k.$2 / enCok], _renk(merkez.tur))),
            ),
            for (var i = 0; i < komsu.length; i++)
              Positioned(
                left: yer[i].dx - kw / 2,
                top: yer[i].dy - 22,
                width: kw,
                child: _Dugum(b: komsu[i].$1, ortak: komsu[i].$2),
              ),
            Positioned(
              left: w / 2 - 62,
              top: h / 2 - 40,
              width: 124,
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: _renk(merkez.tur),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: const [BoxShadow(blurRadius: 6, color: Colors.black26)],
                ),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(merkez.ikon, style: const TextStyle(fontSize: 22)),
                  Text(merkez.ad, textAlign: TextAlign.center, maxLines: 3, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 13)),
                ]),
              ),
            ),
          ]),
        );
      }),
      if (diger.isNotEmpty) ...[
        const SizedBox(height: 4),
        const Text('Diğer bağlantılar', style: TextStyle(fontSize: 12.5, color: Colors.grey)),
        const SizedBox(height: 4),
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (final d in diger) ActionChip(avatar: Text(d.ikon), label: Text(d.ad), onPressed: () => baglantiAc(context, d)),
        ]),
      ],
    ]);
  }
}

class _Dugum extends StatelessWidget {
  final Baglanti b;
  final int ortak;
  const _Dugum({required this.b, required this.ortak});
  @override
  Widget build(BuildContext context) => Material(
        color: Colors.white,
        elevation: 2,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => baglantiAc(context, b),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), border: Border.all(color: _renk(b.tur), width: 1.4)),
            child: Text(
              '${b.ikon} ${b.ad}\n$ortak ortak yer',
              textAlign: TextAlign.center,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: _renk(b.tur), height: 1.2),
            ),
          ),
        ),
      );
}

class _CizgiBoyasi extends CustomPainter {
  final Offset merkez;
  final List<Offset> yer;
  final List<double> agirlik;
  final Color renk;
  _CizgiBoyasi(this.merkez, this.yer, this.agirlik, this.renk);

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < yer.length; i++) {
      final p = Paint()
        ..color = renk.withValues(alpha: 0.25 + 0.5 * agirlik[i])
        ..strokeWidth = 1.2 + 5 * agirlik[i]
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(merkez, yer[i], p);
    }
  }

  @override
  bool shouldRepaint(_CizgiBoyasi o) => o.yer != yer || o.agirlik != agirlik;
}
