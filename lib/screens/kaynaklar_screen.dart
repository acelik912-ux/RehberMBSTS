import 'package:flutter/material.dart';

import '../app_state.dart';
import '../content.dart';
import '../kaynaklar.dart';

/// **kalın** işaretli metni çizer.
List<InlineSpan> _zengin(String s) {
  final out = <InlineSpan>[];
  final re = RegExp(r'\*\*(.+?)\*\*');
  var i = 0;
  for (final m in re.allMatches(s)) {
    if (m.start > i) out.add(TextSpan(text: s.substring(i, m.start)));
    out.add(TextSpan(text: m.group(1), style: const TextStyle(fontWeight: FontWeight.w800)));
    i = m.end;
  }
  if (i < s.length) out.add(TextSpan(text: s.substring(i)));
  return out;
}

int _okunan(KaynakEser k) => k.maddeler.where((id) => store.read.contains(id)).length;

/// MBSTS kaynak eserleri listesi.
class KaynaklarScreen extends StatelessWidget {
  const KaynaklarScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Kaynak eserler')),
        body: FutureBuilder<List<KaynakEser>>(
          future: KaynakEser.yukle(),
          builder: (context, snap) {
            if (!snap.hasData) return const Center(child: CircularProgressIndicator());
            final list = snap.data!;
            return ListenableBuilder(
              listenable: store,
              builder: (context, _) => ListView(padding: const EdgeInsets.all(16), children: [
                const Text(
                  'MBSTS soruları bu eserlerden hazırlanır. Her eserin altında neye odaklanacağın ve uygulamada o eserin konularını anlatan maddeler var.',
                  style: TextStyle(fontSize: 14.5, height: 1.4),
                ),
                const SizedBox(height: 12),
                for (final k in list)
                  Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: areaById(k.alanlar.first).color.withValues(alpha: 0.15),
                        child: Text(k.ikon, style: const TextStyle(fontSize: 20)),
                      ),
                      title: Text(k.ad, style: const TextStyle(fontWeight: FontWeight.w800)),
                      subtitle: Text('${k.yazar}\n${k.alanlar.map((a) => areaById(a).name).join(' · ')} · ${_okunan(k)}/${k.maddeler.length} madde okundu'),
                      isThreeLine: true,
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.push(context, MaterialPageRoute(settings: RouteSettings(name: 'kaynak:${k.id}'), builder: (_) => KaynakScreen(eser: k))),
                    ),
                  ),
                const SizedBox(height: 8),
                const Text(
                  'Liste önceki sınav kılavuzlarına göre hazırlandı. 2027 kılavuzu yayımlanınca (başvuru 9–17 Şubat 2027) kaynak listesini osym.gov.tr\'den kontrol et.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ]),
            );
          },
        ),
      );
}

/// Tek bir kaynak eser: açıklama, odak noktaları, ilgili maddeler.
class KaynakScreen extends StatelessWidget {
  final KaynakEser eser;
  const KaynakScreen({super.key, required this.eser});

  @override
  Widget build(BuildContext context) {
    final renk = areaById(eser.alanlar.first).color;
    return Scaffold(
      appBar: AppBar(title: Text(eser.ad, maxLines: 2)),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final okunan = _okunan(eser);
          return ListView(padding: const EdgeInsets.all(16), children: [
            Row(children: [
              Text(eser.ikon, style: const TextStyle(fontSize: 40)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(eser.yazar, style: const TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Wrap(spacing: 6, runSpacing: 4, children: [
                    for (final a in eser.alanlar)
                      Chip(
                        label: Text('${areaById(a).name} · ${areaById(a).questions} soru', style: const TextStyle(fontSize: 12)),
                        backgroundColor: areaById(a).color.withValues(alpha: 0.12),
                        visualDensity: VisualDensity.compact,
                      ),
                  ]),
                ]),
              ),
            ]),
            const SizedBox(height: 12),
            if (eser.aciklama.isNotEmpty) Text(eser.aciklama, style: const TextStyle(fontSize: 15.5, height: 1.4)),
            const SizedBox(height: 14),
            Text('Neye odaklanmalı?', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: renk)),
            const SizedBox(height: 6),
            for (final o in eser.odak)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Padding(padding: const EdgeInsets.only(top: 6, right: 8), child: Icon(Icons.circle, size: 7, color: renk)),
                  Expanded(
                    child: Text.rich(TextSpan(style: const TextStyle(fontSize: 15, height: 1.4), children: _zengin(o))),
                  ),
                ]),
              ),
            const SizedBox(height: 14),
            Row(children: [
              Expanded(child: Text('Uygulamadaki ilgili konular', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: renk))),
              Text('$okunan/${eser.maddeler.length} okundu', style: const TextStyle(fontSize: 12.5)),
            ]),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: eser.maddeler.isEmpty ? 0 : okunan / eser.maddeler.length,
                minHeight: 5,
                color: renk,
                backgroundColor: renk.withValues(alpha: 0.12),
              ),
            ),
            const SizedBox(height: 10),
            Wrap(spacing: 6, runSpacing: 6, children: [
              for (final id in eser.maddeler)
                if (entryExists(id))
                  ActionChip(
                    avatar: store.read.contains(id) ? const Icon(Icons.check_circle, size: 18, color: Colors.green) : null,
                    label: Text(store.resolve(content, id)!.title),
                    onPressed: () => openEntry(context, id),
                  ),
            ]),
          ]);
        },
      ),
    );
  }
}
