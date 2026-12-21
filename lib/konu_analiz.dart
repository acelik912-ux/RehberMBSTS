import 'konu.dart';

/// Konu başına cevaplanmış, benzersiz sorulardan hesaplanan salt-okunur analiz.
///
/// [soruKonulari] soru kimliğini konu kimliğine eşler.
/// [cevaplar] soru kimliğini doğru/yanlış sonucuna eşler (true = doğru).
///
/// Bu sınıf Store'a yazmaz, tekrar aralıklarını değiştirmez ve kullanıcı verisi
/// üretmez. Aynı soru kimliği haritada yalnızca bir kez bulunduğundan tekrar
/// çözülen aynı soru analiz paydasını yapay olarak büyütmez.
class KonuAnaliz {
  KonuAnaliz._();

  static KonuAnalizRaporu hesapla({
    required Iterable<Konu> konular,
    required Map<String, String?> soruKonulari,
    required Map<String, bool> cevaplar,
    int yuzdeIcinAsgariSoru = 10,
  }) {
    if (yuzdeIcinAsgariSoru < 1) {
      throw ArgumentError.value(
        yuzdeIcinAsgariSoru,
        'yuzdeIcinAsgariSoru',
        'En az 1 olmalı.',
      );
    }

    // Iterable tek kullanımlık olsa bile güvenli biçimde yalnız bir kez tüketilir.
    final konuListesi = konular.toList(growable: false);
    final konuKimlikleri = konuListesi.map((k) => k.id).toSet();
    final sayaclar = <String, _KonuSayaci>{
      for (final id in konuKimlikleri) id: _KonuSayaci(),
    };

    // Map anahtarları benzersizdir: aynı soru ikinci kez sayılmaz.
    for (final cevap in cevaplar.entries) {
      final konuId = soruKonulari[cevap.key];
      if (konuId == null) continue;
      final sayac = sayaclar[konuId];
      if (sayac == null) continue; // Tanımsız konuya bağlı kayıtları yok say.
      sayac.cevaplanan++;
      if (cevap.value) {
        sayac.dogru++;
      } else {
        sayac.yanlis++;
      }
    }

    final sonuclar = <String, KonuAnalizSonucu>{
      for (final konu in konuListesi)
        konu.id: KonuAnalizSonucu._(
          konuId: konu.id,
          konuAdi: konu.ad,
          alanId: konu.alan,
          cevaplananSoru: sayaclar[konu.id]!.cevaplanan,
          dogru: sayaclar[konu.id]!.dogru,
          yanlis: sayaclar[konu.id]!.yanlis,
          yuzdeIcinAsgariSoru: yuzdeIcinAsgariSoru,
        ),
    };

    return KonuAnalizRaporu._(Map.unmodifiable(sonuclar));
  }
}

class _KonuSayaci {
  int cevaplanan = 0;
  int dogru = 0;
  int yanlis = 0;
}

/// Tek bir konu için hesaplanan sonuç. Yetersiz örneklemde yüzde null'dır.
class KonuAnalizSonucu {
  final String konuId;
  final String konuAdi;
  final String alanId;
  final int cevaplananSoru;
  final int dogru;
  final int yanlis;
  final int yuzdeIcinAsgariSoru;

  const KonuAnalizSonucu._({
    required this.konuId,
    required this.konuAdi,
    required this.alanId,
    required this.cevaplananSoru,
    required this.dogru,
    required this.yanlis,
    required this.yuzdeIcinAsgariSoru,
  });

  bool get yeterliVeri => cevaplananSoru >= yuzdeIcinAsgariSoru;

  /// Yalnızca yeterli sayıda farklı soru cevaplandıysa başarı yüzdesi.
  double? get basariYuzdesi =>
      yeterliVeri ? dogru * 100 / cevaplananSoru : null;
}

/// Bütün konu sonuçlarını ve yeterli/yetersiz veri özetini taşır.
class KonuAnalizRaporu {
  final Map<String, KonuAnalizSonucu> konular;

  const KonuAnalizRaporu._(this.konular);

  int get yeterliVeriKonuSayisi =>
      konular.values.where((k) => k.yeterliVeri).length;

  int get yetersizVeriKonuSayisi =>
      konular.length - yeterliVeriKonuSayisi;

  int get toplamCevaplananBenzersizSoru =>
      konular.values.fold(0, (toplam, k) => toplam + k.cevaplananSoru);

  List<KonuAnalizSonucu> get yeterliVeriliKonular =>
      konular.values.where((k) => k.yeterliVeri).toList(growable: false);

  List<KonuAnalizSonucu> get yetersizVeriliKonular =>
      konular.values.where((k) => !k.yeterliVeri).toList(growable: false);
}
