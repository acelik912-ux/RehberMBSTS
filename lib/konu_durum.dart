// Konu haritası: konu durumu (gri/mavi/yeşil/turuncu), konunun ilgili kavramları ve arama.
// Hepsi mevcut verilerden hesaplanır; yeni bilgi üretilmez, hiçbir şey saklanmaz
// (elle verilen durum dışında: Store.konuDurumKaydet).
import 'package:flutter/material.dart';

import 'baglanti.dart';
import 'content.dart';
import 'konu.dart';
import 'store.dart';

enum KonuDurum { calisilmadi, calisiliyor, ogrenildi, tekrar }

extension KonuDurumGorunum on KonuDurum {
  Color get renk => switch (this) {
        KonuDurum.calisilmadi => const Color(0xFF8C9399), // gri
        KonuDurum.calisiliyor => const Color(0xFF2F6FD0), // mavi
        KonuDurum.ogrenildi => const Color(0xFF2E7D4F), // yeşil
        KonuDurum.tekrar => const Color(0xFFE07B00), // turuncu
      };
  String get ad => switch (this) {
        KonuDurum.calisilmadi => 'Henüz çalışılmadı',
        KonuDurum.calisiliyor => 'Çalışılıyor',
        KonuDurum.ogrenildi => 'Öğrenildi',
        KonuDurum.tekrar => 'Tekrar gerekiyor',
      };
  String get kisa => switch (this) {
        KonuDurum.calisilmadi => 'Çalışılmadı',
        KonuDurum.calisiliyor => 'Çalışılıyor',
        KonuDurum.ogrenildi => 'Öğrenildi',
        KonuDurum.tekrar => 'Tekrar',
      };
  IconData get ikon => switch (this) {
        KonuDurum.calisilmadi => Icons.radio_button_unchecked,
        KonuDurum.calisiliyor => Icons.timelapse,
        KonuDurum.ogrenildi => Icons.check_circle,
        KonuDurum.tekrar => Icons.replay_circle_filled,
      };
}

/// Bir konunun öğrenme ve tekrar durumu ve dayandığı sayılar.
class KonuDurumBilgi {
  final KonuDurum durum;
  final String neden;
  final String? elle; // 'c' | 'o' | 't' | null
  final int madde, okunan, kart, vadesiGelen, cozulen, dogru, yanlis;
  final List<String> yanlisSorular; // çözülmemiş yanlışlar: s:<sınav>:<sıra>, q:<sıra>
  const KonuDurumBilgi(this.durum, this.neden, this.elle, this.madde, this.okunan, this.kart, this.vadesiGelen, this.cozulen, this.dogru,
      this.yanlis, this.yanlisSorular);
}

/// Bütün konuların durumu. Kurallar sırayla:
/// 1. elle "tekrar" → turuncu; 2. konunun maddelerinde zamanı gelmiş tekrar kartı → turuncu;
/// 3. elle "öğrendim" → yeşil; 4. elle "çalışıyorum" → mavi; 5. çözülmemiş yanlış soru → turuncu;
/// 6. okunan madde, tekrar kartı ya da çözülen soru → mavi; 7. hiçbiri → gri.
/// Yeşil yalnız kullanıcı işaretleyince olur; otomatik "öğrenildi" verilmez.
Map<String, KonuDurumBilgi> konuDurumlari(KonuAgaci agac, Store s, List<Question> testSorulari) {
  final gun = today();
  final cozulen = <String, int>{}, dogru = <String, int>{}, yanlis = <String, List<String>>{};
  for (final e in s.sinav.entries) {
    final n = e.key;
    for (var i = 0; i < e.value.length; i++) {
      final a = e.value[i];
      if (a < 0) continue; // bakılmadı
      final k = agac.sinavKonusu(n, i);
      if (k == null) continue;
      cozulen[k] = (cozulen[k] ?? 0) + 1;
      if (a == agac.sinavDogru(n, i)) {
        dogru[k] = (dogru[k] ?? 0) + 1;
      } else if (!s.sinavOgrenildi(n, i)) {
        (yanlis[k] ??= []).add('s:$n:$i'); // boş bırakılan (9) da Yanlışlarım'daki gibi yanlış sayılır
      }
    }
  }
  // konu testinde çözülen hazır sınav soruları (sınavın kendisinde cevaplanmadıysa); atlananlar sayılmaz
  for (final e in s.konuCevap.entries) {
    final p = e.key.split(':');
    if (p.length != 3 || p[0] != 's' || e.value.atlandi) continue;
    final n = int.tryParse(p[1]) ?? -1, i = int.tryParse(p[2]) ?? -1;
    final cv = s.sinav[n];
    if (cv != null && i >= 0 && i < cv.length && cv[i] >= 0) continue;
    final k = agac.sinavKonusu(n, i);
    if (k == null) continue;
    cozulen[k] = (cozulen[k] ?? 0) + 1;
    final dg = e.value.dogru ?? (e.value.cevap == agac.sinavDogru(n, i));
    if (dg) {
      dogru[k] = (dogru[k] ?? 0) + 1;
    } else if (!s.sinavOgrenildi(n, i)) {
      (yanlis[k] ??= []).add(e.key);
    }
  }
  for (var i = 0; i < testSorulari.length; i++) {
    if (!s.isWrongBefore(testSorulari[i])) continue;
    final k = agac.testKonusu(i);
    if (k != null) (yanlis[k] ??= []).add('q:$i');
  }
  final out = <String, KonuDurumBilgi>{};
  for (final k in agac.konular.values) {
    var okunan = 0, kart = 0, vade = 0;
    for (final m in k.maddeler) {
      if (s.read.contains(m)) okunan++;
      final c = s.cards[m];
      if (c != null) {
        kart++;
        if (c.due <= gun) vade++;
      }
    }
    final elle = s.konuDurumKaydi(k.id);
    final cz = cozulen[k.id] ?? 0, dg = dogru[k.id] ?? 0;
    final yl = yanlis[k.id] ?? const <String>[];
    final (KonuDurum d, String neden) = elle == 't'
        ? (KonuDurum.tekrar, 'Sen “tekrar gerekiyor” olarak işaretledin.')
        : vade > 0
            ? (KonuDurum.tekrar, '$vade tekrar kartının zamanı geldi.')
            : elle == 'o'
                ? (KonuDurum.ogrenildi, 'Sen “öğrendim” olarak işaretledin.')
                : elle == 'c'
                    ? (KonuDurum.calisiliyor, 'Sen “çalışıyorum” olarak işaretledin.')
                    : yl.isNotEmpty
                        ? (KonuDurum.tekrar, 'Bu konuda ${yl.length} çözülmemiş yanlışın var.')
                        : (okunan > 0 || kart > 0 || cz > 0)
                            ? (KonuDurum.calisiliyor, 'Bu konuda çalışmaya başladın.')
                            : (KonuDurum.calisilmadi, 'Bu konuda henüz kayıt yok.');
    out[k.id] = KonuDurumBilgi(d, neden, elle, k.maddeler.length, okunan, kart, vade, cz, dg, yl.length, yl);
  }
  return out;
}

/// Konunun ilgili kavramları: bağlantı haritasındaki 317 varlıktan (kişi, kavram, eser, olay, mezhep, din)
/// bu konunun maddelerinde (3 puan) ya da sorularında (1 puan) geçenler, puana göre.
class KonuKavramlari {
  static Map<String, List<(Baglanti, int)>>? _onbellek;

  static Map<String, List<(Baglanti, int)>> hesapla(KonuAgaci agac, List<Baglanti> liste) {
    if (_onbellek != null) return _onbellek!;
    final maddeKonu = <String, String>{for (final k in agac.konular.values) for (final m in k.maddeler) m: k.id};
    final puan = <String, Map<Baglanti, int>>{};
    for (final b in liste) {
      for (final y in b.yerler) {
        final p = y.split(':');
        String? k;
        var w = 1;
        if (p[0] == 'm' && p.length == 2) {
          k = maddeKonu[p[1]];
          w = 3;
        } else if (p[0] == 's' && p.length == 3) {
          k = agac.sinavKonusu(int.tryParse(p[1]) ?? -1, int.tryParse(p[2]) ?? -1);
        } else if (p[0] == 'q' && p.length == 2) {
          k = agac.testKonusu(int.tryParse(p[1]) ?? -1);
        }
        if (k == null) continue;
        final m = puan.putIfAbsent(k, () => {});
        m[b] = (m[b] ?? 0) + w;
      }
    }
    return _onbellek = {
      for (final e in puan.entries) e.key: (e.value.entries.map((x) => (x.key, x.value)).toList()..sort((a, b) => b.$2 != a.$2 ? b.$2 - a.$2 : a.$1.ad.compareTo(b.$1.ad))),
    };
  }

  /// Bir varlığın en çok geçtiği konu (aramada kavramdan konuya gitmek için).
  static String? enIlgiliKonu(String varlikId) {
    String? en;
    var p = 0;
    for (final e in (_onbellek ?? const <String, List<(Baglanti, int)>>{}).entries) {
      for (final (b, w) in e.value) {
        if (b.id == varlikId && w > p) {
          p = w;
          en = e.key;
        }
      }
    }
    return en;
  }
}

/// Arama sonucu: konu adı, madde adı (alt konu), kavram (bağlantı haritası) ya da karışan kavram.
class KonuArama {
  final String tur; // 'konu' | 'madde' | 'kavram' | 'karisan'
  final String ad, konuId;
  final String? ikon;
  const KonuArama(this.tur, this.ad, this.konuId, [this.ikon]);
}

List<KonuArama> konuAra(String sorgu, KonuAgaci agac, Content c, List<Baglanti> liste) {
  final q = norm(sorgu.trim());
  if (q.length < 2) return const [];
  bool uy(String s) => norm(s).contains(q);
  final out = <KonuArama>[];
  final gorulen = <String>{};
  void ekle(KonuArama a) {
    if (gorulen.add('${a.tur}|${a.ad}|${a.konuId}')) out.add(a);
  }

  for (final k in agac.konular.values) {
    if (uy(k.ad)) ekle(KonuArama('konu', k.ad, k.id));
  }
  for (final k in agac.konular.values) {
    for (final m in k.maddeler) {
      final e = c.entries[m];
      if (e != null && (uy(e.title) || e.aliases.any(uy))) ekle(KonuArama('madde', e.title, k.id, e.icon.isEmpty ? null : e.icon));
    }
  }
  KonuKavramlari.hesapla(agac, liste);
  for (final b in liste) {
    if (!uy(b.ad)) continue;
    final k = KonuKavramlari.enIlgiliKonu(b.id);
    if (k != null) ekle(KonuArama('kavram', b.ad, k, b.ikon));
  }
  for (final g in agac.karisanlar) {
    if (g.konu == null) continue;
    for (final t in g.kavramlar) {
      if (uy(t)) ekle(KonuArama('karisan', t, g.konu!));
    }
  }
  return out;
}
