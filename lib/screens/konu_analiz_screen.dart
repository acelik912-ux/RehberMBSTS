import 'package:flutter/material.dart';

import '../app_state.dart';
import '../content.dart';
import '../konu.dart';
import '../konu_analiz.dart';
import '../store.dart';

const _yesil = Color(0xFF173F33);
const _krem = Color(0xFFF7F1E3);
const _altin = Color(0xFFC59A2E);
const _kirmizi = Color(0xFFA8402F);

/// Kişisel cevap kayıtlarından konu başarısını hesaplar; hiçbir veriyi değiştirmez.
Map<String, bool> konuAnalizCevaplariniTopla(KonuAgaci agac) {
  final cevaplar = <String, bool>{};
  final cevapGunleri = <String, int>{};
  void ekle(String id, bool dogru, int gun) {
    if (gun >= (cevapGunleri[id] ?? -1)) {
      cevaplar[id] = dogru;
      cevapGunleri[id] = gun;
    }
  }

  final testKimlikleri = <String, String>{
    for (var i = 0; i < content.questions.length; i++)
      testSoruKimligi(content.questions[i]): 'q:$i',
  };

  String normalize(String id) => testKimlikleri[id] ?? id;

  // Günlük kayıtlar eskiden yeniye birleştirilir; aynı sorunun son kaydı geçerlidir.
  final gunler = store.gunluk.entries.toList()
    ..sort((a, b) => a.key.compareTo(b.key));
  for (final gun in gunler) {
    for (final e in gun.value.sinavCevap.entries) {
      ekle(normalize(e.key), e.value, gun.key);
    }
    for (final e in gun.value.soruCevap.entries) {
      ekle(normalize(e.key), e.value, gun.key);
    }
  }

  // Konu testindeki son cevap, günlük kayıttan daha güncel olabilir.
  for (final e in store.konuCevap.entries) {
    final cv = e.value;
    if (cv.atlandi) continue;
    bool? dogru = cv.dogru;
    if (dogru == null) {
      final p = e.key.split(':');
      if (p.length == 3 && p[0] == 's') {
        final n = int.tryParse(p[1]) ?? -1;
        final i = int.tryParse(p[2]) ?? -1;
        final anahtar = agac.sinavDogru(n, i);
        if (anahtar != null) dogru = cv.cevap == anahtar;
      } else if (p.length == 2 && p[0] == 'q') {
        final i = int.tryParse(p[1]) ?? -1;
        if (i >= 0 && i < content.questions.length) {
          dogru = cv.cevap == content.questions[i].answer;
        }
      }
    }
    if (dogru != null) ekle(normalize(e.key), dogru, cv.gun);
  }

  // Hazır sınav ekranındaki cevaplar, eski günlük kayıtların üzerine yazılır.
  for (final e in store.sinav.entries) {
    for (var i = 0; i < e.value.length; i++) {
      final secim = e.value[i];
      if (secim < 0) continue;
      final dogru = agac.sinavDogru(e.key, i);
      // 9 = boş bırakıldı; bilgi düzeyini ölçmediği için analiz paydasına girmez.
      if (secim != 9 && dogru != null) {
        cevaplar['s:${e.key}:$i'] = secim == dogru;
      }
    }
  }
  return cevaplar;
}

class KonuAnalizScreen extends StatelessWidget {
  const KonuAnalizScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _krem,
      appBar: AppBar(
        backgroundColor: _yesil,
        foregroundColor: _krem,
        title: const Text('Konu başarı analizi', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: FutureBuilder<KonuAgaci>(
        future: KonuAgaci.yukle(),
        initialData: KonuAgaci.hazir,
        builder: (context, snap) {
          final agac = snap.data;
          if (agac == null) {
            if (snap.hasError) return const Center(child: Text('Konu verileri yüklenemedi.'));
            return const Center(child: CircularProgressIndicator());
          }
          return ListenableBuilder(
            listenable: store,
            builder: (context, _) {
              final cevaplar = konuAnalizCevaplariniTopla(agac);
              final soruKonulari = <String, String?>{};
              for (final k in agac.konular.values) {
                for (final id in agac.konuSorulari(k.id)) {
                  soruKonulari[id] = k.id;
                }
              }
              final rapor = KonuAnaliz.hesapla(
                konular: agac.konular.values,
                soruKonulari: soruKonulari,
                cevaplar: cevaplar,
              );
              final yeterli = rapor.yeterliVeriliKonular.toList()
                ..sort((a, b) => a.basariYuzdesi!.compareTo(b.basariYuzdesi!));
              final yetersiz = rapor.yetersizVeriliKonular.toList()
                ..sort((a, b) => b.cevaplananSoru.compareTo(a.cevaplananSoru));
              return ListView(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 28),
                children: [
                  Center(
                    child: Image.asset(
                      'assets/categories/konu_analiz_header.webp',
                      height: 150,
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                    ),
                  ),
                  _OzetKart(
                    toplam: rapor.toplamCevaplananBenzersizSoru,
                    yeterli: rapor.yeterliVeriKonuSayisi,
                    yetersiz: rapor.yetersizVeriKonuSayisi,
                    konuSayisi: rapor.konular.length,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Başarı yüzdesi yalnızca aynı konuda en az 10 farklı soru cevaplandığında gösterilir. Aynı soruyu tekrar çözmek sayıyı artırmaz.',
                    style: TextStyle(fontSize: 12.5, color: Color(0xFF5E6B66), height: 1.4),
                  ),
                  const SizedBox(height: 18),
                  if (yeterli.isNotEmpty) ...[
                    Text('Geliştirilmesi gereken konular', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800, color: _yesil)),
                    const SizedBox(height: 8),
                    for (final k in yeterli) _KonuSonucKarti(sonuc: k),
                    const SizedBox(height: 16),
                  ],
                  Text('Yüzde için veri bekleyen konular (${yetersiz.length})',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800, color: _yesil)),
                  const SizedBox(height: 8),
                  if (yetersiz.isEmpty)
                    const Text('Bütün konularda yeterli sayıda farklı soru cevaplandı.')
                  else
                    for (final k in yetersiz) _KonuSonucKarti(sonuc: k),
                  if (cevaplar.isEmpty)
                    const Padding(
                      padding: EdgeInsets.only(top: 18),
                      child: Text('Henüz analiz edilebilecek bir cevap kaydı yok. Soru çözdükçe bu ekran kendiliğinden güncellenir.'),
                    ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class _OzetKart extends StatelessWidget {
  final int toplam, yeterli, yetersiz, konuSayisi;
  const _OzetKart({required this.toplam, required this.yeterli, required this.yetersiz, required this.konuSayisi});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _yesil,
          borderRadius: BorderRadius.circular(18),
          boxShadow: const [BoxShadow(color: Color(0x18000000), blurRadius: 12, offset: Offset(0, 4))],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Çalışma verin', style: TextStyle(color: Color(0xFFD9C58D), fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text('$toplam benzersiz soru', style: const TextStyle(color: Colors.white, fontSize: 25, fontWeight: FontWeight.w900)),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: _OzetSayi(sayi: yeterli, etiket: 'Yüzdesi hesaplanan', renk: const Color(0xFFB7E2C2))),
            Expanded(child: _OzetSayi(sayi: yetersiz, etiket: 'Veri bekleyen', renk: const Color(0xFFF0D49A))),
            Expanded(child: _OzetSayi(sayi: konuSayisi, etiket: 'Toplam konu', renk: Colors.white)),
          ]),
        ]),
      );
}

class _OzetSayi extends StatelessWidget {
  final int sayi;
  final String etiket;
  final Color renk;
  const _OzetSayi({required this.sayi, required this.etiket, required this.renk});

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('$sayi', style: TextStyle(color: renk, fontSize: 22, fontWeight: FontWeight.w900)),
        Text(etiket, style: const TextStyle(color: Colors.white70, fontSize: 10.5)),
      ]);
}

class _KonuSonucKarti extends StatelessWidget {
  final KonuAnalizSonucu sonuc;
  const _KonuSonucKarti({required this.sonuc});

  @override
  Widget build(BuildContext context) {
    final yuzde = sonuc.basariYuzdesi;
    final renk = yuzde == null ? _altin : (yuzde < 60 ? _kirmizi : _yesil);
    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 7),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(sonuc.konuAdi, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
          const SizedBox(height: 3),
          Text('${areaById(sonuc.alanId).name} · ${sonuc.cevaplananSoru} farklı soru',
              style: const TextStyle(color: Color(0xFF68736E), fontSize: 11.5)),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  minHeight: 8,
                  value: yuzde == null ? (sonuc.cevaplananSoru / sonuc.yuzdeIcinAsgariSoru).clamp(0, 1) : yuzde / 100,
                  color: renk,
                  backgroundColor: const Color(0xFFE8E6DF),
                ),
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(
              width: 54,
              child: Text(yuzde == null ? '${sonuc.cevaplananSoru}/${sonuc.yuzdeIcinAsgariSoru}' : '%${yuzde.round()}',
                  textAlign: TextAlign.end, style: TextStyle(fontWeight: FontWeight.w900, color: renk)),
            ),
          ]),
          const SizedBox(height: 5),
          Text(yuzde == null ? 'Yüzde için ${sonuc.yuzdeIcinAsgariSoru - sonuc.cevaplananSoru} farklı soru daha cevapla.' :
            '${sonuc.dogru} doğru · ${sonuc.yanlis} yanlış',
            style: const TextStyle(fontSize: 11.5, color: Color(0xFF68736E))),
        ]),
      ),
    );
  }
}
