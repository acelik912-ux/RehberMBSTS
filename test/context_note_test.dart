import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:rehber_mbsts/store.dart';

void main() {
  late Directory temp;
  late Store store;

  setUp(() {
    temp = Directory.systemTemp.createTempSync('rehber-context-notes-');
    store = Store();
    store.dir = temp;
    store.imgDir = Directory('${temp.path}/gorseller')..createSync();
  });

  tearDown(() {
    if (temp.existsSync()) temp.deleteSync(recursive: true);
  });

  test('bölüme bağlı not kaydedilir ve aynı bölümden okunur', () async {
    final note = Note(
      id: 'note-1',
      entryId: 'kpss:gun:1',
      text: 'Bugünkü tekrar notum',
      images: const [],
      created: 100,
    );

    await store.upsertNote(note);

    expect(store.notesFor('kpss:gun:1'), hasLength(1));
    expect(store.notesFor('kpss:gun:1').single.text, 'Bugünkü tekrar notum');
    expect(store.notesFor('kpss:gun:2'), isEmpty);

    final saved = jsonDecode(File('${temp.path}/rehber_veri.json').readAsStringSync()) as Map<String, dynamic>;
    expect((saved['notes'] as List).single['e'], 'kpss:gun:1');
  });

  test('baloncuk nesne örneğinden bağımsız kimlikle silinir ve kayda işlenir', () async {
    final bubble = Bubble(id: 'bubble-1', x: .4, y: 120, text: 'Silinecek not');
    store.addBubble('entry:test', bubble);

    // Aynı kimliğe sahip yeni nesne örneği kullanılarak silme davranışı doğrulanır.
    await store.removeBubble('entry:test', Bubble(id: 'bubble-1', x: .4, y: 120));

    expect(store.bubbles.containsKey('entry:test'), isFalse);
    final saved = jsonDecode(File('${temp.path}/rehber_veri.json').readAsStringSync()) as Map<String, dynamic>;
    expect(saved['bb'], isNot(contains('entry:test')));
  });
}
