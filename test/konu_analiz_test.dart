import 'package:flutter_test/flutter_test.dart';
import 'package:rehber_mbsts/konu.dart';
import 'package:rehber_mbsts/konu_analiz.dart';

Konu konu(String id, {String ad = 'Test konusu', String alan = 'hadis'}) => Konu(
      id,
      alan,
      ad,
      0,
      const [],
      const [],
      const [],
      const [],
      const [],
    );

void main() {
  group('KonuAnaliz (salt okunur)', () {
    test('cevap yoksa bütün konular yetersizdir ve yüzde üretilmez', () {
      final rapor = KonuAnaliz.hesapla(
        konular: [konu('k1')],
        soruKonulari: const {},
        cevaplar: const {},
      );

      final sonuc = rapor.konular['k1']!;
      expect(sonuc.cevaplananSoru, 0);
      expect(sonuc.dogru, 0);
      expect(sonuc.yanlis, 0);
      expect(sonuc.yeterliVeri, isFalse);
      expect(sonuc.basariYuzdesi, isNull);
      expect(rapor.yeterliVeriKonuSayisi, 0);
      expect(rapor.yetersizVeriKonuSayisi, 1);
    });

    test('eşik altındaki örneklemde başarı yüzdesi gösterilmez', () {
      final soruKonulari = <String, String?>{
        for (var i = 0; i < 9; i++) 's:$i': 'k1',
      };
      final cevaplar = <String, bool>{
        for (var i = 0; i < 9; i++) 's:$i': i.isEven,
      };

      final sonuc = KonuAnaliz.hesapla(
        konular: [konu('k1')],
        soruKonulari: soruKonulari,
        cevaplar: cevaplar,
      ).konular['k1']!;

      expect(sonuc.cevaplananSoru, 9);
      expect(sonuc.yeterliVeri, isFalse);
      expect(sonuc.basariYuzdesi, isNull);
    });

    test('10 farklı cevapta yüzde hesaplanır', () {
      final soruKonulari = <String, String?>{
        for (var i = 0; i < 10; i++) 's:$i': 'k1',
      };
      final cevaplar = <String, bool>{
        for (var i = 0; i < 10; i++) 's:$i': i < 7,
      };

      final sonuc = KonuAnaliz.hesapla(
        konular: [konu('k1')],
        soruKonulari: soruKonulari,
        cevaplar: cevaplar,
      ).konular['k1']!;

      expect(sonuc.cevaplananSoru, 10);
      expect(sonuc.dogru, 7);
      expect(sonuc.yanlis, 3);
      expect(sonuc.yeterliVeri, isTrue);
      expect(sonuc.basariYuzdesi, 70);
    });

    test('aynı soru kimliği yalnızca bir kez sayılır', () {
      // Map'te aynı anahtar ikinci kez verilirse tek kayıt kalır.
      final cevaplar = Map<String, bool>.fromEntries([
        const MapEntry('s:1:0', false),
        const MapEntry('s:1:0', true),
      ]);

      final sonuc = KonuAnaliz.hesapla(
        konular: [konu('k1')],
        soruKonulari: const {'s:1:0': 'k1'},
        cevaplar: cevaplar,
      ).konular['k1']!;

      expect(sonuc.cevaplananSoru, 1);
      expect(sonuc.dogru, 1);
      expect(sonuc.yanlis, 0);
      expect(sonuc.basariYuzdesi, isNull);
    });

    test('konusu bulunmayan veya tanımsız konuya bağlı soru sayılmaz', () {
      final rapor = KonuAnaliz.hesapla(
        konular: [konu('k1')],
        soruKonulari: const {
          's:1': 'k1',
          's:2': null,
          's:3': 'olmayan-konu',
        },
        cevaplar: const {
          's:1': true,
          's:2': true,
          's:3': false,
          's:4': true,
        },
      );

      expect(rapor.konular['k1']!.cevaplananSoru, 1);
      expect(rapor.toplamCevaplananBenzersizSoru, 1);
    });

    test('özel yüzde eşiği sıfır veya negatif olamaz', () {
      expect(
        () => KonuAnaliz.hesapla(
          konular: [konu('k1')],
          soruKonulari: const {},
          cevaplar: const {},
          yuzdeIcinAsgariSoru: 0,
        ),
        throwsArgumentError,
      );
    });

    test('yeterli ve yetersiz konu sayıları birlikte raporlanır', () {
      final konular = [konu('yeterli'), konu('yetersiz')];
      final soruKonulari = <String, String?>{
        for (var i = 0; i < 10; i++) 'a:$i': 'yeterli',
        'b:0': 'yetersiz',
      };
      final cevaplar = <String, bool>{
        for (var i = 0; i < 10; i++) 'a:$i': true,
        'b:0': false,
      };

      final rapor = KonuAnaliz.hesapla(
        konular: konular,
        soruKonulari: soruKonulari,
        cevaplar: cevaplar,
      );

      expect(rapor.konular.length, 2);
      expect(rapor.yeterliVeriKonuSayisi, 1);
      expect(rapor.yetersizVeriKonuSayisi, 1);
      expect(rapor.yeterliVeriliKonular.single.konuId, 'yeterli');
      expect(rapor.yetersizVeriliKonular.single.konuId, 'yetersiz');
    });
    test('rapor haritası dışarıdan değiştirilemez', () {
      final rapor = KonuAnaliz.hesapla(
        konular: [konu('a')],
        soruKonulari: const {},
        cevaplar: const {},
      );

      expect(() => rapor.konular.clear(), throwsA(isA<UnsupportedError>()));
    });
  });
}
