// Akıllı konu haritası (aşama 2): her alan için düğüm haritası (yakınlaştır, uzaklaştır, gezin),
// bağ türleri (ön koşul, ilişkili, karşılaştırma), konu durumu renkleri, arama ve filtre, ön koşul önerisi.
// Veri: konu_agaci.json (66 konu, bağlar), soru_konu.json, karisan.json, baglantilar.json (317 varlık).
// Hiçbir konu, bağ ya da soru burada üretilmez; yalnız okunur. Elle verilen konu durumu Store.visual'da.
import 'dart:math';

import 'package:flutter/material.dart';

import '../app_state.dart';
import '../baglanti.dart';
import '../content.dart';
import '../gunluk.dart' show konuSorulariSec, cevaplananSorular, konuSorusuHaricSinavlar, sakliSinavIlk, sinavBitti;
import '../konu.dart';
import '../konu_durum.dart';
import '../plan.dart';
import '../store.dart' show KonuCevap;
import '../widgets/alan_gorseli.dart';
import 'baglanti_screen.dart' show baglantiAc;
import 'sinavlar_screen.dart' show sinavYukle;
import 'konu_analiz_screen.dart';

void konuAc(BuildContext context, String id) => Navigator.push(
      context,
      MaterialPageRoute(settings: RouteSettings(name: 'konu:$id'), builder: (_) => KonuScreen(id: id)),
    );

/// Alan kimliğinden Area (renk, ad). Konu ağacında mezhep ve dinler de ayrı alandır.
Area _alan(String id) => areaById(id);

// Harita renkleri: koyu yeşil, açık krem, altın (alan görselleriyle uyumlu, sade).
const _koyuYesil = Color(0xFF173F33);
const _krem = Color(0xFFF7F1E3);
const _altin = Color(0xFFC59A2E);
const _karsRenk = Color(0xFF7B4BA8);
const _ilgRenk = Color(0xFF4F7A8C);

/// Haritadaki bir bağ: tür 'on' (ön koşul: a önce, b sonra), 'ilg' (ilişkili), 'kars' (karşılaştırma).
typedef HaritaBagi = ({String tur, String a, String b});

/// Bir alanın haritasında çizilen bağlar (iki ucu da o alanda olanlar). İlişkili ve karşılaştırma
/// bağları yönsüzdür; veride iki yönlü yazılmış olanlar bir kez sayılır. Başka alana giden bağlar
/// çizilmez, konu sayfasında listelenir.
List<HaritaBagi> haritaBaglari(KonuAgaci agac, String alan) {
  final ids = {for (final k in agac.alanKonulari(alan)) k.id};
  final out = <HaritaBagi>[];
  final cift = <String>{};
  for (final k in agac.alanKonulari(alan)) {
    for (final o in k.onKosul) {
      if (ids.contains(o)) out.add((tur: 'on', a: o, b: k.id));
    }
    for (final (tur, l) in [('ilg', k.ilgili), ('kars', k.karsilastir)]) {
      for (final x in l) {
        if (!ids.contains(x)) continue;
        final anahtar = '$tur|${([k.id, x]..sort()).join('|')}';
        if (cift.add(anahtar)) out.add((tur: tur, a: k.id, b: x));
      }
    }
  }
  return out;
}

/// Ön koşulu henüz öğrenilmemiş konular (önerilir, engellenmez).
List<Konu> eksikOnKosullar(KonuAgaci agac, Konu k, Map<String, KonuDurumBilgi> d) => [
      for (final o in k.onKosul)
        if (agac.konu(o) != null && d[o]?.durum != KonuDurum.ogrenildi) agac.konu(o)!,
    ];

class KonuHaritasiScreen extends StatefulWidget {
  final String alan;
  final String? secili;
  const KonuHaritasiScreen({super.key, this.alan = 'fikih', this.secili});

  @override
  State<KonuHaritasiScreen> createState() => _KonuHaritasiScreenState();
}

class _KonuHaritasiScreenState extends State<KonuHaritasiScreen> {
  late String _alanId = widget.alan;
  late String? _secili = widget.secili;
  late String? _odak = widget.secili; // bir sonraki çizimde ortalanacak konu
  bool _liste = false;
  KonuDurum? _filtre;
  final Set<String> _baglar = {'on'}; // ilk açılışta yalnız ön koşul çizgileri: sade görünüm
  final _arama = TextEditingController();
  final _tc = TransformationController();
  late final Future<(KonuAgaci, List<Baglanti>)> _veri = _yukle();

  static Future<(KonuAgaci, List<Baglanti>)> _yukle() async => (await KonuAgaci.yukle(), await Baglanti.yukle());

  @override
  void didUpdateWidget(covariant KonuHaritasiScreen old) {
    super.didUpdateWidget(old);
    if (old.alan != widget.alan || old.secili != widget.secili) {
      _alanId = widget.alan;
      _secili = _odak = widget.secili;
      _tc.value = Matrix4.identity();
    }
  }

  @override
  void dispose() {
    _arama.dispose();
    _tc.dispose();
    super.dispose();
  }

  void _alanSec(String id, {String? konu}) => setState(() {
        if (id != _alanId) _tc.value = Matrix4.identity();
        _alanId = id;
        _secili = konu;
        _odak = konu;
      });

  @override
  Widget build(BuildContext context) {
    final hazir = KonuAgaci.hazir != null && Baglanti.hazir != null ? (KonuAgaci.hazir!, Baglanti.hazir!) : null;
    return Scaffold(
      backgroundColor: _krem,
      appBar: AppBar(
        backgroundColor: _koyuYesil,
        foregroundColor: _krem,
        title: const Text('Konu haritası', style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          IconButton(
            tooltip: 'Konu başarı analizi',
            icon: const Icon(Icons.insights_outlined),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const KonuAnalizScreen())),
          ),
          IconButton(
            tooltip: _liste ? 'Harita görünümü' : 'Sıra görünümü',
            icon: Icon(_liste ? Icons.account_tree_outlined : Icons.format_list_numbered),
            onPressed: () => setState(() => _liste = !_liste),
          ),
        ],
      ),
      body: FutureBuilder<(KonuAgaci, List<Baglanti>)>(
        future: _veri,
        initialData: hazir,
        builder: (context, snap) {
          final v = snap.data;
          if (v == null) return const Center(child: CircularProgressIndicator());
          final (agac, liste) = v;
          return ListenableBuilder(
            listenable: store,
            builder: (context, _) {
              final durum = konuDurumlari(agac, store, content.questions);
              final konular = agac.alanKonulari(_alanId);
              final secili = _secili == null ? null : agac.konu(_secili!);
              final sorgu = _arama.text.trim();
              return Column(children: [
                _alanCipleri(agac),
                _aramaKutusu(),
                if (sorgu.length >= 2)
                  Expanded(child: _sonuclar(agac, liste, durum, sorgu))
                else ...[
                  _filtreSatiri(konular, durum),
                  Expanded(
                    child: _liste
                        ? _SiraListesi(agac: agac, konular: konular, durum: durum, filtre: _filtre)
                        : _HaritaTuvali(
                            key: ValueKey('harita-$_alanId'),
                            agac: agac,
                            alan: _alanId,
                            durum: durum,
                            secili: _secili,
                            filtre: _filtre,
                            baglar: _baglar,
                            tc: _tc,
                            odak: _odak,
                            odaklandi: () => _odak = null,
                            onSec: (id) => setState(() => _secili = _secili == id ? null : id),
                          ),
                  ),
                  if (!_liste && secili != null)
                    _SeciliPanel(
                      agac: agac,
                      konu: secili,
                      durum: durum,
                      onKapat: () => setState(() => _secili = null),
                      onKonu: (id) => _alanSec(agac.konu(id)!.alan, konu: id),
                    ),
                ],
              ]);
            },
          );
        },
      ),
    );
  }

  Widget _alanCipleri(KonuAgaci agac) => SizedBox(
        height: 54,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 6),
          children: [
            for (final id in agac.alanSirasi.keys)
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ChoiceChip(
                  avatar: AlanGorseli(area: _alan(id), size: 26),
                  label: Text(_alan(id).name),
                  selected: id == _alanId,
                  showCheckmark: false,
                  selectedColor: _altin.withValues(alpha: 0.28),
                  backgroundColor: Colors.white,
                  side: BorderSide(color: id == _alanId ? _altin : const Color(0xFFD9D2BF)),
                  onSelected: (_) => _alanSec(id),
                ),
              ),
          ],
        ),
      );

  Widget _aramaKutusu() => Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
        child: TextField(
          controller: _arama,
          onChanged: (_) => setState(() {}),
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            isDense: true,
            filled: true,
            fillColor: Colors.white,
            prefixIcon: const Icon(Icons.search),
            hintText: 'Konu ya da kavram ara (ör. namaz, muallak)',
            suffixIcon: _arama.text.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Aramayı temizle',
                    icon: const Icon(Icons.close),
                    onPressed: () => setState(_arama.clear),
                  ),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFD9D2BF))),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFD9D2BF))),
          ),
        ),
      );

  Widget _filtreSatiri(List<Konu> konular, Map<String, KonuDurumBilgi> durum) {
    final eslesen = _filtre == null ? konular.length : konular.where((k) => durum[k.id]?.durum == _filtre).length;
    Widget durumCip(KonuDurum? d, String ad) => Padding(
          padding: const EdgeInsets.only(right: 6),
          child: ChoiceChip(
            visualDensity: VisualDensity.compact,
            showCheckmark: false,
            avatar: d == null ? null : Icon(Icons.circle, size: 12, color: d.renk),
            label: Text(ad, style: const TextStyle(fontSize: 12.5)),
            selected: _filtre == d,
            selectedColor: _altin.withValues(alpha: 0.28),
            backgroundColor: Colors.white,
            onSelected: (_) => setState(() => _filtre = d),
          ),
        );
    Widget bagCip(String tur, String ad, Color renk) => Padding(
          padding: const EdgeInsets.only(right: 6),
          child: FilterChip(
            visualDensity: VisualDensity.compact,
            showCheckmark: false,
            avatar: Icon(tur == 'on' ? Icons.arrow_downward : (tur == 'ilg' ? Icons.more_horiz : Icons.compare_arrows), size: 14, color: renk),
            label: Text(ad, style: const TextStyle(fontSize: 12.5)),
            selected: _baglar.contains(tur),
            selectedColor: renk.withValues(alpha: 0.16),
            backgroundColor: Colors.white,
            onSelected: (v) => setState(() {
              if (v) {
                _baglar.add(tur);
              } else {
                _baglar.remove(tur);
              }
            }),
          ),
        );
    return SizedBox(
      height: 44,
      child: ListView(
        key: const ValueKey('konu-suzgec'),
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(10, 2, 10, 4),
        children: [
          Center(
            child: Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Text('$eslesen/${konular.length} konu', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: _koyuYesil)),
            ),
          ),
          durumCip(null, 'Tümü'),
          durumCip(KonuDurum.calisilmadi, 'Çalışılmadı'),
          durumCip(KonuDurum.calisiliyor, 'Çalışılıyor'),
          durumCip(KonuDurum.ogrenildi, 'Öğrenilen'),
          durumCip(KonuDurum.tekrar, 'Tekrar gereken'),
          const VerticalDivider(width: 14, indent: 8, endIndent: 8),
          bagCip('on', 'Ön koşul', _koyuYesil),
          bagCip('ilg', 'İlişkili', _ilgRenk),
          bagCip('kars', 'Karşılaştırma', _karsRenk),
        ],
      ),
    );
  }

  Widget _sonuclar(KonuAgaci agac, List<Baglanti> liste, Map<String, KonuDurumBilgi> durum, String sorgu) {
    final s = konuAra(sorgu, agac, content, liste);
    if (s.isEmpty) return const Center(child: Text('Sonuç yok.'));
    const turAd = {'konu': 'Konu', 'madde': 'Madde', 'kavram': 'Kavram', 'karisan': 'Karıştırılan kavram'};
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(10, 0, 10, 24),
      itemCount: s.length,
      itemBuilder: (context, i) {
        final r = s[i];
        final k = agac.konu(r.konuId)!;
        final d = durum[k.id]!.durum;
        return Card(
          margin: const EdgeInsets.only(bottom: 6),
          child: ListTile(
            leading: r.ikon != null
                ? Text(r.ikon!, style: const TextStyle(fontSize: 22))
                : Icon(r.tur == 'konu' ? Icons.account_tree : Icons.compare_arrows, color: _koyuYesil),
            title: Text(r.ad, style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text('${turAd[r.tur]} · ${_alan(k.alan).name} › ${k.ad}', maxLines: 2, overflow: TextOverflow.ellipsis),
            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.circle, size: 12, color: d.renk),
              IconButton(tooltip: 'Konuyu aç', icon: const Icon(Icons.open_in_new), onPressed: () => konuAc(context, k.id)),
            ]),
            onTap: () {
              FocusScope.of(context).unfocus();
              _arama.clear();
              _liste = false;
              _alanSec(k.alan, konu: k.id);
            },
          ),
        );
      },
    );
  }
}

/// Öğrenme sırasıyla numaralı liste (durum renkleriyle).
class _SiraListesi extends StatelessWidget {
  final KonuAgaci agac;
  final List<Konu> konular;
  final Map<String, KonuDurumBilgi> durum;
  final KonuDurum? filtre;
  const _SiraListesi({required this.agac, required this.konular, required this.durum, required this.filtre});

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
      itemCount: konular.length,
      itemBuilder: (context, i) {
        final k = konular[i];
        final d = durum[k.id]!.durum;
        final once = [for (final o in k.onKosul) agac.konu(o)?.ad ?? o];
        return Opacity(
          opacity: filtre == null || filtre == d ? 1 : 0.3,
          child: Card(
            margin: const EdgeInsets.only(bottom: 8),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: d.renk.withValues(alpha: 0.6))),
            child: ListTile(
              leading: CircleAvatar(backgroundColor: d.renk, foregroundColor: Colors.white, child: Text('${i + 1}')),
              title: Text(k.ad, style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text([
                '${d.ad} · ${k.soruSayisi} soru · ${k.maddeler.length} madde',
                if (once.isNotEmpty) 'Önce: ${once.join(', ')}',
              ].join('\n')),
              isThreeLine: once.isNotEmpty,
              trailing: const Icon(Icons.chevron_right),
              onTap: () => konuAc(context, k.id),
            ),
          ),
        );
      },
    );
  }
}

/// Düğümlerin yeri: basamaklar yukarıdan aşağı (ön koşul zinciri uzunluğu), basamak içinde satırlar.
class _Yerlesim {
  final Map<String, Rect> kutu;
  final List<(int, double)> basamak; // (basamak no, y)
  final Size boyut;
  const _Yerlesim(this.kutu, this.basamak, this.boyut);

  static _Yerlesim hesapla(KonuAgaci agac, String alan, double genislik) {
    const pad = 12.0, ara = 12.0, satirAra = 14.0, basamakAra = 30.0, etiket = 20.0, h = 70.0;
    final konular = agac.alanKonulari(alan);
    final ids = {for (final k in konular) k.id};
    final b = <String, int>{};
    int seviye(String id, Set<String> yol) {
      if (b.containsKey(id)) return b[id]!;
      if (!yol.add(id)) return 0; // döngü yok (derleme denetliyor); olursa bile çökmesin
      var m = 0;
      for (final o in agac.konu(id)!.onKosul.where(ids.contains)) {
        m = max(m, seviye(o, yol) + 1);
      }
      return b[id] = m;
    }

    for (final k in konular) {
      seviye(k.id, {});
    }
    final sutun = max(2, ((genislik - 2 * pad + ara) / (150 + ara)).floor());
    final w = min(200.0, (genislik - 2 * pad - ara * (sutun - 1)) / sutun);
    final kutu = <String, Rect>{};
    final basamak = <(int, double)>[];
    var y = pad;
    final enCok = b.values.fold(0, max);
    for (var s = 0; s <= enCok; s++) {
      final l = [for (final k in konular) if (b[k.id] == s) k.id];
      if (l.isEmpty) continue;
      basamak.add((s, y));
      y += etiket;
      for (var i = 0; i < l.length; i += sutun) {
        final satir = l.sublist(i, min(i + sutun, l.length));
        final toplam = satir.length * w + (satir.length - 1) * ara;
        var x = (genislik - toplam) / 2;
        for (final id in satir) {
          kutu[id] = Rect.fromLTWH(x, y, w, h);
          x += w + ara;
        }
        y += h + satirAra;
      }
      y += basamakAra - satirAra;
    }
    return _Yerlesim(kutu, basamak, Size(genislik, y + pad));
  }
}

/// Yakınlaştırılıp gezilebilen harita tuvali.
class _HaritaTuvali extends StatefulWidget {
  final KonuAgaci agac;
  final String alan;
  final Map<String, KonuDurumBilgi> durum;
  final String? secili, odak;
  final KonuDurum? filtre;
  final Set<String> baglar;
  final TransformationController tc;
  final VoidCallback odaklandi;
  final ValueChanged<String> onSec;
  const _HaritaTuvali({
    super.key,
    required this.agac,
    required this.alan,
    required this.durum,
    required this.secili,
    required this.odak,
    required this.filtre,
    required this.baglar,
    required this.tc,
    required this.odaklandi,
    required this.onSec,
  });

  @override
  State<_HaritaTuvali> createState() => _HaritaTuvaliState();
}

class _HaritaTuvaliState extends State<_HaritaTuvali> {
  Size _ekran = Size.zero;
  String? _ortalanan; // aynı konu her yeniden çizimde tekrar ortalanmasın

  void _olcekle(double f) {
    final m = widget.tc.value;
    final s = m.getMaxScaleOnAxis();
    final yeni = (s * f).clamp(0.5, 2.5).toDouble();
    final k = yeni / s;
    final p = MatrixUtils.transformPoint(Matrix4.inverted(m), _ekran.center(Offset.zero));
    widget.tc.value = m.clone()
      ..multiply(Matrix4.translationValues(p.dx, p.dy, 0))
      ..multiply(Matrix4.diagonal3Values(k, k, 1))
      ..multiply(Matrix4.translationValues(-p.dx, -p.dy, 0));
  }

  void _tumu(Size tuval) {
    final s = min(1.0, min(_ekran.width / tuval.width, _ekran.height / tuval.height)).clamp(0.5, 1.0).toDouble();
    final tx = (_ekran.width - tuval.width * s) / 2;
    widget.tc.value = Matrix4.translationValues(tx, 8, 0)..multiply(Matrix4.diagonal3Values(s, s, 1));
  }

  void _ortala(Rect r) {
    final s = widget.tc.value.getMaxScaleOnAxis();
    final tx = _ekran.width / 2 - r.center.dx * s;
    final ty = _ekran.height / 3 - r.center.dy * s;
    widget.tc.value = Matrix4.translationValues(tx, ty, 0)..multiply(Matrix4.diagonal3Values(s, s, 1));
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      _ekran = Size(c.maxWidth, c.maxHeight);
      final y = _Yerlesim.hesapla(widget.agac, widget.alan, max(300.0, c.maxWidth));
      final baglar = haritaBaglari(widget.agac, widget.alan);
      final sec = widget.secili == null ? null : widget.agac.konu(widget.secili!);
      final rozet = <String, String>{
        if (sec != null) ...{
          for (final x in sec.karsilastir) x: 'karşılaştır',
          for (final x in sec.ilgili) x: 'ilişkili',
          for (final x in sec.sonra) x: 'sonra',
          for (final x in sec.onKosul) x: 'önce öğren',
        },
      };
      final odak = widget.odak;
      if (odak != null && odak != _ortalanan && y.kutu[odak] != null) {
        _ortalanan = odak;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          _ortala(y.kutu[odak]!);
          widget.odaklandi();
        });
      }
      final renk = _alan(widget.alan).color;
      return Stack(children: [
        Positioned.fill(
          child: InteractiveViewer(
            transformationController: widget.tc,
            constrained: false,
            minScale: 0.5,
            maxScale: 2.5,
            boundaryMargin: const EdgeInsets.all(160),
            child: SizedBox(
              width: y.boyut.width,
              height: y.boyut.height,
              child: Stack(children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _BagBoyasi(kutu: y.kutu, baglar: baglar, gorunen: widget.baglar, secili: widget.secili),
                  ),
                ),
                for (final (s, by) in y.basamak)
                  Positioned(
                    left: 12,
                    top: by,
                    child: Text('${s + 1}. basamak', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: renk.withValues(alpha: 0.85))),
                  ),
                for (final e in y.kutu.entries)
                  Positioned.fromRect(
                    rect: e.value,
                    child: _Dugum(
                      konu: widget.agac.konu(e.key)!,
                      bilgi: widget.durum[e.key]!,
                      secili: e.key == widget.secili,
                      rozet: rozet[e.key],
                      soluk: (widget.filtre != null && widget.durum[e.key]!.durum != widget.filtre) ||
                          (sec != null && e.key != sec.id && !rozet.containsKey(e.key)),
                      onTap: () => widget.onSec(e.key),
                    ),
                  ),
              ]),
            ),
          ),
        ),
        Positioned(
          right: 10,
          bottom: 10,
          child: Material(
            color: Colors.white,
            elevation: 3,
            borderRadius: BorderRadius.circular(14),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              IconButton(tooltip: 'Yakınlaştır', icon: const Icon(Icons.add), onPressed: () => _olcekle(1.25)),
              IconButton(tooltip: 'Uzaklaştır', icon: const Icon(Icons.remove), onPressed: () => _olcekle(0.8)),
              IconButton(tooltip: 'Tümünü göster', icon: const Icon(Icons.fit_screen), onPressed: () => _tumu(y.boyut)),
            ]),
          ),
        ),
      ]);
    });
  }
}

class _Dugum extends StatelessWidget {
  final Konu konu;
  final KonuDurumBilgi bilgi;
  final bool secili, soluk;
  final String? rozet;
  final VoidCallback onTap;
  const _Dugum({required this.konu, required this.bilgi, required this.secili, required this.soluk, required this.rozet, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final d = bilgi.durum;
    final rozetRenk = switch (rozet) {
      'önce öğren' => const Color(0xFFB86200),
      'sonra' => const Color(0xFF2E7D4F),
      'karşılaştır' => _karsRenk,
      _ => _ilgRenk,
    };
    return Opacity(
      opacity: soluk ? 0.3 : 1,
      child: Semantics(
        button: true,
        label: '${konu.ad}, ${d.ad}',
        child: Material(
          color: secili ? const Color(0xFFFFF8E6) : Colors.white,
          elevation: secili ? 4 : 1,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: secili ? _altin : d.renk.withValues(alpha: 0.7), width: secili ? 2.5 : 1.2),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Container(width: 6, color: d.renk),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Expanded(
                      child: Text(konu.ad, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, height: 1.2)),
                    ),
                    Row(children: [
                      Icon(d.ikon, size: 13, color: d.renk),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          rozet ?? '${konu.soruSayisi} soru',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: rozet == null ? FontWeight.w500 : FontWeight.w800,
                            color: rozet == null ? Colors.black54 : rozetRenk,
                          ),
                        ),
                      ),
                    ]),
                  ]),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Bağ çizgileri: ön koşul düz çizgi ve ok (önceki konudan sonrakine), ilişkili noktalı, karşılaştırma kesik.
/// Seçili konunun bütün bağları türü kapalı olsa da çizilir; ötekiler soluklaşır.
class _BagBoyasi extends CustomPainter {
  final Map<String, Rect> kutu;
  final List<HaritaBagi> baglar;
  final Set<String> gorunen;
  final String? secili;
  _BagBoyasi({required this.kutu, required this.baglar, required this.gorunen, required this.secili});

  @override
  void paint(Canvas canvas, Size size) {
    for (final vurgu in [false, true]) {
      for (final g in baglar) {
        final ilgili = secili != null && (g.a == secili || g.b == secili);
        if (ilgili != vurgu) continue;
        if (!ilgili && !gorunen.contains(g.tur)) continue;
        final a = kutu[g.a], b = kutu[g.b];
        if (a == null || b == null) continue;
        final renk = switch (g.tur) {
          'on' => vurgu ? _altin : _koyuYesil,
          'ilg' => _ilgRenk,
          _ => _karsRenk,
        };
        final p = Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = vurgu ? 2.6 : 1.4
          ..color = renk.withValues(alpha: vurgu ? 1 : (secili == null ? 0.55 : 0.15));
        final Path yol;
        if (g.tur == 'on') {
          final s = a.bottomCenter, e = b.topCenter;
          final my = (s.dy + e.dy) / 2;
          yol = Path()
            ..moveTo(s.dx, s.dy)
            ..cubicTo(s.dx, my, e.dx, my, e.dx, e.dy - 2);
          canvas.drawPath(yol, p);
          final ok = Path()
            ..moveTo(e.dx - 5, e.dy - 9)
            ..lineTo(e.dx, e.dy - 1)
            ..lineTo(e.dx + 5, e.dy - 9);
          canvas.drawPath(ok, p);
        } else {
          final s = a.center, e = b.center;
          final orta = Offset((s.dx + e.dx) / 2, (s.dy + e.dy) / 2);
          final n = Offset(-(e.dy - s.dy), e.dx - s.dx);
          final uz = n.distance == 0 ? 1.0 : n.distance;
          final kont = orta + n / uz * 28;
          yol = Path()
            ..moveTo(s.dx, s.dy)
            ..quadraticBezierTo(kont.dx, kont.dy, e.dx, e.dy);
          final kesik = g.tur == 'ilg' ? (2.0, 5.0) : (8.0, 5.0);
          for (final m in yol.computeMetrics()) {
            for (var d = 0.0; d < m.length; d += kesik.$1 + kesik.$2) {
              canvas.drawPath(m.extractPath(d, min(d + kesik.$1, m.length)), p);
            }
          }
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _BagBoyasi o) => o.secili != secili || o.gorunen.length != gorunen.length || !o.gorunen.containsAll(gorunen) || o.kutu != kutu;
}

class _SeciliPanel extends StatelessWidget {
  final KonuAgaci agac;
  final Konu konu;
  final Map<String, KonuDurumBilgi> durum;
  final VoidCallback onKapat;
  final ValueChanged<String> onKonu;
  const _SeciliPanel({required this.agac, required this.konu, required this.durum, required this.onKapat, required this.onKonu});

  @override
  Widget build(BuildContext context) {
    final b = durum[konu.id]!;
    final eksik = eksikOnKosullar(agac, konu, durum);
    return Material(
      elevation: 10,
      color: Colors.white,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 6, 8),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Row(children: [
              Expanded(child: Text(konu.ad, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: _koyuYesil))),
              IconButton(tooltip: 'Kapat', icon: const Icon(Icons.close), onPressed: onKapat),
            ]),
            Wrap(spacing: 8, runSpacing: 2, crossAxisAlignment: WrapCrossAlignment.center, children: [
              _DurumEtiketi(b.durum),
              Text('${konu.soruSayisi} soru · ${konu.maddeler.length} madde', style: const TextStyle(fontSize: 12.5)),
            ]),
            if (eksik.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                eksik.length == 1 ? 'Önce şu konuyu çalışman yararlı olur:' : 'Önce şu konuları çalışman yararlı olur:',
                style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Color(0xFFB86200)),
              ),
              Wrap(spacing: 6, children: [
                for (final o in eksik.take(3))
                  ActionChip(
                    visualDensity: VisualDensity.compact,
                    avatar: Icon(Icons.circle, size: 11, color: durum[o.id]!.durum.renk),
                    label: Text(o.alan == konu.alan ? o.ad : '${_alan(o.alan).name} › ${o.ad}', style: const TextStyle(fontSize: 12)),
                    onPressed: () => onKonu(o.id),
                  ),
              ]),
            ],
            const SizedBox(height: 4),
            Row(children: [
              Expanded(child: FilledButton(onPressed: () => konuAc(context, konu.id), child: Text(eksik.isEmpty ? 'Konuyu aç' : 'Yine de konuyu aç'))),
            ]),
          ]),
        ),
      ),
    );
  }
}

class _DurumEtiketi extends StatelessWidget {
  final KonuDurum d;
  const _DurumEtiketi(this.d);

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(color: d.renk.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20), border: Border.all(color: d.renk)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(d.ikon, size: 14, color: d.renk),
          const SizedBox(width: 4),
          Text(d.ad, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: d.renk)),
        ]),
      );
}

/// Alt konu sayfası: durum, ön koşul önerisi, sorular, maddeler (alt konular), bağlı konular, ilgili kavramlar.
class KonuScreen extends StatefulWidget {
  final String id;
  const KonuScreen({super.key, required this.id});

  @override
  State<KonuScreen> createState() => _KonuScreenState();
}

class _KonuScreenState extends State<KonuScreen> {
  late final Future<(KonuAgaci, List<Baglanti>)> _veri = _KonuHaritasiScreenState._yukle();
  bool _tumKavramlar = false;

  @override
  void initState() {
    super.initState();
    store.gunlukKonuAcildi(widget.id); // günlük rota: konu sayfası açıldı (maddeyi okunmuş saymaz)
  }

  @override
  Widget build(BuildContext context) {
    final hazir = KonuAgaci.hazir != null && Baglanti.hazir != null ? (KonuAgaci.hazir!, Baglanti.hazir!) : null;
    return FutureBuilder<(KonuAgaci, List<Baglanti>)>(
      future: _veri,
      initialData: hazir,
      builder: (context, snap) {
        final v = snap.data;
        final k = v?.$1.konu(widget.id);
        if (v == null || k == null) {
          return Scaffold(appBar: AppBar(), body: Center(child: v == null ? const CircularProgressIndicator() : const Text('Konu bulunamadı.')));
        }
        final (agac, liste) = v;
        return ListenableBuilder(listenable: store, builder: (context, _) => _sayfa(context, agac, liste, k));
      },
    );
  }

  Widget _sayfa(BuildContext context, KonuAgaci agac, List<Baglanti> liste, Konu k) {
    final a = _alan(k.alan);
    final durum = konuDurumlari(agac, store, content.questions);
    final b = durum[k.id]!;
    final sira = agac.alanSirasi[k.alan]!.indexOf(k.id) + 1;
    final kar = agac.konuKarisanlari(k.id);
    final maddeler = [for (final m in k.maddeler) if (entryExists(m)) store.resolve(content, m)!];
    final kume = agac.konuKumeSayisi(k.id);
    final kavramlar = KonuKavramlari.hesapla(agac, liste)[k.id] ?? const <(Baglanti, int)>[];
    final eksik = eksikOnKosullar(agac, k, durum);
    Widget baslik(String t, [String? alt]) => Padding(
          padding: const EdgeInsets.only(top: 18, bottom: 6),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(t, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: _koyuYesil)),
            if (alt != null) Text(alt, style: const TextStyle(fontSize: 12, color: Colors.black54)),
          ]),
        );
    Widget cipler(List<String> l, {Color? c}) => Wrap(spacing: 6, runSpacing: 6, children: [
          for (final x in l)
            if (agac.konu(x) != null)
              ActionChip(
                visualDensity: VisualDensity.compact,
                side: c == null ? null : BorderSide(color: c),
                avatar: Icon(Icons.circle, size: 11, color: durum[x]!.durum.renk),
                label: Text(
                  agac.konu(x)!.alan == k.alan ? agac.konu(x)!.ad : '${_alan(agac.konu(x)!.alan).name} › ${agac.konu(x)!.ad}',
                  style: const TextStyle(fontSize: 12.5),
                ),
                onPressed: () => konuAc(context, x),
              ),
        ]);
    final gosterilen = _tumKavramlar ? kavramlar : kavramlar.take(12).toList();
    return Scaffold(
      backgroundColor: _krem,
      appBar: AppBar(backgroundColor: _koyuYesil, foregroundColor: _krem, title: Text(k.ad, maxLines: 1, overflow: TextOverflow.ellipsis)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
        children: [
          // başlık: alan, sıra, sayılar (hepsi veriden)
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
              decoration: BoxDecoration(color: Colors.white, border: Border(left: BorderSide(color: a.color, width: 5))),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${a.name} · $sira. konu', style: TextStyle(color: a.color, fontWeight: FontWeight.w800, fontSize: 12.5)),
                    const SizedBox(height: 4),
                    Text(k.ad, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, height: 1.2)),
                    const SizedBox(height: 6),
                    Text(
                      '${a.name} alanının ${agac.alanSirasi[k.alan]!.length} konusundan $sira.si. '
                      'Sınav sorularında ${k.soruSayisi} soru bu konuya bağlı; ${maddeler.length} madde${kume > 0 ? ', $kume bilgi birden çok soruda soruluyor' : ''}.',
                      style: const TextStyle(fontSize: 13, height: 1.35),
                    ),
                  ]),
                ),
                AlanGorseli(area: a, size: 64),
              ]),
            ),
          ),
          const SizedBox(height: 10),
          // öğrenme ve tekrar durumu
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: b.durum.renk, width: 1.5)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                _DurumEtiketi(b.durum),
                const SizedBox(width: 8),
                Expanded(child: Text(b.neden, style: const TextStyle(fontSize: 12.5))),
              ]),
              const SizedBox(height: 8),
              Text(
                'Madde: ${b.okunan}/${b.madde} okundu · Tekrar kartı: ${b.kart}${b.vadesiGelen > 0 ? ' (${b.vadesiGelen} tanesinin zamanı geldi)' : ''}\n'
                'Hazır sınavlarda: ${b.cozulen} soru çözüldü, ${b.dogru} doğru · Çözülmemiş yanlış: ${b.yanlis}',
                style: const TextStyle(fontSize: 12.5, height: 1.4),
              ),
              const SizedBox(height: 8),
              Wrap(spacing: 6, runSpacing: 6, children: [
                for (final (kod, ad) in const [('c', 'Çalışıyorum'), ('o', 'Öğrendim'), ('t', 'Tekrar gerekiyor'), (null, 'Otomatik')])
                  ChoiceChip(
                    visualDensity: VisualDensity.compact,
                    label: Text(ad, style: const TextStyle(fontSize: 12.5)),
                    selected: b.elle == kod,
                    selectedColor: _altin.withValues(alpha: 0.28),
                    onSelected: (_) => store.konuDurumKaydet(k.id, kod),
                  ),
              ]),
            ]),
          ),
          if (eksik.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: const Color(0xFFFFF3E0), borderRadius: BorderRadius.circular(14)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(
                  eksik.length == 1 ? 'Önce şu konuyu çalışman yararlı olur' : 'Önce şu konuları çalışman yararlı olur',
                  style: const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFFB86200)),
                ),
                const SizedBox(height: 2),
                const Text('Bu konu onların üzerine kurulu. İstersen yine de buradan devam edebilirsin.', style: TextStyle(fontSize: 12.5)),
                const SizedBox(height: 6),
                cipler([for (final o in eksik) o.id], c: const Color(0xFFE08A00)),
              ]),
            ),
          ],
          baslik('Çalışma rotası', 'Konuyu daha kolay öğrenmek için şu sırayı izle'),
          Card(
            margin: EdgeInsets.zero,
            elevation: 0,
            color: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: const BorderSide(color: Color(0xFFE4DDCE)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _KonuRotaAdimi(
                  no: '1',
                  ikon: Icons.menu_book_outlined,
                  baslik: 'Önce konu anlatımını oku',
                  aciklama: maddeler.isEmpty
                      ? 'Bu başlıkta ayrı madde bulunmuyor. Aşağıdaki soruların açıklamalarını ve bağlantılı konuları incele.'
                      : '${maddeler.length} kısa konu maddesini sırayla incele; önemli kavramları favorilerine veya notlarına ekle.',
                  renk: a.color,
                ),
                const Divider(height: 18),
                _KonuRotaAdimi(
                  no: '2',
                  ikon: Icons.quiz_outlined,
                  baslik: 'Ardından kendini dene',
                  aciklama: k.soruSayisi == 0
                      ? 'Bu başlığa eşlenmiş soru yok. İlişkili konulardan çalışmaya devam edebilirsin.'
                      : 'Önce 10 soruluk testi çöz. Sonuç, bu konudaki eksiklerini görmene yardım eder.',
                  renk: a.color,
                ),
                const Divider(height: 18),
                _KonuRotaAdimi(
                  no: '3',
                  ikon: Icons.replay_outlined,
                  baslik: 'Yanlışlarını tekrar et',
                  aciklama: b.yanlisSorular.isEmpty
                      ? 'Henüz kayıtlı yanlışın yok. Testten sonra bu bölümde yanlışların görünür.'
                      : '${b.yanlisSorular.length} yanlış sorun var. Yeni konuya geçmeden önce yeniden çöz.',
                  renk: a.color,
                ),
                if (k.onKosul.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  const Text('Bu konudan önce', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5)),
                  const SizedBox(height: 5),
                  cipler(k.onKosul, c: const Color(0xFFE08A00)),
                ],
                if (k.sonra.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  const Text('Bundan sonra öğrenebileceklerin', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5)),
                  const SizedBox(height: 5),
                  cipler(k.sonra, c: const Color(0xFF2E7D4F)),
                ],
              ]),
            ),
          ),
          const SizedBox(height: 4),
          baslik('Sorular', '${k.soruSayisi} soru bu konuya bağlı (otomatik eşleme; elle kontrolde %86–91 doğru)'),
          Wrap(spacing: 8, runSpacing: 8, children: [
            FilledButton.icon(
              onPressed: k.soruSayisi == 0 ? null : () => _testAc(context, agac, k, 10),
              icon: const Icon(Icons.quiz),
              label: const Text('10 soruluk konu testi'),
            ),
            if (k.soruSayisi >= 20) OutlinedButton(onPressed: () => _testAc(context, agac, k, 20), child: const Text('20 soru')),
            if (b.yanlisSorular.isNotEmpty)
              OutlinedButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => KonuTestScreen(baslik: '${k.ad} · yanlışlar', soruIdleri: b.yanlisSorular.take(30).toList())),
                ),
                icon: const Icon(Icons.replay),
                label: Text('Yanlışlarını çöz (${b.yanlisSorular.length})'),
              ),
            TextButton.icon(
              onPressed: k.soruSayisi == 0 ? null : () => Navigator.push(context, MaterialPageRoute(builder: (_) => KonuSorulariScreen(konuId: k.id))),
              icon: const Icon(Icons.list),
              label: const Text('Soruları listele'),
            ),
          ]),
          baslik('Alt konular (maddeler)'),
          if (maddeler.isEmpty)
            const Text('Bu konunun henüz kendi maddesi yok; sorular ve açıklamaları üzerinden çalışılır.', style: TextStyle(fontSize: 13))
          else
            for (final e in maddeler)
              Card(
                margin: const EdgeInsets.only(bottom: 6),
                child: ListTile(
                  leading: Text(e.icon.isEmpty ? '📄' : e.icon, style: const TextStyle(fontSize: 22)),
                  title: Text(e.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: e.summary.isEmpty ? null : Text(e.summary, maxLines: 2, overflow: TextOverflow.ellipsis),
                  trailing: store.read.contains(e.id) ? const Icon(Icons.check, color: Color(0xFF2E7D4F)) : null,
                  onTap: () => openEntry(context, e.id),
                ),
              ),
          if (k.ilgili.isNotEmpty) ...[baslik('İlişkili konular'), cipler(k.ilgili, c: _ilgRenk)],
          if (k.karsilastir.isNotEmpty) ...[baslik('Karşılaştırılacak konular', 'Kavramları birbirine karıştırılıyor'), cipler(k.karsilastir, c: _karsRenk)],
          if (kavramlar.isNotEmpty) ...[
            baslik('İlgili kavramlar', 'Bağlantı haritasından: bu konunun maddelerinde ve sorularında geçen kişi, kavram, eser ve olaylar'),
            Wrap(spacing: 6, runSpacing: 6, children: [
              for (final (bg, _) in gosterilen)
                ActionChip(
                  visualDensity: VisualDensity.compact,
                  label: Text('${bg.ikon} ${bg.ad}', style: const TextStyle(fontSize: 12.5)),
                  onPressed: () => baglantiAc(context, bg),
                ),
              if (kavramlar.length > 12)
                TextButton(
                  onPressed: () => setState(() => _tumKavramlar = !_tumKavramlar),
                  child: Text(_tumKavramlar ? 'Daha az' : 'Tümü (${kavramlar.length})'),
                ),
            ]),
          ],
          if (kar.isNotEmpty) ...[
            baslik('Sınavda karıştırılan kavramlar', 'Soruların şıklarında birbirinin yerine en sık konanlar'),
            for (final g in kar)
              Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Wrap(spacing: 6, runSpacing: 6, children: [
                    for (final t in g.kavramlar)
                      Chip(visualDensity: VisualDensity.compact, label: Text(t, style: const TextStyle(fontSize: 12.5)), side: const BorderSide(color: _karsRenk)),
                  ]),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Future<void> _testAc(BuildContext context, KonuAgaci agac, Konu k, int adet) async {
    final plan = await PlanHafta.yukle();
    if (!context.mounted) return;
    final secim = konuTestiSecimi(agac, k.id, adet, buHafta: PlanHafta.buHafta(plan)?.sinavlar ?? const [], tohum: Random().nextInt(1 << 30));
    if (secim.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Bu konuda çözülmemiş soru kalmadı. Yanlışlarını ya da soru listesini kullanabilirsin.')));
      return;
    }
    Navigator.push(context, MaterialPageRoute(settings: RouteSettings(name: 'konu-test:${k.id}'), builder: (_) => KonuTestScreen(baslik: k.ad, soruIdleri: secim)));
  }
}


/// Konu ekranında öğrenme sırasını görünür kılan kısa, üç adımlı rehber.
class _KonuRotaAdimi extends StatelessWidget {
  final String no, baslik, aciklama;
  final IconData ikon;
  final Color renk;
  const _KonuRotaAdimi({
    required this.no,
    required this.ikon,
    required this.baslik,
    required this.aciklama,
    required this.renk,
  });

  @override
  Widget build(BuildContext context) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 17,
            backgroundColor: renk.withValues(alpha: 0.12),
            child: Text(no, style: TextStyle(color: renk, fontWeight: FontWeight.w900)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Icon(ikon, size: 17, color: renk),
                const SizedBox(width: 5),
                Expanded(child: Text(baslik, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5))),
              ]),
              const SizedBox(height: 3),
              Text(aciklama, style: const TextStyle(fontSize: 12.5, height: 1.35, color: Color(0xFF5E625F))),
            ]),
          ),
        ],
      );
}

/// Konuya bağlı mevcut sorular; durumları (doğru, yanlış, çözülmedi) cevap kayıtlarından okunur.
class KonuSorulariScreen extends StatelessWidget {
  final String konuId;
  const KonuSorulariScreen({super.key, required this.konuId});

  @override
  Widget build(BuildContext context) {
    final agac = KonuAgaci.hazir!;
    final k = agac.konu(konuId)!;
    final ids = [for (final id in agac.konuSorulari(konuId)) if (konuListesindeGorunur(id)) id];
    return Scaffold(
      backgroundColor: _krem,
      appBar: AppBar(backgroundColor: _koyuYesil, foregroundColor: _krem, title: Text('${k.ad} · ${ids.length} soru', maxLines: 1, overflow: TextOverflow.ellipsis)),
      body: ListView.builder(
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 24),
        itemCount: ids.length,
        itemBuilder: (context, i) {
          final id = ids[i];
          final p = id.split(':');
          String kaynak;
          Widget durum;
          if (p[0] == 's') {
            final n = int.parse(p[1]), j = int.parse(p[2]);
            kaynak = 'Hazır sınav $n, soru ${j + 1}';
            final cv = store.sinav[n];
            final a = cv != null && j < cv.length ? cv[j] : -1;
            final kc = store.konuCevap[id];
            durum = a >= 0
                ? (a == agac.sinavDogru(n, j) ? const Icon(Icons.check_circle, color: Color(0xFF2E7D4F)) : const Icon(Icons.cancel, color: Color(0xFFC0392B)))
                : _konuCevapIkonu(kc);
          } else {
            final j = int.parse(p[1]);
            kaynak = 'Madde testi';
            final kc = store.konuCevap[id];
            durum = kc != null
                ? _konuCevapIkonu(kc)
                : j < content.questions.length && store.isWrongBefore(content.questions[j])
                    ? const Icon(Icons.cancel, color: Color(0xFFC0392B))
                    : const Icon(Icons.radio_button_unchecked, color: Colors.black38);
          }
          return Card(
            margin: const EdgeInsets.only(bottom: 6),
            child: ListTile(
              leading: durum,
              title: FutureBuilder<Question?>(
                future: soruGetir(id, sinavYukle, content.questions),
                builder: (context, s) => Text(s.data?.text ?? '…', maxLines: 2, overflow: TextOverflow.ellipsis),
              ),
              subtitle: Text(kaynak, style: const TextStyle(fontSize: 12)),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => KonuTestScreen(baslik: k.ad, soruIdleri: [id]))),
            ),
          );
        },
      ),
    );
  }
}

Widget _konuCevapIkonu(KonuCevap? kc) => kc == null
    ? const Icon(Icons.radio_button_unchecked, color: Colors.black38)
    : kc.atlandi
        ? const Icon(Icons.skip_next, color: Colors.black45)
        : kc.dogru == true
            ? const Icon(Icons.check_circle, color: Color(0xFF2E7D4F))
            : const Icon(Icons.cancel, color: Color(0xFFC0392B));

/// Konunun soru listesinde görünür mü: 91–100. sınavlar son iki haftaya saklı; o sınav bitmeden soruları gösterilmez.
bool konuListesindeGorunur(String id) {
  final p = id.split(':');
  if (p.length != 3 || p[0] != 's') return true;
  final n = int.tryParse(p[1]) ?? 0;
  return n < sakliSinavIlk || sinavBitti(store, n);
}

/// Konu sayfasındaki konu testi için soru seçimi: daha önce cevaplanmamış (atlanmamış) sorular; 91–100,
/// bu haftanın ve yarım bırakılmış sınavların soruları hariç; aynı bilgiyi soran iki soru birlikte gelmez.
List<String> konuTestiSecimi(KonuAgaci agac, String konuId, int adet, {Iterable<int> buHafta = const [], int tohum = 0}) => konuSorulariSec(
      agac: agac,
      konular: [konuId],
      adet: adet,
      cevaplanan: cevaplananSorular(store, content.questions),
      haricSinavlar: konuSorusuHaricSinavlar(store, buHafta),
      tohum: tohum,
    );

/// Konu testi: seçilen soruları sırayla sorar. Her cevap kaydedilir (konuCevap: cevap, gün, doğru mu); hazır sınav
/// sorusu sınav cevaplarına yazılmaz. Madde testi sorularının yanlışları "Yanlışlarım"a düşer (markQuiz), hazır sınav
/// sorularınınkiler de "Konu testi" kaynağıyla. Eşleşen konu gösterilir; konusu uyuşmayan soru atlanabilir (yanlış sayılmaz).
class KonuTestScreen extends StatefulWidget {
  final String baslik;
  final List<String> soruIdleri;
  final bool konuAtlama; // "konu uyuşmuyor, atla" düğmesi (yanlış tekrarında kapalı)
  const KonuTestScreen({super.key, required this.baslik, required this.soruIdleri, this.konuAtlama = true});

  @override
  State<KonuTestScreen> createState() => _KonuTestScreenState();
}

class _KonuTestScreenState extends State<KonuTestScreen> {
  List<(String, Question)>? _qs;
  int _i = 0, _dogru = 0, _atlanan = 0;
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
    store.konuCevapKaydet(id, k, ok);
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
          if (_konuAdi(id) != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Row(children: [
                const Icon(Icons.hub_outlined, size: 16, color: _koyuYesil),
                const SizedBox(width: 6),
                Expanded(
                  child: Text('Eşleşen konu: ${_konuAdi(id)}', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: _koyuYesil)),
                ),
              ]),
            ),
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
          if (_secim == null && widget.konuAtlama)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => _atla(id),
                icon: const Icon(Icons.skip_next, size: 18),
                label: const Text('Konu uyuşmuyor, atla'),
              ),
            ),
          if (_secim != null) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: a.color.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(12)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(_secim == q.answer ? 'Doğru!' : 'Doğru cevap: ${harf[q.answer]}) ${q.options[q.answer]}', style: const TextStyle(fontWeight: FontWeight.w800)),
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

  String? _konuAdi(String id) {
    final a = KonuAgaci.hazir;
    final k = a?.soruKonusu(id);
    return k == null ? null : a!.konu(k)?.ad;
  }

  void _atla(String id) {
    store.konuSorusuAtla(id);
    setState(() {
      _atlanan++;
      _i++;
      _secim = null;
    });
  }

  Widget _sonuc(BuildContext context, int n) {
    const harf = ['A', 'B', 'C', 'D', 'E'];
    return Scaffold(
      appBar: AppBar(title: const Text('Sonuç')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(child: Text('$_dogru / ${n - _atlanan}', style: const TextStyle(fontSize: 48, fontWeight: FontWeight.w900))),
          const SizedBox(height: 6),
          Center(child: Text(widget.baslik, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700))),
          if (_atlanan > 0)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text('$_atlanan soru konusu uyuşmadığı için atlandı; yanlış sayılmadı.', textAlign: TextAlign.center, style: const TextStyle(color: Colors.black54)),
            ),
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
