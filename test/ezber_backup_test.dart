import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rehber_mbsts/screens/gunluk_screen.dart';
import 'package:rehber_mbsts/store.dart';

Map<String, dynamic> _zipYedekGidisDonus(Map<String, dynamic> data) {
  final archive = Archive();
  final bytes = utf8.encode(jsonEncode(data));
  archive.addFile(ArchiveFile('rehber_veri.json', bytes.length, bytes));
  final zip = ZipEncoder().encode(archive)!;
  final decoded = ZipDecoder().decodeBytes(zip);
  final file = decoded.files.firstWhere((f) => f.name == 'rehber_veri.json');
  return jsonDecode(utf8.decode(file.content as List<int>)) as Map<String, dynamic>;
}

void main() {
  test('eski biçimli yedek yüklenir, onay yeni anahtara taşınır ve eski anahtar korunur', () {
    final eskiYedek = _zipYedekGidisDonus({
        'v': 1,
        'vk': {
          'ez:123:abdest': true,
          'saray:tur-1|2': true,
          'dl:selam-1:0': false,
          'kd:namaz:c': true,
        },
      });
    final store = Store()..replaceAllSync(eskiYedek)..kayitKapali = true;

    expect(ezberTamamlandi(store, 123, 'abdest'), isTrue);
    expect(store.visual['ez:123:abdest'], isTrue, reason: 'eski anahtar silinmemeli');
    expect(store.visual['ezber:v1:123:abdest'], isTrue);
    expect(store.visual['saray:tur-1|2'], isTrue);
    expect(store.visual['dl:selam-1:0'], isFalse);
    expect(store.visual['kd:namaz:c'], isTrue);
  });

  test('yeni yedek geri yüklendiğinde ezber ve diğer görsel verileri birebir korunur', () {
    final source = Store()
      ..visual.addAll({
        'ezber:v1:10:abdest': true,
        'ezber:v1:11:namaz': false,
        'saray:tur-1|2': true,
        'dl:selam-1:0': false,
        'kd:namaz:c': true,
        'sy:1:4': true,
      });

    final yedek = _zipYedekGidisDonus(source.toJson());
    final restored = Store()..replaceAllSync(yedek);

    expect(restored.visual, equals(source.visual));
    expect(restored.toJson()['vk'], equals(yedek['vk']));
    expect(ezberTamamlandi(restored, 10, 'abdest'), isTrue);
    expect(ezberTamamlandi(restored, 11, 'namaz'), isFalse);
  });

  test('ezber anahtar öneki görsel işaretleriyle çakışmaz ve eski onayı silmez', () {
    final store = Store()
      ..replaceAllSync({
        'vk': {
          'ez:7:namaz': true,
          'saray:tur-1|1': true,
          'dil:kelime-1': true,
          'dl:kelime-1:0': false,
          'kd:namaz:o': true,
          'sy:2:3': true,
        },
      })
      ..kayitKapali = true;

    expect(ezberTamamlandi(store, 7, 'namaz'), isTrue);
    expect(store.visual.keys.toSet(), containsAll({
      'ez:7:namaz',
      'ezber:v1:7:namaz',
      'saray:tur-1|1',
      'dil:kelime-1',
      'dl:kelime-1:0',
      'kd:namaz:o',
      'sy:2:3',
    }));
    expect(store.visual.length, 7);
  });

  test('kullanıcı ezber onayını kaldırınca eski yedek anahtarı onu yeniden açmaz', () {
    final store = Store()
      ..replaceAllSync({'vk': {'ez:7:namaz': true}})
      ..kayitKapali = true;

    expect(ezberTamamlandi(store, 7, 'namaz'), isTrue);
    ezberDurumunuKaydet(store, 7, 'namaz', false);
    expect(ezberTamamlandi(store, 7, 'namaz'), isFalse);
    expect(store.visual['ez:7:namaz'], isTrue);
    expect(store.visual['ezber:v1:7:namaz'], isFalse);
  });
}
