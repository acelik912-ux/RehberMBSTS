// Tek "Yanlışlarım": madde testleri, denemeler, konu testleri ve ÖSYM tarzı hazır sınavlardaki yanlış/boş bırakılan
// sorular. Doğru çözülen soru listeden çıkar; konusu olan soruların konusu ayrıca tekrar kartlarına girer.
// Aynı soru bir kez listelenir (hazır sınavda da konu testinde de yanlışsa sınav kaydıyla, iki kaynak birlikte yazılır).
import 'dart:math';

import 'package:flutter/material.dart';

import '../app_state.dart';
import '../content.dart';
import '../gunluk.dart' show eskiYanlisGunluk;
import '../store.dart' show today, testSoruKimligi, yanlisAraliklari;
import '../tts.dart';
import '../widgets/read_bar.dart';
import 'sinavlar_screen.dart';

const _harf = ['A', 'B', 'C', 'D', 'E'];

/// Bir yanlış: madde testi/deneme sorusu ([s] null) ya da hazır sınav sorusu. [konuTesti]: yanlış konu testinde
/// yapıldı; [konuTestindeDe]: hazır sınavdaki yanlış, konu testinde de yanlış cevaplandı.
class Yanlis {
  final Question q;
  final SinavYanlis? s;
  final bool konuTesti;
  final bool konuTestindeDe;
  const Yanlis(this.q, this.s, {this.konuTesti = false, this.konuTestindeDe = false});
  String get kaynak => s == null
      ? (konuTesti ? 'Konu testi · madde testi sorusu' : 'Test / deneme')
      : konuTesti
          ? 'Konu testi · Sınav ${s!.n}, ${s!.i + 1}. soru'
          : 'Sınav ${s!.n} · ${s!.i + 1}. soru${konuTestindeDe ? ' · konu testinde de yanlış' : ''}';

  /// Yanlış tekrarı ve günlük kayıttaki kimliği.
  String get kimlik => s == null ? testSoruKimligi(q) : 's:${s!.n}:${s!.i}';
}

Future<List<Yanlis>> tumYanlislar() async {
  final sinav = await sinavYanlislari();
  final sinavdaki = {for (final y in sinav) 's:${y.n}:${y.i}'};
  bool konudaYanlis(String id) => store.konuCevap[id]?.dogru == false;
  // konu testinde yanlış cevaplanan hazır sınav soruları (son cevap yanlış, "öğrendim" denmemiş, sınavda zaten yanlış değil)
  final konu = <Yanlis>[];
  for (final e in store.konuCevap.entries.toList().reversed) {
    final p = e.key.split(':');
    if (p.length != 3 || p[0] != 's' || e.value.dogru != false || sinavdaki.contains(e.key)) continue;
    final n = int.tryParse(p[1]) ?? -1, i = int.tryParse(p[2]) ?? -1;
    if (store.sinavOgrenildi(n, i)) continue;
    final cv = store.sinav[n];
    if (cv != null && i >= 0 && i < cv.length && cv[i] >= 0) continue; // sınavda doğru cevaplanmış
    final qs = await sinavYukle(n);
    if (i < 0 || i >= qs.length) continue;
    konu.add(Yanlis(qs[i], SinavYanlis(n, i, e.value.cevap, qs[i]), konuTesti: true));
  }
  return [
    for (var j = 0; j < content.questions.length; j++)
      if (store.isWrongBefore(content.questions[j])) Yanlis(content.questions[j], null, konuTesti: konudaYanlis('q:$j')),
    ...konu,
    for (final y in sinav) Yanlis(y.q, y, konuTestindeDe: konudaYanlis('s:${y.n}:${y.i}')),
  ];
}

/// Yanlış tekrarı durumu (1–3–7 gün): Yanlışlarım kartında gösterilir.
String? tekrarDurumu(String kimlik) {
  final t = store.yanlisTekrar[kimlik];
  if (t == null || t.tamam) {
    final sira = store.eskiKuyruk.indexOf(kimlik);
    if (sira >= 0) return 'Eski yanlış: tekrar sırasında ${sira + 1}. (her çalışma gününde en fazla $eskiYanlisGunluk tanesi tekrara girer)';
  }
  if (t == null) return null;
  if (t.tamam) return 'Tekrar döngüsü tamamlandı';
  final kalan = t.vade - today();
  if (kalan <= 0) return 'Tekrar zamanı geldi (günlük rotada)';
  return 'Sonraki tekrar $kalan gün sonra · ${yanlisAraliklari[t.basamak]} günlük aralık';
}

void _ogrendim(Yanlis y) {
  if (y.s != null) {
    store.sinavOgrendim(y.s!.n, y.s!.i);
  } else {
    store.testOgrendim(y.q);
  }
}

class YanlislarScreen extends StatefulWidget {
  const YanlislarScreen({super.key});

  @override
  State<YanlislarScreen> createState() => _YanlislarScreenState();
}

class _YanlislarScreenState extends State<YanlislarScreen> {
  int _filtre = 0; // 0 hepsi, 1 test/deneme, 2 hazır sınavlar, 3 konu testi
  List<Yanlis> _son = const [];

  @override
  Widget build(BuildContext context) => Readable(
        label: 'yanlış yaptığım sorular (cevaplı)',
        items: () => [for (final y in _son.take(30)) questionItem(y.q, withAnswer: true)],
        child: Scaffold(
          appBar: AppBar(title: const Text('Yanlışlarım')),
          body: ListenableBuilder(
            listenable: store,
            builder: (context, _) => FutureBuilder<List<Yanlis>>(
              future: tumYanlislar(),
              builder: (context, snap) {
                if (!snap.hasData) return const Center(child: CircularProgressIndicator());
                final hepsi = snap.data!;
                final l = [
                  for (final y in hepsi)
                    if (_filtre == 0 || (_filtre == 3 ? y.konuTesti : !y.konuTesti && (_filtre == 1) == (y.s == null))) y,
                ];
                _son = l;
                final test = hepsi.where((y) => y.s == null && !y.konuTesti).length;
                final konu = hepsi.where((y) => y.konuTesti).length;
                return ListView.builder(
                  key: const PageStorageKey('yanlislar'),
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
                  itemCount: l.length + 1,
                  itemBuilder: (context, i) {
                    if (i == 0) return _ust(context, hepsi.length, test, hepsi.length - test - konu, konu, l);
                    return _YanlisKart(y: l[i - 1]);
                  },
                );
              },
            ),
          ),
        ),
      );

  Widget _ust(BuildContext context, int toplam, int test, int sinav, int konu, List<Yanlis> l) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(
          toplam == 0
              ? 'Şu an yanlışın yok. Testte, denemede ya da ÖSYM tarzı sınavlarda yanlış yaptığın veya boş bıraktığın sorular buraya düşer.'
              : 'Testte, denemede ve ÖSYM tarzı sınavlarda yanlış yaptığın ya da boş bıraktığın sorular. Yeniden çözüp doğru bilince listeden çıkar.',
          style: const TextStyle(fontSize: 14, height: 1.4),
        ),
        const SizedBox(height: 8),
        Wrap(spacing: 6, children: [
          ChoiceChip(label: Text('Hepsi · $toplam'), selected: _filtre == 0, onSelected: (_) => setState(() => _filtre = 0)),
          ChoiceChip(label: Text('Test ve deneme · $test'), selected: _filtre == 1, onSelected: (_) => setState(() => _filtre = 1)),
          ChoiceChip(label: Text('ÖSYM tarzı · $sinav'), selected: _filtre == 2, onSelected: (_) => setState(() => _filtre = 2)),
          if (konu > 0) ChoiceChip(label: Text('Konu testi · $konu'), selected: _filtre == 3, onSelected: (_) => setState(() => _filtre = 3)),
        ]),
        if (l.isNotEmpty) ...[
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: () => Navigator.push(context, MaterialPageRoute(settings: const RouteSettings(name: 'yanlis-coz'), builder: (_) => YanlisTekrarScreen(yanlislar: l))),
            icon: const Icon(Icons.replay),
            label: Text('Yeniden çöz (${min(20, l.length)} soru)'),
          ),
        ],
      ]),
    );
  }
}

class _YanlisKart extends StatelessWidget {
  final Yanlis y;
  const _YanlisKart({required this.y});

  @override
  Widget build(BuildContext context) {
    final q = y.q;
    final a = areaById(q.area);
    final s = y.s;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(a.icon, size: 16, color: a.color),
            const SizedBox(width: 6),
            Expanded(child: Text('${a.name} · ${y.kaynak}', style: TextStyle(fontSize: 12.5, color: a.color, fontWeight: FontWeight.w700))),
          ]),
          const SizedBox(height: 6),
          Text(q.text, style: const TextStyle(fontSize: 15.5, height: 1.4, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          if (s != null)
            Text(
              s.bos ? 'Boş bıraktın' : 'Senin cevabın: ${_harf[s.cevap]}) ${q.options[s.cevap]}',
              style: const TextStyle(fontSize: 14, color: Color(0xFFC62828), fontWeight: FontWeight.w600),
            ),
          Text('Doğru: ${_harf[q.answer]}) ${q.options[q.answer]}', style: const TextStyle(fontSize: 14, color: Color(0xFF2E7D32), fontWeight: FontWeight.w700)),
          if (q.explanation.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: Text(q.explanation, style: const TextStyle(fontSize: 13.5, height: 1.4))),
          if (s != null) SoruBaglantilari(yer: 's:${s.n}:${s.i}'),
          Wrap(alignment: WrapAlignment.end, children: [
            if (entryExists(q.entryId))
              TextButton.icon(
                onPressed: () => openEntry(context, q.entryId),
                icon: const Icon(Icons.menu_book, size: 18),
                label: Text('Konu: ${store.resolve(content, q.entryId)!.title}'),
              ),
            TextButton.icon(
              onPressed: () => _ogrendim(y),
              icon: const Icon(Icons.check, size: 18),
              label: const Text('Öğrendim, çıkar'),
            ),
          ]),
        ]),
      ),
    );
  }
}

/// Yanlışları yeniden çözme: doğru bilinen soru listeden çıkar (testte yanlış sayısı bir azalır).
class YanlisTekrarScreen extends StatefulWidget {
  final List<Yanlis> yanlislar;
  const YanlisTekrarScreen({super.key, required this.yanlislar});

  @override
  State<YanlisTekrarScreen> createState() => _YanlisTekrarScreenState();
}

class _YanlisTekrarScreenState extends State<YanlisTekrarScreen> {
  late final List<Yanlis> _l = (List.of(widget.yanlislar)..shuffle(Random())).take(20).toList();
  int _i = 0, _dogru = 0;
  int? _secim;

  void _cevap(int k) {
    if (_secim != null) return;
    final y = _l[_i];
    final ok = k == y.q.answer;
    if (y.s == null) {
      store.markQuiz(y.q, ok); // yanlış tekrarını da işler
    } else if (y.konuTesti) {
      store.konuCevapKaydet(y.kimlik, k, ok); // son cevap doğruysa listeden çıkar; yanlış tekrarını da işler
    } else {
      store.yanlisTekrarIsle(y.kimlik, ok);
      if (ok) {
        store.sinavOgrendim(y.s!.n, y.s!.i);
      } else {
        store.save();
      }
    }
    setState(() {
      _secim = k;
      if (ok) _dogru++;
    });
  }

  @override
  Widget build(BuildContext context) => Readable(
        label: 'bu soru',
        items: () => _i < _l.length ? [questionItem(_l[_i].q, no: _i + 1, withAnswer: _secim != null, chosen: _secim)] : [ReadItem('Sonuç', '${_l.length} sorudan $_dogru doğru.')],
        child: _sayfa(context),
      );

  Widget _sayfa(BuildContext context) {
    if (_i >= _l.length) {
      return Scaffold(
        appBar: AppBar(title: const Text('Sonuç')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text('$_dogru / ${_l.length}', style: const TextStyle(fontSize: 48, fontWeight: FontWeight.w900)),
              const SizedBox(height: 8),
              const Text('Doğru çözdüklerin Yanlışlarım listesinden çıktı.', textAlign: TextAlign.center),
              const SizedBox(height: 20),
              FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Bitir')),
            ]),
          ),
        ),
      );
    }
    final y = _l[_i];
    final q = y.q;
    final a = areaById(q.area);
    return Scaffold(
      appBar: AppBar(
        title: Text('Yanlışlar · ${_i + 1} / ${_l.length}'),
        bottom: PreferredSize(preferredSize: const Size.fromHeight(4), child: LinearProgressIndicator(value: (_i + 1) / _l.length, color: a.color)),
      ),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Text('${a.name} · ${y.kaynak}', style: TextStyle(color: a.color, fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        Text(q.text, style: const TextStyle(fontSize: 17.5, height: 1.45, fontWeight: FontWeight.w600)),
        const SizedBox(height: 12),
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
                    CircleAvatar(radius: 13, backgroundColor: a.color, child: Text(_harf[k], style: const TextStyle(color: Colors.white, fontSize: 12))),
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
              Text(_secim == q.answer ? 'Doğru! Listeden çıktı.' : 'Doğru cevap: ${_harf[q.answer]} · listede kalıyor', style: const TextStyle(fontWeight: FontWeight.w800)),
              if (q.explanation.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: Text(q.explanation)),
              if (tekrarDurumu(y.kimlik) != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Row(children: [
                    const Icon(Icons.event_repeat, size: 18),
                    const SizedBox(width: 6),
                    Expanded(child: Text(tekrarDurumu(y.kimlik)!, style: const TextStyle(fontWeight: FontWeight.w600))),
                  ]),
                ),
              if (entryExists(q.entryId))
                TextButton.icon(
                  onPressed: () => openEntry(context, q.entryId),
                  icon: const Icon(Icons.menu_book),
                  label: Text('Konuyu aç: ${store.resolve(content, q.entryId)!.title}'),
                ),
              if (y.s != null) SoruBaglantilari(yer: 's:${y.s!.n}:${y.s!.i}'),
            ]),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () => setState(() {
              _i++;
              _secim = null;
            }),
            child: Text(_i + 1 < _l.length ? 'Sonraki soru' : 'Sonucu gör'),
          ),
        ],
      ]),
    );
  }
}
