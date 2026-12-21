import 'package:flutter_test/flutter_test.dart';
import 'package:rehber_mbsts/konu.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Konu ağacı veri bütünlüğü', () {
    late KonuAgaci agac;

    setUpAll(() async {
      agac = await KonuAgaci.yukle();
    });

    test('66 konu sekiz alana eksiksiz dağılmıştır', () {
      expect(agac.konular.length, 66);
      expect(agac.alanSirasi.length, 8);

      final siradakiKimlikler = agac.alanSirasi.values.expand((x) => x).toList();
      expect(siradakiKimlikler.length, 66);
      expect(siradakiKimlikler.toSet().length, 66);
      expect(siradakiKimlikler.toSet(), agac.konular.keys.toSet());
    });

    test('bütün bağlantılar mevcut konulara gider ve kendine dönmez', () {
      for (final konu in agac.konular.values) {
        for (final hedef in [...konu.onKosul, ...konu.sonra, ...konu.ilgili, ...konu.karsilastir]) {
          expect(agac.konu(hedef), isNotNull, reason: '${konu.id} → $hedef');
          expect(hedef, isNot(konu.id), reason: '${konu.id} kendisine bağlanmış');
        }

        for (final liste in [konu.onKosul, konu.sonra, konu.ilgili, konu.karsilastir]) {
          expect(liste.toSet().length, liste.length, reason: '${konu.id} içinde yinelenen bağlantı');
        }
      }
    });

    test('ön koşul ve sonraki konu kayıtları karşılıklıdır', () {
      for (final konu in agac.konular.values) {
        for (final oncekiId in konu.onKosul) {
          expect(
            agac.konu(oncekiId)!.sonra,
            contains(konu.id),
            reason: '${konu.id} ön koşulu $oncekiId, ancak ters bağlantısı yok',
          );
        }
        for (final sonrakiId in konu.sonra) {
          expect(
            agac.konu(sonrakiId)!.onKosul,
            contains(konu.id),
            reason: '${konu.id} sonraki konu $sonrakiId, ancak ön koşul kaydı yok',
          );
        }
      }
    });

    test('ön koşul zincirinde döngü bulunmaz', () {
      final tamamlanan = <String>{};
      final yol = <String>{};

      void ziyaret(String id) {
        if (tamamlanan.contains(id)) return;
        expect(yol.contains(id), isFalse, reason: 'Ön koşul döngüsü: ${[...yol, id].join(' → ')}');

        yol.add(id);
        for (final onceki in agac.konu(id)!.onKosul) {
          ziyaret(onceki);
        }
        yol.remove(id);
        tamamlanan.add(id);
      }

      for (final id in agac.konular.keys) {
        ziyaret(id);
      }
      expect(tamamlanan.length, 66);
    });

    test('her alanın öğrenme sırası kendi konularıyla tutarlıdır', () {
      for (final entry in agac.alanSirasi.entries) {
        for (final id in entry.value) {
          expect(agac.konu(id)!.alan, entry.key, reason: '$id yanlış alanda sıralanmış');
        }
      }
    });
  });
}
