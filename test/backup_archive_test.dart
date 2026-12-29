import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rehber_mbsts/backup_archive.dart';
import 'package:rehber_mbsts/store.dart';

List<int> _zip(List<ArchiveFile> files) {
  final archive = Archive();
  for (final file in files) {
    archive.addFile(file);
  }
  return ZipEncoder().encode(archive)!;
}

ArchiveFile _json(Map<String, dynamic> data) {
  final bytes = utf8.encode(jsonEncode(data));
  return ArchiveFile('rehber_veri.json', bytes.length, bytes);
}

void main() {
  test('eski biçimli veri ve görseller yan etkisiz biçimde çözümlenir', () {
    final legacy = {
      'v': 1,
      'notes': [
        {'id': 'n1', 'e': '', 't': 'Eski kayıt', 'i': [], 'c': 1}
      ],
      'vk': {'ez:123:abdest': true, 'saray:tur-1|2': true},
    };
    final image = [1, 2, 3, 4];
    final result = decodeRehberBackup(_zip([
      _json(legacy),
      ArchiveFile('gorseller/eski.png', image.length, image),
    ]));

    expect(result.data, equals(legacy));
    expect(result.images['eski.png'], equals(image));
    final restored = Store()..replaceAllSync(result.data);
    expect(restored.notes.single.text, 'Eski kayıt');
    expect(restored.visual['ez:123:abdest'], isTrue);
  });

  test('eksik JSON içeren görselli arşiv reddedilir', () {
    final image = [1, 2, 3];
    expect(
      () => decodeRehberBackup(_zip([
        ArchiveFile('gorseller/resim.png', image.length, image),
      ])),
      throwsFormatException,
    );
  });

  test('bozuk veya şema dışı JSON reddedilir', () {
    final malformed = utf8.encode('{');
    expect(
      () => decodeRehberBackup(_zip([
        ArchiveFile('rehber_veri.json', malformed.length, malformed),
      ])),
      throwsFormatException,
    );
    expect(
      () => decodeRehberBackup(_zip([
        _json({'vk': 'bu alan Map olmalı'}),
      ])),
      throwsA(anything),
    );
  });

  test('görsel dosya yolunda dizin geçişi reddedilir', () {
    final image = [1, 2, 3];
    expect(
      () => decodeRehberBackup(_zip([
        _json({'vk': {}}),
        ArchiveFile('gorseller/../rehber_veri.json', image.length, image),
      ])),
      throwsFormatException,
    );
  });



  test('yeni yedek tüm Store alanlarını ve görsel baytlarını birebir geri getirir', () {
    final data = {
      'v': 1,
      'notes': [
        {'id': 'n1', 'e': 'entry-1', 't': 'Özel not', 'i': ['not.png'], 'c': 123}
      ],
      'custom': [
        {
          'id': 'custom-1',
          't': 'Kendi maddem',
          'a': 'fikih',
          'g': 'Kullanıcı',
          'k': ['özel eş anlamlı'],
          'y': [2026],
          'o': 'Kısa özet',
          'b': 'Kendi açıklamam',
          'img': ['not.png'],
        }
      ],
      'overrides': {'entry-1': 'Düzenlenmiş metin'},
      'cards': {'entry-1': {'b': 3, 'd': 20000}},
      'fav': ['entry-1'],
      'read': ['entry-1'],
      'qw': {'soru-hash': 2},
      'hist': ['entry-1'],
      'tts': 0.65,
      'ttsv': 'voice-1',
      'rem': {'on': true, 'h': 7, 'm': 15},
      'dnm': [],
      'snv': {'1': [0, 2, -1]},
      'wc': {'kelime|1': {'b': 2, 'd': 20001}},
      'att': {'entry-1': ['not.png']},
      'bb': {
        'entry-1': [
          {'id': 'bubble-1', 'x': 0.3, 'y': 42.0, 't': 'Baloncuk notu', 'm': ['not.png']}
        ]
      },
      'vk': {
        'ez:123:abdest': true,
        'ezber:v1:123:abdest': true,
        'saray:tur-1|2': false,
      },
    };
    final image = [9, 8, 7, 6, 5];
    final original = Store()..replaceAllSync(data);
    final archiveBytes = _zip([
      _json(original.toJson()),
      ArchiveFile('gorseller/not.png', image.length, image),
    ]);

    final decoded = decodeRehberBackup(archiveBytes);
    final restored = Store()..replaceAllSync(decoded.data);

    expect(restored.toJson(), equals(original.toJson()));
    expect(decoded.images, equals({'not.png': image}));
    expect(restored.notes.single.text, 'Özel not');
    expect(restored.custom['custom-1']?.title, 'Kendi maddem');
    expect(restored.bubbles['entry-1']?.single.text, 'Baloncuk notu');
    expect(restored.cards['entry-1']?.box, 3);
    expect(restored.visual['ez:123:abdest'], isTrue);
    expect(restored.visual['ezber:v1:123:abdest'], isTrue);
  });

}
