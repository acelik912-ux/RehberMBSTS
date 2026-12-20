import 'package:flutter/material.dart';

import '../app_state.dart';
import '../content.dart';
import '../tablolar.dart';
import '../tts.dart';
import '../widgets/entry_icon.dart';
import '../widgets/player_bar.dart';
import '../widgets/read_bar.dart';
import 'entry_editor.dart';
import 'hadis_ornek_screen.dart';
import 'quiz_screen.dart';
import 'tablolar_screen.dart';
import '../widgets/alan_gorseli.dart';

class AreaScreen extends StatefulWidget {
  final Area area;
  const AreaScreen({super.key, required this.area});

  @override
  State<AreaScreen> createState() => _AreaScreenState();
}

class _AreaScreenState extends State<AreaScreen> {
  bool _visual = true;

  @override
  Widget build(BuildContext context) => Readable(
        label: '${widget.area.name} (tüm maddeler)',
        items: () => store.allEntries(content).where((e) => e.area == widget.area.id).map((e) => entryItem(e.id)).whereType<ReadItem>().toList(),
        child: _page(context),
      );

  Widget _page(BuildContext context) {
    final area = widget.area;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final entries = store.allEntries(content).where((e) => e.area == area.id).toList();
        final groups = <String, List<Entry>>{};
        for (final e in entries) {
          groups.putIfAbsent(e.group, () => []).add(e);
        }
        final hasQuiz = content.questions.any((q) => q.area == area.id);
        return Scaffold(
          appBar: AppBar(
            backgroundColor: area.color,
            foregroundColor: Colors.white,
            title: Text(area.name),
            actions: [
              IconButton(
                tooltip: _visual ? 'Liste görünümü' : 'Görsel kartlar',
                icon: Icon(_visual ? Icons.view_list : Icons.grid_view),
                onPressed: () => setState(() => _visual = !_visual),
              ),
              if (entries.isNotEmpty) ListenButton(ids: [for (final e in entries) e.id], tooltip: 'Bu alanı baştan sona dinle'),
              if (hasQuiz)
                IconButton(
                  tooltip: 'Bu alandan test',
                  icon: const Icon(Icons.quiz),
                  onPressed: () => Navigator.push(context, MaterialPageRoute(settings: RouteSettings(name: 'quiz:${area.id}'), builder: (_) => QuizScreen(area: area.id))),
                ),
              PopupMenuButton<String>(
                onSelected: (v) {
                  if (v == 'cards') {
                    store.addCards(entries.map((e) => e.id));
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('${entries.length} madde tekrar kartlarına eklendi.')),
                    );
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'cards', child: Text('Hepsini tekrar kartlarına ekle')),
                ],
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            backgroundColor: area.color,
            foregroundColor: Colors.white,
            icon: const Icon(Icons.add),
            label: const Text('Madde ekle'),
            onPressed: () => Navigator.push(context, MaterialPageRoute(settings: RouteSettings(name: 'duzenle-yeni'), builder: (_) => EntryEditor(areaId: area.id))),
          ),
          body: entries.isEmpty
              ? const Center(child: Text('Bu alanda henüz madde yok. Sağ alttan ekleyebilirsin.'))
              : ListView(
                  padding: const EdgeInsets.only(bottom: 90),
                  children: [
                    _AlanBasligi(area: area, madde: entries.length, bolum: groups.length),
                    _AlanTablolari(area: area),
                    for (final g in groups.entries) ...[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                        child: Text(g.key.toUpperCase(),
                            style: TextStyle(fontSize: 12, letterSpacing: 1.1, fontWeight: FontWeight.w800, color: area.color)),
                      ),
                      if (_visual)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: VisualGrid(entries: g.value, onTap: (e) => openEntry(context, e.id)),
                        )
                      else
                        for (final e in g.value) _EntryTile(e: e, color: area.color),
                    ],
                  ],
                ),
        );
      },
    );
  }
}

class _EntryTile extends StatelessWidget {
  final Entry e;
  final Color color;
  const _EntryTile({required this.e, required this.color});

  @override
  Widget build(BuildContext context) {
    final read = store.read.contains(e.id);
    final notes = store.notesFor(e.id).length;
    return ListTile(
      onTap: () => openEntry(context, e.id),
      leading: Stack(clipBehavior: Clip.none, children: [
        EntryIcon(entry: e, size: 42),
        if (read) Positioned(right: -4, bottom: -4, child: Icon(Icons.check_circle, size: 16, color: color)),
      ]),
      title: Row(children: [
        Flexible(child: Text(e.title, style: const TextStyle(fontWeight: FontWeight.w700))),
        if (e.custom) const Padding(padding: EdgeInsets.only(left: 6), child: Icon(Icons.person, size: 16)),
        if (store.favorites.contains(e.id)) const Padding(padding: EdgeInsets.only(left: 4), child: Icon(Icons.star, size: 16, color: Colors.amber)),
        if (notes > 0)
          Padding(
            padding: const EdgeInsets.only(left: 4),
            child: Row(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.sticky_note_2, size: 15), Text('$notes', style: const TextStyle(fontSize: 12))]),
          ),
      ]),
      subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (e.summary.isNotEmpty) Text(e.summary, maxLines: 2, overflow: TextOverflow.ellipsis),
        if (e.years.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: yearBadges(e.years, size: 10)),
      ]),
    );
  }
}

/// Alanın tabloları; Hadis alanında "Örnek hadislerle hadis çeşitleri" öne çıkar.
class _AlanTablolari extends StatelessWidget {
  final Area area;
  const _AlanTablolari({required this.area});

  @override
  Widget build(BuildContext context) => FutureBuilder<List<Tablo>>(
        future: Tablo.yukle(),
        builder: (context, snap) {
          final l = (snap.data ?? const <Tablo>[]).where((t) => t.alan == area.id).toList();
          final ornek = l.where((t) => t.id == hadisOrnekId).firstOrNull;
          final diger = l.where((t) => t.id != hadisOrnekId).toList();
          if (l.isEmpty) return const SizedBox.shrink();
          return Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (ornek != null)
                Card(
                  color: area.color.withValues(alpha: 0.10),
                  child: ListTile(
                    leading: const Text('📜', style: TextStyle(fontSize: 28)),
                    title: Text(ornek.ad, style: const TextStyle(fontWeight: FontWeight.w800)),
                    subtitle: const Text("Solda örnek hadis, sağda türü: mütevâtir, garîb, mürsel, munkatı', mu'dal, şâz, münker…"),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => hadisOrnekAc(context),
                  ),
                ),
              if (diger.isNotEmpty)
                Wrap(spacing: 6, runSpacing: 4, children: [
                  for (final t in diger)
                    ActionChip(
                      avatar: const Icon(Icons.table_chart, size: 18),
                      label: Text('${t.bizim ? 'Tablo' : 'DKAB'}: ${t.ad}'),
                      onPressed: () => Navigator.push(context, MaterialPageRoute(settings: RouteSettings(name: 'tablo:${t.id}'), builder: (_) => TabloScreen(tablo: t))),
                    ),
                ]),
            ]),
          );
        },
      );
}

/// Alan sayfasının üstünde alanın 3B görseli ve kısa sayılar.
class _AlanBasligi extends StatelessWidget {
  final Area area;
  final int madde, bolum;
  const _AlanBasligi({required this.area, required this.madde, required this.bolum});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 12, 12, 0),
      padding: const EdgeInsets.fromLTRB(4, 6, 14, 6),
      decoration: BoxDecoration(color: area.color.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(16)),
      child: Row(children: [
        AlanGorseli(area: area, size: 112),
        const SizedBox(width: 8),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Sınavda ${area.questions} soru', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: area.color)),
            const SizedBox(height: 4),
            Text('$madde madde · $bolum bölüm', style: const TextStyle(fontSize: 13)),
          ]),
        ),
      ]),
    );
  }
}
