import 'package:flutter/material.dart';

import '../app_state.dart';
import '../content.dart';
import '../kpss.dart';
import '../store.dart';
import '../tts.dart';
import '../widgets/entry_icon.dart';
import '../widgets/player_bar.dart';
import '../widgets/read_bar.dart';
import 'entry_editor.dart';
import 'note_editor.dart';
import 'note_image_viewer.dart';

/// Defterim: bütün notların, eklediğin maddeler ve favoriler.
class NotebookScreen extends StatelessWidget {
  const NotebookScreen({super.key});

  String _noteTitle(Note n) {
    final e = n.entryId.isEmpty ? null : store.resolve(content, n.entryId);
    if (e != null) return e.title;
    final p = n.entryId.split(':');
    if (p.length >= 3 && p[0] == 'kpss') {
      final day = int.tryParse(p[2]);
      if (day != null && day > 0 && day <= kpssGunProgrami.length) {
        if (p[1] == 'gun') return 'KPSS · ' + day.toString() + '. Gün';
        if (p[1] == 'ders' && p.length >= 4) {
          final ders = kpssGunProgrami[day - 1].dersler.where((d) => d.id == p[3]);
          if (ders.isNotEmpty) return 'KPSS · ' + day.toString() + '. Gün · ' + ders.first.baslik;
        }
      }
    }
    return 'Serbest not';
  }

  @override
  Widget build(BuildContext context) => Readable(
        label: 'notlarım ve favorilerim',
        items: () => [for (final n in store.notes) if (n.text.trim().isNotEmpty) ReadItem(store.resolve(content, n.entryId)?.title ?? 'Serbest not', '${store.resolve(content, n.entryId)?.title ?? 'Serbest not'}. Notum: ${clean(n.text)}.', entryId: entryExists(n.entryId) ? n.entryId : null, area: store.resolve(content, n.entryId)?.area ?? 'hadis'), ...store.favorites.map(entryItem).whereType<ReadItem>()],
        child: _page(context),
      );

  Widget _page(BuildContext context) {
    return DefaultTabController(
      length: 4,
      child: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final notes = [...store.notes]..sort((a, b) => b.created.compareTo(a.created));
          final mine = store.custom.values.toList()..sort((a, b) => a.title.compareTo(b.title));
          final favs = store.favorites.where(entryExists).map((id) => store.resolve(content, id)!).toList();
          return Scaffold(
            appBar: AppBar(
              title: const Text('Notlarım'),
              actions: [if (favs.isNotEmpty) ListenButton(ids: [for (final f in favs) f.id], tooltip: 'Favorileri sırayla dinle')],
              bottom: TabBar(tabs: [
                Tab(text: 'Notlar (${notes.length})'),
                Tab(text: 'Maddelerim (${mine.length})'),
                Tab(text: 'Favoriler (${favs.length})'),
                Tab(text: 'Görseller (${notes.fold<int>(0, (s, n) => s + n.images.length)})'),
              ]),
            ),
            floatingActionButton: FloatingActionButton.extended(
              icon: const Icon(Icons.add),
              label: const Text('Yeni'),
              onPressed: () => showModalBottomSheet(
                context: context,
                builder: (c) => SafeArea(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    ListTile(
                      leading: const Icon(Icons.note_add),
                      title: const Text('Serbest not (bir maddeye bağlı değil)'),
                      onTap: () {
                        Navigator.pop(c);
                        Navigator.push(context, MaterialPageRoute(settings: RouteSettings(name: 'not-yeni'), builder: (_) => const NoteEditor(entryId: '')));
                      },
                    ),
                    ListTile(
                      leading: const Icon(Icons.post_add),
                      title: const Text('Yeni madde (kendi konu sayfam)'),
                      onTap: () {
                        Navigator.pop(c);
                        Navigator.push(context, MaterialPageRoute(settings: RouteSettings(name: 'madde-yeni'), builder: (_) => const EntryEditor()));
                      },
                    ),
                  ]),
                ),
              ),
            ),
            body: TabBarView(children: [
              notes.isEmpty
                  ? const Center(child: Padding(padding: EdgeInsets.all(24), child: Text('Henüz not yok. Bir madde sayfasında "Not / görsel ekle"ye dokun.')))
                  : ListView.builder(
                      padding: const EdgeInsets.only(bottom: 90),
                      itemCount: notes.length,
                      itemBuilder: (c, i) {
                        final n = notes[i];
                        final e = n.entryId.isEmpty ? null : store.resolve(content, n.entryId);
                        return ListTile(
                          leading: n.images.isEmpty
                              ? const CircleAvatar(child: Icon(Icons.sticky_note_2))
                              : ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: Image.file(store.imageFile(n.images.first), width: 52, height: 52, fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) => const Icon(Icons.broken_image)),
                                ),
                          title: Text(_noteTitle(n), style: const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: Text(n.text.isEmpty ? '${n.images.length} görsel' : n.text, maxLines: 2, overflow: TextOverflow.ellipsis),
                          onTap: () => e != null
                              ? openEntry(context, e.id)
                              : Navigator.push(context, MaterialPageRoute(settings: RouteSettings(name: 'not-duzenle'), builder: (_) => NoteEditor(entryId: n.entryId, note: n, contextTitle: _noteTitle(n)))),
                        );
                      },
                    ),
              mine.isEmpty
                  ? const Center(child: Padding(padding: EdgeInsets.all(24), child: Text('Kendi maddeni eklemek için alttaki "Yeni" düğmesine dokun.')))
                  : _list(context, mine),
              favs.isEmpty
                  ? const Center(child: Padding(padding: EdgeInsets.all(24), child: Text('Madde sayfasındaki yıldıza dokunarak favori ekleyebilirsin.')))
                  : _list(context, favs),
              notes.every((n) => n.images.isEmpty)
                  ? const Center(child: Padding(padding: EdgeInsets.all(24), child: Text('Henüz görsel eklenmedi. Notlarına fotoğraf eklediğinde burada toplu görebilirsin.')))
                  : GridView.builder(
                      padding: const EdgeInsets.fromLTRB(10, 12, 10, 90),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, crossAxisSpacing: 9, mainAxisSpacing: 9, childAspectRatio: .92),
                      itemCount: notes.fold<int>(0, (s, n) => s + n.images.length),
                      itemBuilder: (c, index) {
                        var cursor = index;
                        Note? owner;
                        String? image;
                        for (final n in notes) {
                          if (cursor < n.images.length) { owner = n; image = n.images[cursor]; break; }
                          cursor -= n.images.length;
                        }
                        if (owner == null || image == null) return const SizedBox.shrink();
                        final selectedOwner = owner;
                        final selectedImage = image;
                        return InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => Navigator.push(context, MaterialPageRoute(settings: RouteSettings(name: 'not-duzenle'), builder: (_) => NoteEditor(entryId: selectedOwner.entryId, note: selectedOwner, contextTitle: _noteTitle(selectedOwner)))),
                          child: Card(clipBehavior: Clip.antiAlias, margin: EdgeInsets.zero, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                            Expanded(
                              child: GestureDetector(
                                onTap: () => NoteImageViewer.open(context, imageName: selectedImage, title: _noteTitle(selectedOwner)),
                                child: Image.file(store.imageFile(selectedImage), fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => const Icon(Icons.broken_image)),
                              ),
                            ),
                            Padding(padding: const EdgeInsets.all(8), child: Text(_noteTitle(selectedOwner), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12))),
                          ])),
                        );
                      },
                    ),
            ]),
          );
        },
      ),
    );
  }

  Widget _list(BuildContext context, List<Entry> l) => ListView(
        padding: const EdgeInsets.only(bottom: 90),
        children: [
          for (final e in l)
            ListTile(
              leading: EntryIcon(entry: e, size: 38),
              title: Text(e.title, style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(e.summary, maxLines: 1, overflow: TextOverflow.ellipsis),
              onTap: () => openEntry(context, e.id),
            ),
        ],
      );
}
