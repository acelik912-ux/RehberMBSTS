import 'package:flutter/material.dart';

import '../app_state.dart';
import '../baglanti.dart';
import '../content.dart';
import '../tablolar.dart';
import 'baglanti_screen.dart';
import 'hadis_ornek_screen.dart';

const _oabtRenk = Color(0xFF6A3D9A);
Color _renk(Tablo t) => t.mbstsDisi ? _oabtRenk : areaById(t.alan).color;
String _alanAdi(Tablo t) => t.mbstsDisi ? 'ÖABT (MBSTS dışı)' : areaById(t.alan).name;

/// "a; b; c" biçimindeki listeleri alt alta yazar.
/// Türkçe büyük harf (i → İ, ı → I).
String _buyuk(String s) => s.replaceAll('i', 'İ').replaceAll('ı', 'I').toUpperCase();

String _hucreMetni(String s) {
  final p = s.split('; ');
  return p.length >= 3 ? p.map((x) => '• $x').join('\n') : s;
}

/// Tablolar bölümü: bizim alan tabloları + DKAB ÖABT tabloları.
class TablolarScreen extends StatelessWidget {
  const TablolarScreen({super.key});

  @override
  Widget build(BuildContext context) => FutureBuilder<List<Tablo>>(
        future: Tablo.yukle(),
        builder: (context, snap) {
          final l = snap.data;
          return Scaffold(
            appBar: AppBar(
              title: const Text('Tablolar'),
              actions: [
                if (l != null)
                  IconButton(
                    tooltip: 'Tablolarda ara',
                    icon: const Icon(Icons.search),
                    onPressed: () => Navigator.push(context, MaterialPageRoute(settings: const RouteSettings(name: 'tablo-ara'), builder: (_) => _TabloAra(tablolar: l))),
                  ),
              ],
            ),
            body: l == null
                ? const Center(child: CircularProgressIndicator())
                : ListView(padding: const EdgeInsets.all(14), children: [
                    const Text(
                      'Konu–cevap tabloları. Tabloyu açınca iki parmakla yakınlaştır: yazılar resim değil, gerçek yazı olduğu için her büyüklükte net görünür. "Cevapları gizle" ile kendini dene.',
                      style: TextStyle(fontSize: 14, height: 1.4),
                    ),
                    const SizedBox(height: 14),
                    _Baslik('Bizim bilgilerimiz', 'Uygulamadaki konu özetleri, terimler, sorular ve örnek hadisler'),
                    for (final t in l.where((t) => t.bizim)) _TabloKart(t: t),
                    const SizedBox(height: 14),
                    _Baslik('DKAB ÖABT tabloları', 'Gönderdiğin görsellerden yazıya aktarıldı'),
                    for (final t in l.where((t) => !t.bizim)) _TabloKart(t: t),
                    const SizedBox(height: 10),
                    const Text(
                      'DKAB tabloları Instagram\'daki @dkabdhbttablo hesabının görsellerinden yazıya aktarıldı; resimli simgeler yerine emoji kullanıldı. ⚠️ işaretli satırlarda kaynaktaki bilgi şüpheli görünüyor. Görselde kesik olan satırlar her tablonun başında yazıyor.',
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ]),
          );
        },
      );
}

class _Baslik extends StatelessWidget {
  final String t, alt;
  const _Baslik(this.t, this.alt);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(t, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
          Text(alt, style: const TextStyle(fontSize: 12.5, color: Colors.grey)),
        ]),
      );
}

class _TabloKart extends StatelessWidget {
  final Tablo t;
  const _TabloKart({required this.t});
  @override
  Widget build(BuildContext context) {
    final r = _renk(t);
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(backgroundColor: r.withValues(alpha: 0.14), child: Text(t.ikon, style: const TextStyle(fontSize: 20))),
        title: Text(t.ad, style: const TextStyle(fontWeight: FontWeight.w800)),
        subtitle: Text('${_alanAdi(t)} · ${t.satirSayisi} satır${t.bolumler.length > 1 ? ' · ${t.bolumler.length} bölüm' : ''}'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => t.id == hadisOrnekId
            ? hadisOrnekAc(context)
            : Navigator.push(context, MaterialPageRoute(settings: RouteSettings(name: 'tablo:${t.id}'), builder: (_) => TabloScreen(tablo: t))),
      ),
    );
  }
}

/// Tek tablo: yakınlaştırılabilir, keskin yazılı tablo görünümü.
class TabloScreen extends StatefulWidget {
  final Tablo tablo;
  const TabloScreen({super.key, required this.tablo});
  @override
  State<TabloScreen> createState() => _TabloScreenState();
}

class _TabloScreenState extends State<TabloScreen> {
  final _tc = TransformationController();
  bool _gizli = false;
  final _acik = <String>{};
  double _sigdir = 1;
  bool _hazir = false;

  @override
  void initState() {
    super.initState();
    Baglanti.yukle().then((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tc.dispose();
    super.dispose();
  }

  /// Tablonun çizildiği genişlik: sütun sayısına göre; telefondan genişse ekrana sığdırılarak açılır.
  double _genislik(double ekran) => [ekran, 76.0 + 175.0 * widget.tablo.enCokSutun].reduce((a, b) => a > b ? a : b);

  @override
  Widget build(BuildContext context) {
    final t = widget.tablo;
    final renk = _renk(t);
    return Scaffold(
      appBar: AppBar(
        title: Text(t.ad),
        actions: [
          IconButton(
            tooltip: _gizli ? 'Cevapları göster' : 'Cevapları gizle',
            icon: Icon(_gizli ? Icons.visibility : Icons.visibility_off),
            onPressed: () => setState(() {
              _gizli = !_gizli;
              _acik.clear();
            }),
          ),
          IconButton(
            tooltip: 'Ekrana sığdır',
            icon: const Icon(Icons.fit_screen),
            onPressed: () => _tc.value = Matrix4.diagonal3Values(_sigdir, _sigdir, 1),
          ),
        ],
      ),
      body: LayoutBuilder(builder: (context, c) {
        final w = _genislik(c.maxWidth);
        final s = c.maxWidth / w;
        if (s != _sigdir || !_hazir) {
          _sigdir = s;
          if (!_hazir) {
            _hazir = true;
            _tc.value = Matrix4.diagonal3Values(s, s, 1);
          } else {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) _tc.value = Matrix4.diagonal3Values(s, s, 1);
            });
          }
        }
        return InteractiveViewer(
          transformationController: _tc,
          constrained: false,
          minScale: s,
          maxScale: 6,
          boundaryMargin: const EdgeInsets.all(24),
          child: RepaintBoundary(
            child: Container(
              width: w,
              color: Colors.white,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 10, 10, 40),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(color: renk, borderRadius: BorderRadius.circular(10)),
                    child: Row(children: [
                      Text(t.ikon, style: const TextStyle(fontSize: 26)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(_buyuk(t.ad), style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w900)),
                          Text('${_alanAdi(t)} · ${t.satirSayisi} satır', style: const TextStyle(color: Colors.white70, fontSize: 12.5)),
                        ]),
                      ),
                    ]),
                  ),
                  for (final n in t.notlar)
                    Padding(padding: const EdgeInsets.only(top: 6), child: Text('ℹ️ $n', style: const TextStyle(fontSize: 12.5, color: Colors.black54))),
                  const Padding(
                    padding: EdgeInsets.only(top: 6),
                    child: Text('🔗 Numarası halkalı satırlara dokun: o satırdaki kişi, eser ve kavramların uygulamadaki bütün bağlantıları açılır.', style: TextStyle(fontSize: 12.5, color: Colors.black54)),
                  ),
                  if (_gizli)
                    const Padding(
                      padding: EdgeInsets.only(top: 6),
                      child: Text('Cevaplar gizli: görmek için kutuya dokun.', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                    ),
                  for (var bi = 0; bi < t.bolumler.length; bi++) ..._bolum(context, bi, t.bolumler[bi], renk),
                ]),
              ),
            ),
          ),
        );
      }),
    );
  }

  List<Widget> _bolum(BuildContext context, int bi, TabloBolum b, Color renk) {
    final kenar = BorderSide(color: renk.withValues(alpha: 0.25));
    return [
      const SizedBox(height: 12),
      if (b.baslik.isNotEmpty)
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(color: renk.withValues(alpha: 0.85), borderRadius: const BorderRadius.vertical(top: Radius.circular(8))),
          child: Text(b.baslik, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15)),
        ),
      Table(
        border: TableBorder(horizontalInside: kenar, verticalInside: kenar, left: kenar, right: kenar, bottom: kenar, top: kenar),
        columnWidths: {
          0: const FixedColumnWidth(34),
          1: const FixedColumnWidth(38),
          for (var i = 0; i < b.sutun.length; i++) i + 2: FlexColumnWidth(i == 0 ? 1.0 : 1.1),
        },
        defaultVerticalAlignment: TableCellVerticalAlignment.middle,
        children: [
          TableRow(
            decoration: BoxDecoration(color: renk.withValues(alpha: 0.9)),
            children: [
              _baslikHucre('No'),
              _baslikHucre(''),
              for (final s in b.sutun) _baslikHucre(s),
            ],
          ),
          for (var ri = 0; ri < b.satir.length; ri++) _satir(context, '$bi:$ri', b.satir[ri], b.sutun, renk, ri.isOdd),
        ],
      ),
    ];
  }

  Widget _noHucre(BuildContext context, String anahtar, TabloSatir r, Color renk) {
    final yer = 't:${widget.tablo.id}:$anahtar';
    final bagli = Baglanti.yerde(yer).isNotEmpty;
    final no = Text('${r.no}', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w900, color: renk, fontSize: 13));
    if (!bagli) return Padding(padding: const EdgeInsets.all(4), child: no);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => baglantiPenceresi(context, yer),
      child: Center(
        child: Container(
          width: 28,
          height: 28,
          alignment: Alignment.center,
          decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: renk, width: 1.5)),
          child: Text('${r.no}', style: TextStyle(fontWeight: FontWeight.w900, color: renk, fontSize: r.no >= 100 ? 10.5 : 12)),
        ),
      ),
    );
  }

  Widget _baslikHucre(String s) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
        child: Text(s, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13)),
      );

  TableRow _satir(BuildContext context, String anahtar, TabloSatir r, List<String> sutun, Color renk, bool tek) {
    final link = r.madde.isNotEmpty && entryExists(r.madde);
    return TableRow(
      decoration: BoxDecoration(color: tek ? renk.withValues(alpha: 0.05) : Colors.white),
      children: [
        _noHucre(context, anahtar, r, renk),
        Padding(padding: const EdgeInsets.all(4), child: Text(r.ikon, textAlign: TextAlign.center, style: const TextStyle(fontSize: 20))),
        for (var i = 0; i < r.hucre.length; i++)
          if (i == 0)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: link ? () => openEntry(context, r.madde) : null,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 6),
                child: Text.rich(TextSpan(children: [
                  TextSpan(text: r.hucre[0]),
                  if (link) TextSpan(text: ' ↗', style: TextStyle(color: renk)),
                ]), style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, height: 1.3, color: Color(0xFF1E2430))),
              ),
            )
          else
            _cevapHucre('$anahtar:$i', r.hucre[i], i, renk, vurgu: i == 1 && (!widget.tablo.bizim || sutun[1] == 'Cevap')),
      ],
    );
  }

  Widget _cevapHucre(String anahtar, String s, int i, Color renk, {required bool vurgu}) {
    final kapali = _gizli && !_acik.contains(anahtar);
    final stil = TextStyle(
      fontSize: 13.5,
      height: 1.3,
      fontWeight: vurgu ? FontWeight.w700 : FontWeight.w500,
      fontStyle: i >= 2 && widget.tablo.bizim ? FontStyle.italic : FontStyle.normal,
      color: vurgu ? const Color(0xFF8B1E1E) : const Color(0xFF333A45),
    );
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _gizli ? () => setState(() => _acik.contains(anahtar) ? _acik.remove(anahtar) : _acik.add(anahtar)) : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 6),
        child: kapali
            ? Container(
                height: 22,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: renk.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(6)),
                child: Text('dokun', style: TextStyle(fontSize: 11, color: renk)),
              )
            : Text(_hucreMetni(s), textAlign: vurgu && s.length < 60 ? TextAlign.center : TextAlign.start, style: stil),
      ),
    );
  }
}

/// Bütün tablolarda arama.
class _TabloAra extends StatefulWidget {
  final List<Tablo> tablolar;
  const _TabloAra({required this.tablolar});
  @override
  State<_TabloAra> createState() => _TabloAraState();
}

class _TabloAraState extends State<_TabloAra> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final q = norm(_q.trim());
    final sonuc = <(Tablo, TabloBolum, TabloSatir)>[];
    if (q.length >= 2) {
      for (final t in widget.tablolar) {
        for (final b in t.bolumler) {
          for (final r in b.satir) {
            if (r.hucre.any((h) => norm(h).contains(q))) sonuc.add((t, b, r));
          }
        }
      }
    }
    return Scaffold(
      appBar: AppBar(
        title: TextField(
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Tablolarda ara…', border: InputBorder.none),
          onChanged: (v) => setState(() => _q = v),
        ),
      ),
      body: q.length < 2
          ? const Center(child: Text('En az iki harf yaz.'))
          : ListView(padding: const EdgeInsets.all(12), children: [
              Text('${sonuc.length} satır bulundu${sonuc.length > 150 ? ' (ilk 150 gösteriliyor)' : ''}', style: const TextStyle(fontSize: 12.5, color: Colors.grey)),
              const SizedBox(height: 6),
              for (final (t, b, r) in sonuc.take(150))
                Card(
                  margin: const EdgeInsets.only(bottom: 6),
                  child: ListTile(
                    leading: Text(r.ikon, style: const TextStyle(fontSize: 22)),
                    title: Text(r.hucre.first, style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(
                      '${[for (var i = 1; i < r.hucre.length; i++) if (r.hucre[i].isNotEmpty) '${b.sutun[i]}: ${r.hucre[i]}'].join('\n')}\n${t.ad}${b.baslik.isEmpty ? '' : ' · ${b.baslik}'} · ${r.no}',
                    ),
                    isThreeLine: true,
                    onTap: () => r.madde.isNotEmpty && entryExists(r.madde)
                        ? openEntry(context, r.madde)
                        : Navigator.push(context, MaterialPageRoute(settings: RouteSettings(name: 'tablo:${t.id}'), builder: (_) => TabloScreen(tablo: t))),
                  ),
                ),
            ]),
    );
  }
}
