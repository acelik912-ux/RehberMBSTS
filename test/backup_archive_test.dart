import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rehber_mbsts/backup_archive.dart';
import 'package:rehber_mbsts/store.dart';

List<int> _zip(List<ArchiveFile> files) {
  final archive = Archive();
  // Keep duplicate entry names so the parser's duplicate guards are exercised.
  for (final file in files) {
    archive.files.add(file);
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

  test('aynı görsel veya veri dosyasının tekrarı reddedilir', () {
    final image = [1, 2, 3];
    expect(
      () => decodeRehberBackup(_zip([
        _json({'vk': {}}),
        ArchiveFile('gorseller/a.png', image.length, image),
        ArchiveFile('gorseller/a.png', image.length, image),
      ])),
      throwsFormatException,
    );
    expect(
      () => decodeRehberBackup(_zip([
        _json({'vk': {}}),
        _json({'vk': {}}),
      ])),
      throwsFormatException,
    );
  });
}
