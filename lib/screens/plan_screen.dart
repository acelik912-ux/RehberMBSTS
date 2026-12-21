import 'package:flutter/material.dart';

import '../app_state.dart';
import '../plan.dart';
import '../reminder.dart';
import 'sinavlar_screen.dart';
import 'konu_haritasi_screen.dart';

const _aylar = ['Oca', 'Şub', 'Mar', 'Nis', 'May', 'Haz', 'Tem', 'Ağu', 'Eyl', 'Eki', 'Kas', 'Ara'];
String _tarih(DateTime d) => '${d.day} ${_aylar[d.month - 1]}';

String _gorevAnahtar(PlanHafta h, int i) => 'pl:${h.no}:$i';
int _biten(PlanHafta h) => [for (var i = 0; i < h.gorevler.length; i++) if (store.visual[_gorevAnahtar(h, i)] == true) i].length;
bool _sinavBitti(int n) => (store.sinav[n]?.where((a) => a >= 0).length ?? 0) >= 60;

/// 4 Nisan 2027'ye kadar hafta hafta çalışma planı.
class PlanScreen extends StatelessWidget {
  const PlanScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('Çalışma planı'),
          actions: [
            IconButton(
              tooltip: 'Konu haritasını aç',
              icon: const Icon(Icons.account_tree_outlined),
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const KonuHaritasiScreen())),
            ),
          ],
        ),
        body: FutureBuilder<List<PlanHafta>>(
          future: PlanHafta.yukle(),
          builder: (context, snap) {
            if (!snap.hasData) return const Center(child: CircularProgressIndicator());
            final l = snap.data!;
            final bu = PlanHafta.buHafta(l);
            final bugun = DateTime.now();
            return ListenableBuilder(
              listenable: store,
              builder: (context, _) {
                final gorevToplam = l.fold<int>(0, (n, h) => n + h.gorevler.length);
                final gorevBiten = l.fold<int>(0, (n, h) => n + _biten(h));
                final maddeIds = l.expand((h) => h.maddeler).where(entryExists).toSet();
                final maddeOkunan = maddeIds.where(store.read.contains).length;
                final sinavIds = l.expand((h) => h.sinavlar).toSet();
                final sinavTamam = sinavIds.where(_sinavBitti).length;
                return ListView(padding: const EdgeInsets.all(14), children: [
                Text(
                  '${l.length} haftalık plan · sınava ${daysToExam()} gün kaldı. Her hafta konu maddeleri, görevler ve 4–6 ÖSYM tarzı sınav var. Görevlerin kutusunu kendin işaretle.',
                  style: const TextStyle(fontSize: 14, height: 1.4),
                ),
                const SizedBox(height: 12),
                _PlanGenelIlerleme(
                  gorevBiten: gorevBiten,
                  gorevToplam: gorevToplam,
                  maddeOkunan: maddeOkunan,
                  maddeToplam: maddeIds.length,
                  sinavTamam: sinavTamam,
                  sinavToplam: sinavIds.length,
                ),
                const SizedBox(height: 14),
                if (bu != null) ...[
                  Text('Bu hafta', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 6),
                  HaftaKart(h: bu, acik: true, vurgu: true),
                  const SizedBox(height: 14),
                ],
                Text('Bütün haftalar', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                for (final h in l)
                  HaftaKart(
                    h: h,
                    acik: false,
                    vurgu: false,
                    etiket: h == bu ? 'bu hafta' : (h.son.isBefore(DateTime(bugun.year, bugun.month, bugun.day)) ? 'geçti' : null),
                  ),
              ]);
              },
            );
          },
        ),
      );
}

/// Genel çalışma planı ilerlemesi: görev, konu maddesi ve deneme sınavı ayrı hesaplanır.
class _PlanGenelIlerleme extends StatelessWidget {
  final int gorevBiten, gorevToplam, maddeOkunan, maddeToplam, sinavTamam, sinavToplam;
  const _PlanGenelIlerleme({
    required this.gorevBiten,
    required this.gorevToplam,
    required this.maddeOkunan,
    required this.maddeToplam,
    required this.sinavTamam,
    required this.sinavToplam,
  });

  @override
  Widget build(BuildContext context) {
    final satirlar = [
      ('Haftalık görevler', gorevBiten, gorevToplam, const Color(0xFF2B6D56), Icons.check_circle_outline),
      ('Konu okumaları', maddeOkunan, maddeToplam, const Color(0xFF3D7197), Icons.menu_book_outlined),
      ('Deneme sınavları', sinavTamam, sinavToplam, const Color(0xFFB9862F), Icons.fact_check_outlined),
    ];
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: const Color(0xFFF4F1E8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: Color(0xFFE1DAC9))),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Genel plan ilerlemesi', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
          const SizedBox(height: 12),
          for (var i = 0; i < satirlar.length; i++) ...[
            if (i > 0) const SizedBox(height: 12),
            _PlanIlerlemeSatiri(
              baslik: satirlar[i].$1,
              tamam: satirlar[i].$2,
              toplam: satirlar[i].$3,
              renk: satirlar[i].$4,
              ikon: satirlar[i].$5,
            ),
          ],
          const SizedBox(height: 10),
          const Text('İlerleme, mevcut çalışma kayıtlarından hesaplanır; hiçbir görev veya tekrar kaydı değiştirilmez.', style: TextStyle(fontSize: 11.5, color: Color(0xFF6D6A61), height: 1.3)),
        ]),
      ),
    );
  }
}

class _PlanIlerlemeSatiri extends StatelessWidget {
  final String baslik;
  final int tamam, toplam;
  final Color renk;
  final IconData ikon;
  const _PlanIlerlemeSatiri({required this.baslik, required this.tamam, required this.toplam, required this.renk, required this.ikon});

  @override
  Widget build(BuildContext context) {
    final oran = toplam == 0 ? 0.0 : (tamam / toplam).clamp(0.0, 1.0);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Icon(ikon, size: 18, color: renk),
        const SizedBox(width: 7),
        Expanded(child: Text(baslik, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5))),
        Text('$tamam/$toplam', style: TextStyle(fontWeight: FontWeight.w800, color: renk, fontSize: 12.5)),
        const SizedBox(width: 8),
        Text('${(oran * 100).round()}%', style: TextStyle(fontWeight: FontWeight.w900, color: renk, fontSize: 12.5)),
      ]),
      const SizedBox(height: 6),
      ClipRRect(
        borderRadius: BorderRadius.circular(5),
        child: LinearProgressIndicator(value: toplam == 0 ? null : oran, minHeight: 7, color: renk, backgroundColor: renk.withValues(alpha: 0.13)),
      ),
    ]);
  }
}

/// Bir haftanın kartı: görev kutuları, haftanın sınavları, okunacak konular (Çalışma planı ve Bugün sekmesi).
class HaftaKart extends StatelessWidget {
  final PlanHafta h;
  final bool acik, vurgu;
  final String? etiket;
  const HaftaKart({super.key, required this.h, required this.acik, required this.vurgu, this.etiket});

  @override
  Widget build(BuildContext context) {
    final renk = vurgu ? const Color(0xFFB9862F) : const Color(0xFF2B4C7E);
    final biten = _biten(h);
    final sinavBiten = h.sinavlar.where(_sinavBitti).length;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: renk.withValues(alpha: vurgu ? 0.9 : 0.25), width: vurgu ? 1.6 : 1),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          key: PageStorageKey('hafta-${h.no}-$vurgu'),
          initiallyExpanded: acik,
          leading: CircleAvatar(
            backgroundColor: renk.withValues(alpha: 0.14),
            child: Text('${h.no}', style: TextStyle(fontWeight: FontWeight.w900, color: renk)),
          ),
          title: Text(h.baslik, style: const TextStyle(fontWeight: FontWeight.w800)),
          subtitle: Text(
            '${_tarih(h.bas)} – ${_tarih(h.son)} · görev $biten/${h.gorevler.length}'
            '${h.sinavlar.isEmpty ? '' : ' · sınav $sinavBiten/${h.sinavlar.length}'}'
            '${etiket == null ? '' : ' · $etiket'}',
          ),
          childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (h.aciklama.isNotEmpty) Text(h.aciklama, style: const TextStyle(fontSize: 14.5, height: 1.4)),
            const SizedBox(height: 6),
            for (var i = 0; i < h.gorevler.length; i++)
              CheckboxListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: store.visual[_gorevAnahtar(h, i)] == true,
                title: Text(h.gorevler[i], style: const TextStyle(fontSize: 14.5)),
                onChanged: (v) {
                  if (v == true) {
                    store.visual[_gorevAnahtar(h, i)] = true;
                  } else {
                    store.visual.remove(_gorevAnahtar(h, i));
                  }
                  store.save();
                },
              ),
            if (h.sinavlar.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text('Bu haftanın sınavları', style: TextStyle(fontWeight: FontWeight.w800, color: renk)),
              const SizedBox(height: 6),
              Wrap(spacing: 6, runSpacing: 6, children: [
                for (final n in h.sinavlar)
                  ActionChip(
                    avatar: _sinavBitti(n) ? const Icon(Icons.check_circle, size: 18, color: Colors.green) : const Icon(Icons.fact_check, size: 18),
                    label: Text('Sınav $n'),
                    onPressed: () => Navigator.push(context, MaterialPageRoute(settings: RouteSettings(name: 'sinav:$n'), builder: (_) => SinavTestScreen(n: n))),
                  ),
              ]),
            ],
            if (h.maddeler.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text('Okunacak konular', style: TextStyle(fontWeight: FontWeight.w800, color: renk)),
              const SizedBox(height: 6),
              Wrap(spacing: 6, runSpacing: 6, children: [
                for (final id in h.maddeler)
                  if (entryExists(id))
                    ActionChip(
                      avatar: store.read.contains(id) ? const Icon(Icons.check_circle, size: 18, color: Colors.green) : null,
                      label: Text(store.resolve(content, id)!.title),
                      onPressed: () => openEntry(context, id),
                    ),
              ]),
            ],
          ],
        ),
      ),
    );
  }
}
