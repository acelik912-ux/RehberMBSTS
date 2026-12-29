import 'package:flutter_test/flutter_test.dart';
import 'package:rehber_mbsts/screens/gunluk_screen.dart';
import 'package:rehber_mbsts/store.dart';

void main() {
  test('eski yedekteki onay yeni anahtara taşınır, eski anahtar korunur', () {
    final store = Store()
      ..replaceAllSync({'v': 1, 'vk': {'ez:123:abdest': true}})
      ..kayitKapali = true;

    expect(ezberTamamlandi(store, 123, 'abdest'), isTrue);
    expect(store.visual['ezber:v1:123:abdest'], isTrue);
    expect(store.visual['ez:123:abdest'], isTrue);
  });

  test('yeni sürümde verilen onay eski sürümün anahtarına da yazılır', () {
    final store = Store()..kayitKapali = true;

    ezberDurumunuKaydet(store, 7, 'namaz', true);

    expect(store.visual['ezber:v1:7:namaz'], isTrue);
    expect(store.visual['ez:7:namaz'], isTrue);
    // Eski sürümün okuduğu anahtar da true olduğu için yeni yedek eski sürümde uyumludur.
    expect(store.visual['ez:7:namaz'] == true, isTrue);
  });

  test('ezber onayı kaldırılınca eski sürümde de kaldırılmış görünür', () {
    final store = Store()
      ..replaceAllSync({'v': 1, 'vk': {'ez:7:namaz': true}})
      ..kayitKapali = true;

    expect(ezberTamamlandi(store, 7, 'namaz'), isTrue);
    ezberDurumunuKaydet(store, 7, 'namaz', false);

    expect(ezberTamamlandi(store, 7, 'namaz'), isFalse);
    expect(store.visual['ezber:v1:7:namaz'], isFalse);
    expect(store.visual['ez:7:namaz'], isFalse);
  });

  test('yeni anahtardaki false eski anahtardaki eski true değerini geçersiz kılar', () {
    final store = Store()
      ..replaceAllSync({
        'v': 1,
        'vk': {'ez:7:namaz': true, 'ezber:v1:7:namaz': false},
      })
      ..kayitKapali = true;

    expect(ezberTamamlandi(store, 7, 'namaz'), isFalse);
    expect(store.visual['ez:7:namaz'], isTrue);
  });
}
