import 'package:flutter/material.dart';

import '../app_state.dart';
import '../plan.dart';
import '../reminder.dart';
import 'sinavlar_screen.dart';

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
        appBar: AppBar(title: const Text('Çalışma planı')),
        body: FutureBuilder<List<PlanHafta>>(
          future: PlanHafta.yukle(),
          builder: (context, snap) {
            if (!snap.hasData) return const Center(child: CircularProgressIndicator());
            final l = snap.data!;
            final bu = PlanHafta.buHafta(l);
            final bugun = DateTime.now();
            return ListenableBuilder(
              listenable: store,
              builder: (context, _) => ListView(padding: const EdgeInsets.all(14), children: [
                Text(
                  '${l.length} haftalık plan · sınava ${daysToExam()} gün kaldı. Her hafta konu maddeleri, görevler ve 4–6 ÖSYM tarzı sınav var. Görevlerin kutusunu kendin işaretle.',
                  style: const TextStyle(fontSize: 14, height: 1.4),
                ),
                const SizedBox(height: 12),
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
              ]),
            );
          },
        ),
      );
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
