// ÖSYM düzeninde 60 soruluk hazır sınavlar: content/sinav/sNNN.txt -> assets/content/sinav_NNN.json (tool/build_content.py).
// Bir seçeneğe dokununca doğru/yanlış hemen görünür; doğru da yanlış da olsa açıklama gösterilir.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../app_state.dart';
import '../baglanti.dart';
import '../content.dart';
import '../tts.dart';
import '../widgets/read_bar.dart';
import 'baglanti_screen.dart' show baglantiAc;
import 'konu_haritasi_screen.dart' show KonuCipi;

const _harf = ['A', 'B', 'C', 'D', 'E'];
const _bos = 9; // "boş bırak, cevabı göster"

String _no(int n) => n.toString().padLeft(3, '0');

final _sinavOnbellek = <int, List<Question>>{};

Future<List<Question>> sinavYukle(int n) async {
  final c = _sinavOnbellek[n];
  if (c != null) return c;
  final j = jsonDecode(await rootBundle.loadString('assets/content/sinav_${_no(n)}.json')) as List;
  return _sinavOnbellek[n] = [for (final q in j) Question.fromJson(q as Map<String, dynamic>)];
}

/// Hazır sınavlarda yanlış yapılan ya da "boş bırak, cevabı göster" denen soru.
class SinavYanlis {
  final int n, i, cevap;
  final Question q;
  const SinavYanlis(this.n, this.i, this.cevap, this.q);
  bool get bos => cevap == _bos;
}

/// Çözülen bütün hazır sınavlardaki yanlış/bilinmeyen sorular ("öğrendim" denenler hariç), son sınav önce.
Future<List<SinavYanlis>> sinavYanlislari() async {
  final out = <SinavYanlis>[];
  final nolar = store.sinav.keys.toList()..sort((a, b) => b.compareTo(a));
  for (final n in nolar) {
    final ans = store.sinav[n]!;
    if (!ans.any((a) => a >= 0)) continue;
    final qs = await sinavYukle(n);
    for (var i = 0; i < qs.length && i < ans.length; i++) {
      final a = ans[i];
      if (a < 0 || a == qs[i].answer || store.sinavOgrenildi(n, i)) continue;
      out.add(SinavYanlis(n, i, a, qs[i]));
    }
  }
  return out;
}

/// DİB-MBSTS'de yanlışlar dikkate alınmaz: ham puan = doğru sayısı
/// (ÖSYM 2025 kılavuzu). Yanlış parametresi bilinçli olarak kullanılmıyor.
double sinavNet(int dogru, int yanlis) => dogru.toDouble();

(int, int, int) sinavOzet(List<Question> qs, List<int> ans) {
  var d = 0, y = 0, b = 0;
  for (var i = 0; i < qs.length; i++) {
    final a = i < ans.length ? ans[i] : -1;
    if (a < 0 || a == _bos) {
      b++;
    } else if (a == qs[i].answer) {
      d++;
    } else {
      y++;
    }
  }
  return (d, y, b);
}

class SinavlarScreen extends StatefulWidget {
  const SinavlarScreen({super.key});

  @override
  State<SinavlarScreen> createState() => _SinavlarScreenState();
}

class _SinavlarScreenState extends State<SinavlarScreen> {
  List<int>? _liste;

  @override
  void initState() {
    super.initState();
    rootBundle.loadString('assets/content/sinavlar.json').then((s) {
      if (mounted) setState(() => _liste = [for (final x in jsonDecode(s) as List) x as int]);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = _liste;
    return Scaffold(
      appBar: AppBar(title: const Text('ÖSYM tarzı sınavlar')),
      body: l == null
          ? const Center(child: CircularProgressIndicator())
          : ListenableBuilder(
              listenable: store,
              builder: (context, _) => ListView(padding: const EdgeInsets.all(12), children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 4, 4, 10),
                  child: Text(
                    '${l.length} sınav hazır. Her sınav 60 soru: Fıkıh 20, Kur\'an 7, Tefsir 7, Kelam 7, Hadis 7, Siyer 7, Mezhepler 3, Dinler 2. Şıka dokununca doğru/yanlış ve açıklama hemen görünür.',
                    style: const TextStyle(fontSize: 14, height: 1.4),
                  ),
                ),
                GridView.count(
                  crossAxisCount: 4,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 1.15,
                  children: [
                    for (final n in l)
                      _Kutu(
                        n: n,
                        cevap: store.sinav[n],
                        onTap: () => Navigator.push(context, MaterialPageRoute(settings: RouteSettings(name: 'sinav:$n'), builder: (_) => SinavTestScreen(n: n))),
                      ),
                  ],
                ),
              ]),
            ),
    );
  }
}

class _Kutu extends StatelessWidget {
  final int n;
  final List<int>? cevap;
  final VoidCallback onTap;
  const _Kutu({required this.n, required this.cevap, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final yapilan = cevap?.where((a) => a >= 0).length ?? 0;
    final bitti = yapilan >= 60;
    final renk = bitti ? const Color(0xFF2E7D32) : (yapilan > 0 ? const Color(0xFFB9862F) : const Color(0xFF2B4C7E));
    return Material(
      color: renk.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(border: Border.all(color: renk, width: 1.4), borderRadius: BorderRadius.circular(12)),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Text('$n', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: renk)),
            Text(yapilan == 0 ? 'başla' : (bitti ? 'bitti' : '$yapilan/60'), style: TextStyle(fontSize: 11.5, color: renk)),
          ]),
        ),
      ),
    );
  }
}

class SinavTestScreen extends StatefulWidget {
  final int n;
  const SinavTestScreen({super.key, required this.n});

  @override
  State<SinavTestScreen> createState() => _SinavTestScreenState();
}

class _SinavTestScreenState extends State<SinavTestScreen> {
  List<Question>? _qs;
  List<int> _ans = List.filled(60, -1);
  int _i = 0;

  @override
  void initState() {
    super.initState();
    Baglanti.yukle().then((_) {
      if (mounted) setState(() {});
    });
    sinavYukle(widget.n).then((q) {
      if (!mounted) return;
      final eski = store.sinav[widget.n];
      setState(() {
        _qs = q;
        _ans = [for (var i = 0; i < q.length; i++) eski != null && i < eski.length ? eski[i] : -1];
        // kaldığın yerden: ilk cevaplanmamış soru
        final ilk = _ans.indexWhere((a) => a < 0);
        _i = ilk < 0 ? 0 : ilk;
      });
    });
  }

  final Set<int> _kartaEklendi = {};

  void _sec(int k) {
    if (_ans[_i] >= 0) return;
    final q = _qs![_i];
    setState(() => _ans[_i] = k);
    store.sinav[widget.n] = List.of(_ans);
    store.gunlukSinavCevap(widget.n, _i, k == q.answer);
    store.yanlisTekrarIsle('s:${widget.n}:$_i', k == q.answer); // yanlış/boş: 1–3–7 gün tekrar planı
    if (k != q.answer) {
      // yanlış ya da boş: Yanlışlarım'a düşer, konusu tekrar kartına girer
      store.visual.remove('sy:${widget.n}:$_i');
      if (entryExists(q.entryId) && store.yanlisKonu(q.entryId)) _kartaEklendi.add(_i);
    }
    store.save();
  }

  void _git(int i) => setState(() => _i = i.clamp(0, _qs!.length - 1));

  Future<void> _sifirla() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Sınav sıfırlansın mı?'),
        content: const Text('Bu sınavdaki cevapların silinir, baştan çözersin.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Vazgeç')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Sıfırla')),
        ],
      ),
    );
    if (ok != true) return;
    setState(() {
      _ans = List.filled(_qs!.length, -1);
      _i = 0;
    });
    store.sinav.remove(widget.n);
    store.visual.removeWhere((k, _) => k.startsWith('sy:${widget.n}:'));
    store.save();
  }

  void _ozet() {
    final (d, y, b) = sinavOzet(_qs!, _ans);
    showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('Sınav ${widget.n} sonucu'),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Doğru: $d   Yanlış: $y   Boş: $b', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text('Ham puan: ${sinavNet(d, y).toStringAsFixed(0)} / ${_qs!.length}  (MBSTS\'de yanlış doğruyu götürmez; boş bırakma)'),
          const SizedBox(height: 10),
          for (final a in areas.where((a) => a.questions > 0))
            Builder(builder: (_) {
              var dd = 0, yy = 0, tt = 0;
              for (var i = 0; i < _qs!.length; i++) {
                if (_qs![i].area != a.id) continue;
                tt++;
                if (_ans[i] >= 0 && _ans[i] != _bos) {
                  if (_ans[i] == _qs![i].answer) {
                    dd++;
                  } else {
                    yy++;
                  }
                }
              }
              return Text('${a.name}: $dd doğru, $yy yanlış / $tt', style: const TextStyle(fontSize: 14));
            }),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Tamam')),
        ],
      ),
    );
  }

  void _liste() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      builder: (c) => SafeArea(
        child: GridView.count(
          shrinkWrap: true,
          crossAxisCount: 10,
          padding: const EdgeInsets.all(12),
          mainAxisSpacing: 6,
          crossAxisSpacing: 6,
          children: [
            for (var i = 0; i < _qs!.length; i++)
              GestureDetector(
                onTap: () {
                  Navigator.pop(c);
                  _git(i);
                },
                child: Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: _ans[i] < 0
                        ? Colors.grey.shade200
                        : (_ans[i] == _bos ? Colors.amber.shade200 : (_ans[i] == _qs![i].answer ? Colors.green.shade200 : Colors.red.shade200)),
                    borderRadius: BorderRadius.circular(8),
                    border: i == _i ? Border.all(width: 2) : null,
                  ),
                  child: Text('${i + 1}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final qs = _qs;
    if (qs == null) return Scaffold(appBar: AppBar(title: Text('Sınav ${widget.n}')), body: const Center(child: CircularProgressIndicator()));
    final q = qs[_i];
    final a = _ans[_i];
    final acik = a >= 0;
    final ar = areas.firstWhere((x) => x.id == q.area, orElse: () => areas.first);
    return Readable(
      label: 'Sınav ${widget.n}, soru ${_i + 1}',
      items: () => [questionItem(q, no: _i + 1, withAnswer: acik, chosen: acik && a != _bos ? a : null)],
      child: Scaffold(
        appBar: AppBar(
          title: Text('Sınav ${widget.n} · ${_i + 1}/${qs.length}', style: const TextStyle(fontSize: 17)),
          actions: [
            IconButton(tooltip: 'Soru listesi', icon: const Icon(Icons.grid_view), onPressed: _liste),
            PopupMenuButton<String>(
              onSelected: (v) => v == 'ozet' ? _ozet() : _sifirla(),
              itemBuilder: (_) => const [PopupMenuItem(value: 'ozet', child: Text('Sonucu gör')), PopupMenuItem(value: 'sifirla', child: Text('Sınavı sıfırla'))],
            ),
          ],
        ),
        body: ListView(padding: const EdgeInsets.fromLTRB(14, 10, 14, 24), children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Chip(
              avatar: Icon(ar.icon, size: 16, color: ar.color),
              label: Text(ar.name, style: TextStyle(color: ar.color, fontWeight: FontWeight.w700, fontSize: 12.5)),
              visualDensity: VisualDensity.compact,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text('${_i + 1}. ${q.text}', style: const TextStyle(fontSize: 17.5, height: 1.45, fontWeight: FontWeight.w600)),
          ),
          for (var k = 0; k < q.options.length; k++) _secenek(q, k, a),
          if (!acik)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(onPressed: () => _sec(_bos), icon: const Icon(Icons.visibility_outlined), label: const Text('Boş bırak, cevabı göster')),
            ),
          if (acik) _aciklama(q, a),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: OutlinedButton.icon(onPressed: _i > 0 ? () => _git(_i - 1) : null, icon: const Icon(Icons.chevron_left), label: const Text('Önceki'))),
            const SizedBox(width: 10),
            Expanded(
              child: _i < qs.length - 1
                  ? FilledButton.icon(onPressed: () => _git(_i + 1), icon: const Icon(Icons.chevron_right), label: const Text('Sonraki'))
                  : FilledButton.icon(onPressed: _ozet, icon: const Icon(Icons.flag), label: const Text('Bitir')),
            ),
          ]),
        ]),
      ),
    );
  }

  Widget _secenek(Question q, int k, int a) {
    final acik = a >= 0;
    final dogru = k == q.answer;
    Color bg = Colors.white, kenar = Colors.grey.shade400;
    IconData? ic;
    if (acik && dogru) {
      bg = const Color(0xFFE3F4E1);
      kenar = const Color(0xFF2E7D32);
      ic = Icons.check_circle;
    } else if (acik && a == k) {
      bg = const Color(0xFFFCE4E1);
      kenar = const Color(0xFFC62828);
      ic = Icons.cancel;
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: acik ? null : () => _sec(k),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(border: Border.all(color: kenar, width: acik && (dogru || a == k) ? 2 : 1), borderRadius: BorderRadius.circular(12)),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${_harf[k]})', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
              const SizedBox(width: 10),
              Expanded(child: Text(q.options[k], style: const TextStyle(fontSize: 16, height: 1.35))),
              if (ic != null) Icon(ic, color: kenar),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _aciklama(Question q, int a) {
    final dogruMu = a == q.answer;
    final renk = a == _bos ? const Color(0xFF8A6A00) : (dogruMu ? const Color(0xFF2E7D32) : const Color(0xFFC62828));
    final baslik = a == _bos ? 'Doğru cevap ${_harf[q.answer]}' : (dogruMu ? 'Doğru!' : 'Yanlış. Doğru cevap ${_harf[q.answer]}');
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: renk.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(12), border: Border.all(color: renk)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(baslik, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: renk)),
        const SizedBox(height: 6),
        const Text('Açıklama', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800)),
        Text(q.explanation, style: const TextStyle(fontSize: 15.5, height: 1.45)),
        if (!dogruMu) ...[
          const SizedBox(height: 6),
          Text(
            _kartaEklendi.contains(_i) ? '📌 Yanlışlarım listesine düştü, konusu tekrar kartlarına eklendi.' : '📌 Yanlışlarım listesine düştü.',
            style: const TextStyle(fontSize: 13, color: Colors.black54),
          ),
        ],
        if (entryExists(q.entryId))
          TextButton.icon(
            onPressed: () => openEntry(context, q.entryId),
            icon: const Icon(Icons.menu_book),
            label: Text('Konuyu aç: ${store.resolve(content, q.entryId)!.title}'),
          ),
        KonuCipi(soruId: 's:${widget.n}:$_i'),
        SoruBaglantilari(yer: 's:${widget.n}:$_i'),
      ]),
    );
  }
}

/// Soruda geçen kişi/eser/kavramlar (bağlantı haritasından); dokununca geçtiği bütün yerler açılır.
class SoruBaglantilari extends StatelessWidget {
  final String yer;
  const SoruBaglantilari({super.key, required this.yer});

  @override
  Widget build(BuildContext context) {
    final l = Baglanti.yerde(yer);
    if (l.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Bu soruda geçenler', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (final b in l)
            ActionChip(
              visualDensity: VisualDensity.compact,
              avatar: Text(b.ikon),
              label: Text(b.ad, style: const TextStyle(fontSize: 12.5)),
              onPressed: () => baglantiAc(context, b),
            ),
        ]),
      ]),
    );
  }
}
