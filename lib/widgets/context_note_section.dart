import 'package:flutter/material.dart';

import '../app_state.dart';
import '../store.dart';
import '../screens/note_editor.dart';
import '../screens/note_image_viewer.dart';

/// Her çalışma günü veya ders kartına bağlı kalıcı not ve görsel alanı.
class ContextNoteSection extends StatelessWidget {
  final String entryId;
  final String title;
  const ContextNoteSection({super.key, required this.entryId, required this.title});

  Future<void> _edit(BuildContext context, [Note? note]) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        settings: RouteSettings(name: 'not:$entryId'),
        builder: (_) => NoteEditor(entryId: entryId, note: note, contextTitle: title),
      ),
    );
  }

  Future<void> _delete(BuildContext context, Note note) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Not silinsin mi?'),
        content: const Text('Bu bölüme ait not ve nota eklenen görseller silinecek.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Vazgeç')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Sil')),
        ],
      ),
    );
    if (ok == true) await store.deleteNote(note);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final notes = store.notesFor(entryId);
          return Card(
            color: Colors.white,
            elevation: 0,
            margin: const EdgeInsets.symmetric(vertical: 7),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: const BorderSide(color: Color(0x223F6D58)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Row(children: [
                  const Icon(Icons.sticky_note_2_outlined, color: Color(0xFF174C43)),
                  const SizedBox(width: 8),
                  Expanded(child: Text('Bu bölüme ait notlar (' + notes.length.toString() + ')',
                      style: const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF202B27)))),
                  IconButton(
                    tooltip: 'Not veya görsel ekle',
                    onPressed: () => _edit(context),
                    icon: const Icon(Icons.add_circle_outline, color: Color(0xFF174C43)),
                  ),
                ]),
                if (notes.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 5),
                    child: Text('Bu gün veya derse özel notlarını ve görsellerini buraya ekleyebilirsin.',
                        style: TextStyle(color: Color(0xFF64716B), fontSize: 12.5)),
                  ),
                for (final note in notes) ...[
                  const Divider(height: 12),
                  InkWell(
                    borderRadius: BorderRadius.circular(9),
                    onTap: () => _edit(context, note),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        if (note.text.trim().isNotEmpty)
                          Text(note.text, maxLines: 5, overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Color(0xFF202B27), height: 1.35)),
                        if (note.images.isNotEmpty) ...[
                          const SizedBox(height: 7),
                          SizedBox(
                            height: 76,
                            child: ListView(
                              scrollDirection: Axis.horizontal,
                              children: [
                                for (final name in note.images)
                                  Padding(
                                    padding: const EdgeInsets.only(right: 7),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: GestureDetector(
                                        onTap: () => NoteImageViewer.open(context, imageName: name, title: title),
                                        child: Image.file(store.imageFile(name), width: 76, height: 76, fit: BoxFit.cover,
                                            errorBuilder: (_, __, ___) => const SizedBox(width: 76, height: 76, child: Icon(Icons.broken_image))),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                        Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                          TextButton.icon(onPressed: () => _edit(context, note),
                              icon: const Icon(Icons.edit_outlined, size: 16), label: const Text('Düzenle')),
                          TextButton.icon(onPressed: () => _delete(context, note),
                              icon: const Icon(Icons.delete_outline, size: 16), label: const Text('Sil'),
                              style: TextButton.styleFrom(foregroundColor: Colors.red)),
                        ]),
                      ]),
                    ),
                  ),
                ],
              ]),
            ),
          );
        },
      );
}
