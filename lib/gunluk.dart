// Akıllı günlük çalışma: hesap katmanı (ekransız, tek başına test edilir).
//
// 17 haftalık planı (plan.json'a dokunmadan) günlere böler ve günün rotasını hesaplar:
// 1 yeni konu → 2 konu öğrenme (maddeler) → 3 soru çözümü → 4 yanlış analizi → 5 akıllı tekrar → 6 gün sonu.
//
// İlkeler (ön analiz, kullanıcı onayı 20 Aralık 2026):
// - Bir işin bitip bitmediği var olan kayıtlardan okunur (read, sinav, cards, visual 'pl:'); Store.gunluk yalnızca
//   "hangi gün" bilgisini verir. Konu sayfasını açmak konuyu öğrenmiş saymaz; maddelerin okunması esastır.
// - Takvim kaymaz. Bu haftanın geçmiş günlerinden kalan iş günlük hedefin en fazla %30'u kadar bugüne gelir,
//   sığmayan pazara kalır; pazarın sınırı bir günlük hedeftir. Hiçbir iş silinmez, ertelenenler listede durur.
// - Günlük hedef aşılırsa önce konu soruları 10'dan 5'e iner, sonra günün sınavının yarıları ertelenir.
//   Yeni konu, maddeler, zamanı gelen kartlar ve bugünün yanlışları hiç ertelenmez.
// - Konu soruları 1–90. sınavlardan ve madde testlerinden gelir; 91–100 son iki haftaya saklıdır. Bu haftanın
//   ve yarım bırakılmış sınavların soruları ile daha önce cevaplanan sorular verilmez; bir sınavdan en fazla
//   8 soru konu sorusu olur (sınavların deneme niteliği korunur).
// - Maddeler kendiliğinden tekrar kartına eklenmez.
import 'dart:math';

import 'content.dart';
import 'konu.dart';
import 'plan.dart';
import 'store.dart';

/// Takvim günü → gün numarası (Store.today() ile aynı sayım: 1 Ocak 2024'ten beri geçen gün).
int gunNo(DateTime t) => DateTime.utc(t.year, t.month, t.day).difference(DateTime.utc(2024)).inDays;

/// Gün numarası → takvim günü.
DateTime gunTarihi(int g) => DateTime(2024, 1, 1 + g);

const telafiPayi = 0.3; // günlük hedefin en fazla bu kadarı geciken işe ayrılır
const konuSoruAdedi = 10;
const hafifKonuSoruAdedi = 5;
const sakliSinavIlk = 91; // 91–100: son iki haftanın denemeleri, konu sorusu olarak kullanılmaz
const sinavBasinaKonuSorusu = 8; // bir sınavdan konu sorusu olarak verilebilecek en fazla soru
/// Eski (C aşamasından önceki) yanlışlardan bir çalışma gününde ilk kez tekrara girebilecek en fazla soru. Yalnızca
/// eski yanlışların sıradan çıkışını sınırlar: yeni yanlışların 1–3–7 tekrarları ve zamanı gelmiş planlı tekrarlar
/// bu sınıra girmez, ertelenmez.
const eskiYanlisGunluk = 15;

/// Tahmini süre (dakika).
const konuDakika = 2.0, soruDakika = 1.5, yanlisDakika = 2.0, kartDakika = 0.5, gunSonuDakika = 2.0;

/// Madde okuma süresi: 3 dk + her 60 kelime için 1 dk.
double maddeDakikasi(Entry? e) {
  if (e == null) return 3;
  final kelime = RegExp(r'\S+').allMatches('${e.summary} ${e.body}').length;
  return 3 + kelime / 60;
}

/// Plana girmeyen konu: konu ağacında bağlı olduğu konunun haftasına "ek konu" olarak girer.
/// [sonra] boşsa haftanın ilk günü (ön koşul olduğu için), doluysa o konunun günü, ondan sonra.
class EkKonu {
  final String konu;
  final int hafta;
  final String? sonra;
  const EkKonu(this.konu, this.hafta, this.sonra);
}

/// Ön analiz 3. bölüm, B seçeneği (kullanıcı onayı 20 Aralık 2026). Plan dosyası değişmez.
const ekKonular = [
  EkKonu('k-giris', 3, null),
  EkKonu('f-giris', 3, null),
  EkKonu('h-ilim', 4, 'h-sihhat'),
  EkKonu('q-sure', 8, 'q-genel'),
  EkKonu('f-mezhep', 10, 'f-delil'),
  EkKonu('h-metin', 11, 'h-kavram'),
  EkKonu('m-fikhi', 11, 'm-giris'),
  EkKonu('t-kavram', 12, 't-sure'),
  EkKonu('k-akim', 12, 'd-genel'),
];

/// Planda bir gün: hafta ve haftanın günü (0 pazartesi … 6 pazar).
class PlanKonumu {
  final PlanHafta hafta;
  final int gun;
  final int haftaBasi; // pazartesinin gün numarası
  final bool sinavGunu;
  const PlanKonumu(this.hafta, this.gun, this.haftaBasi, this.sinavGunu);
}

/// Haftanın bir günü için plan: yeni konular, okunacak maddeler, konu sorularının konuları, günün sınavı.
class GunPlani {
  final int gun;
  final List<String> konular;
  final List<String> maddeler;
  final List<String> soruKonulari;
  final int? sinav;
  const GunPlani(this.gun, this.konular, this.maddeler, this.soruKonulari, this.sinav);
}

class HaftaBolumu {
  final PlanHafta hafta;
  final List<GunPlani> gunler; // 7 gün
  final List<String> konular; // haftanın bütün konuları (ek konular dahil), öğrenme sırasıyla
  final List<String> maddeler; // haftanın bütün maddeleri (ek maddeler dahil)
  const HaftaBolumu(this.hafta, this.gunler, this.konular, this.maddeler);
}

/// Planın günlere bölünmüş hâli. Bir kez kurulur; plan ve konu ağacı yalnızca okunur.
class GunlukPlan {
  final List<PlanHafta> plan;
  final KonuAgaci agac;
  final double Function(String madde) maddeDakika;
  final Map<String, List<String>> ekMaddeler; // ek konu → plana girmeyen, o hafta okunacak maddeleri
  final Map<String, List<String>> _maddeKonulari;
  final Map<int, HaftaBolumu> _bolumler = {};

  GunlukPlan(this.plan, this.agac, this.maddeDakika)
      : ekMaddeler = _ekMaddeleriBul(plan, agac),
        _maddeKonulari = _maddeKonulariBul(agac);

  static Map<String, List<String>> _maddeKonulariBul(KonuAgaci agac) {
    final out = <String, List<String>>{};
    for (final k in agac.konular.values) {
      for (final m in k.maddeler) {
        out.putIfAbsent(m, () => []).add(k.id);
      }
    }
    return out;
  }

  static Map<String, List<String>> _ekMaddeleriBul(List<PlanHafta> plan, KonuAgaci agac) {
    final plandaki = {for (final h in plan) ...h.maddeler};
    final atanan = <String>{};
    final sirali = List.of(ekKonular)..sort((a, b) => a.hafta.compareTo(b.hafta));
    return {
      for (final e in sirali)
        e.konu: [
          for (final m in agac.konu(e.konu)?.maddeler ?? const <String>[])
            if (!plandaki.contains(m) && atanan.add(m)) m,
        ],
    };
  }

  /// Gün numarası plandaysa konumu; plandan önce ya da sonraysa null.
  PlanKonumu? konum(int gun) {
    for (final h in plan) {
      final b = gunNo(h.bas);
      if (gun >= b && gun < b + 7) return PlanKonumu(h, gun - b, b, identical(h, plan.last) && gun - b == 6);
    }
    return null;
  }

  HaftaBolumu hafta(PlanHafta h) => _bolumler.putIfAbsent(h.no, () => _bol(h));

  /// Maddenin bu haftadaki konusu: birden çok konuya bağlıysa haftada en çok maddesi olan (ek konu olmayan) konu.
  String? _maddeKonusu(String m, List<String> haftaMaddeleri, Set<String> ekler) {
    final aday = _maddeKonulari[m] ?? const <String>[];
    if (aday.isEmpty) return null;
    // Önce normal konuları tercih et; ancak maddenin tek sahibi ek konuysa
    // onu da seç. Aksi hâlde konu kimliği '?' olur ve konu ağacı çözümlenemez.
    final normal = aday.where((k) => !ekler.contains(k)).toList();
    final secenekler = normal.isNotEmpty ? normal : aday;
    String? en;
    var enSayi = -1;
    for (final k in secenekler) {
      final sayi = haftaMaddeleri.where((x) => (_maddeKonulari[x] ?? const <String>[]).contains(k)).length;
      if (sayi > enSayi) {
        en = k;
        enSayi = sayi;
      }
    }
    return en;
  }

  /// Ön koşulu olan konu önce gelir; eşitlikte plandaki sıra korunur.
  List<String> _konuSirasi(List<String> konular) {
    final kalan = List.of(konular);
    final out = <String>[];
    while (kalan.isNotEmpty) {
      var i = kalan.indexWhere((k) => !(agac.konu(k)?.onKosul ?? const <String>[]).any((o) => o != k && kalan.contains(o)));
      if (i < 0) i = 0; // döngü varsa plan sırası
      out.add(kalan.removeAt(i));
    }
    return out;
  }

  HaftaBolumu _bol(PlanHafta h) {
    final ekler = {for (final e in ekKonular) e.konu};
    final haftaEkleri = [for (final e in ekKonular) if (e.hafta == h.no) e];
    // haftanın maddeleri konularına göre (plan sırasıyla)
    final konuMaddeleri = <String, List<String>>{};
    for (final m in h.maddeler) {
      final k = _maddeKonusu(m, h.maddeler, ekler) ?? '?';
      final l = konuMaddeleri.putIfAbsent(k, () => []);
      if (!l.contains(m)) l.add(m);
    }
    final sira = _konuSirasi(konuMaddeleri.keys.toList());
    // sıralı dizi: (konu, madde ya da null); ek konular ilk güne ya da bağlı konunun arkasına
    final dizi = <(String, String?)>[];
    void ekle(String k, List<String> ms) {
      if (ms.isEmpty) {
        dizi.add((k, null));
      } else {
        for (final m in ms) {
          dizi.add((k, m));
        }
      }
    }

    for (final e in haftaEkleri.where((e) => e.sonra == null)) {
      ekle(e.konu, ekMaddeler[e.konu] ?? const []);
    }
    for (final k in sira) {
      ekle(k, konuMaddeleri[k]!);
      for (final e in haftaEkleri.where((e) => e.sonra == k)) {
        ekle(e.konu, ekMaddeler[e.konu] ?? const []);
      }
    }
    // bağlı konusu bu hafta yoksa haftanın sonuna
    for (final e in haftaEkleri.where((e) => e.sonra != null && !konuMaddeleri.containsKey(e.sonra))) {
      ekle(e.konu, ekMaddeler[e.konu] ?? const []);
    }

    final maddeSayisi = dizi.where((x) => x.$2 != null).length;
    final parcalar = _parcala(dizi, dizi.isEmpty ? 0 : max(1, min(5, maddeSayisi)));
    final konular = <String>[];
    for (final (k, _) in dizi) {
      if (!konular.contains(k)) konular.add(k);
    }
    final gunler = <GunPlani>[];
    for (var g = 0; g < 7; g++) {
      final sinav = g < 6 && g < h.sinavlar.length ? h.sinavlar[g] : null;
      if (g < 5) {
        final p = g < parcalar.length ? parcalar[g] : const <(String, String?)>[];
        final gk = <String>[];
        for (final (k, _) in p) {
          if (!gk.contains(k)) gk.add(k);
        }
        gunler.add(GunPlani(g, gk, [for (final (_, m) in p) if (m != null) m], gk, sinav));
      } else if (g == 5) {
        gunler.add(GunPlani(g, const [], const [], konular, sinav)); // cumartesi: haftanın konularından karışık
      } else {
        gunler.add(GunPlani(g, const [], const [], const [], sinav)); // pazar: telafi ve değerlendirme
      }
    }
    return HaftaBolumu(h, gunler, konular, [for (final (_, m) in dizi) if (m != null) m]);
  }

  /// Sıralı diziyi [n] ardışık güne böler: en yüklü günü en aza indirir; aynı konuyu ikiye bölmek 4 dk sayılır.
  /// Maddesiz ek konu bir önceki öğeyle (bağlı olduğu konuyla) aynı güne düşer.
  List<List<(String, String?)>> _parcala(List<(String, String?)> dizi, int n, {bool yapistir = true}) {
    if (n <= 0) return const [];
    final w = [for (final (_, m) in dizi) m == null ? 0.0 : maddeDakika(m)];
    List<int>? enIyi;
    var enIyiDeger = double.infinity, enIyiKare = double.infinity;
    final sinir = <int>[];
    void dene(int bas, int kalanParca) {
      if (kalanParca == 1) {
        final b = [0, ...sinir, dizi.length];
        var enCok = 0.0, kare = 0.0, bolme = 0;
        for (var i = 0; i + 1 < b.length; i++) {
          var t = 0.0;
          for (var j = b[i]; j < b[i + 1]; j++) {
            t += w[j];
          }
          enCok = max(enCok, t);
          kare += t * t;
          if (i > 0 && dizi[b[i] - 1].$1 == dizi[b[i]].$1) bolme++;
        }
        final deger = enCok + 4.0 * bolme;
        if (deger < enIyiDeger - 1e-9 || ((deger - enIyiDeger).abs() <= 1e-9 && kare < enIyiKare - 1e-9)) {
          enIyiDeger = deger;
          enIyiKare = kare;
          enIyi = List.of(sinir);
        }
        return;
      }
      for (var s = bas + 1; s <= dizi.length - (kalanParca - 1); s++) {
        if (yapistir && dizi[s].$2 == null) continue;
        sinir.add(s);
        dene(s, kalanParca - 1);
        sinir.removeLast();
      }
    }

    dene(0, n);
    if (enIyi == null) return yapistir ? _parcala(dizi, n, yapistir: false) : const [];
    final b = [0, ...enIyi!, dizi.length];
    return [for (var i = 0; i + 1 < b.length; i++) dizi.sublist(b[i], b[i + 1])];
  }
}

// ---------------------------------------------------------------- günlük rota

enum RotaAdim { yeniKonu, konuOgrenme, soruCozumu, yanlisAnalizi, tekrar, gunSonu }

/// Rotadaki bir iş. Kimlikler: 'konu:<k>', 'madde:<m>', 'konusoru', 'sinav:<n>:1|2' (sorular 1–30 | 31–60),
/// 'yanlis:<soru>', 'kartlar', 'ytekrar', 'gunsonu'.
class RotaIs {
  final String id;
  final RotaAdim adim;
  final double dakika; // tahmini toplam
  final double tamam; // 0..1
  final int adet; // soru ya da kart sayısı
  final int? gelinenGun; // telafi ise planlandığı gün (0..6)
  const RotaIs(this.id, this.adim, this.dakika, this.tamam, {this.adet = 1, this.gelinenGun});

  bool get bitti => tamam >= 1 - 1e-9;
  double get biten => dakika * tamam.clamp(0.0, 1.0);
  double get kalan => dakika - biten;
  RotaIs telafiOlarak(int gun) => RotaIs(id, adim, dakika, tamam, adet: adet, gelinenGun: gun);
}

enum ErtelemeNedeni {
  hedef, // günlük hedef aşıldı (pazara kalır)
  telafiPayi, // geciken iş bugünün telafi payına sığmadı (pazara kalır)
  pazarSiniri, // pazarın sınırını da aştı (zorlanmaz, listede görünür)
}

class Ertelenen {
  final RotaIs isi;
  final ErtelemeNedeni neden;
  const Ertelenen(this.isi, this.neden);
}

/// Planın serbest metinli haftalık görevi; plan ekranındaki kutuyla aynı anahtar.
class PlanGorevi {
  final int sira;
  final String metin;
  final bool yapildi;
  final String? ipucu;
  const PlanGorevi(this.sira, this.metin, this.yapildi, this.ipucu);
}

String planGorevAnahtari(PlanHafta h, int i) => 'pl:${h.no}:$i'; // plan_screen.dart ile aynı

/// Sınavın 60 sorusu cevaplandı mı (plan ekranıyla aynı ölçü).
bool sinavBitti(Store s, int n) => (s.sinav[n]?.where((a) => a >= 0).length ?? 0) >= 60;

List<PlanGorevi> planGorevleri(PlanHafta h, Store s) {
  final re = RegExp(r'Sınav (\d+)\s*[–-]\s*(\d+)');
  return [
    for (var i = 0; i < h.gorevler.length; i++)
      PlanGorevi(i, h.gorevler[i], s.visual[planGorevAnahtari(h, i)] == true, () {
        final m = re.firstMatch(h.gorevler[i]);
        if (m == null) return null;
        final a = int.parse(m.group(1)!), b = int.parse(m.group(2)!);
        final biten = [for (var n = a; n <= b; n++) if (sinavBitti(s, n)) n].length;
        return 'Biten sınav: $biten / ${b - a + 1}';
      }()),
  ];
}

void planGoreviIsaretle(Store s, PlanHafta h, int i, bool yapildi) {
  if (yapildi) {
    s.visual[planGorevAnahtari(h, i)] = true;
  } else {
    s.visual.remove(planGorevAnahtari(h, i));
  }
  s.save();
}

class GunlukRota {
  final PlanKonumu konum;
  final int bugun;
  final double hedef;
  final List<RotaIs> isler; // günün kendi işleri, adım sırasıyla
  final List<RotaIs> telafi; // bu haftanın geçmiş günlerinden bugüne alınanlar
  final List<Ertelenen> ertelenen; // silinmez, açıkça gösterilir
  final List<PlanGorevi> gorevler;
  final bool hafifletildi;
  const GunlukRota(this.konum, this.bugun, this.hedef, this.isler, this.telafi, this.ertelenen, this.gorevler, this.hafifletildi);

  List<RotaIs> get hepsi => [...telafi, ...isler];
  double get toplam => hepsi.fold(0.0, (a, i) => a + i.dakika);
  double get biten => hepsi.fold(0.0, (a, i) => a + i.biten);
  double get kalan => toplam - biten;

  /// Günün yüzdesi: iş sayısına değil tahmini dakikaya göre.
  double get yuzde => toplam <= 0 ? 1.0 : (biten / toplam).clamp(0.0, 1.0);
  bool get sinavGunu => konum.sinavGunu;
  bool get gorevGunu => konum.gun == 5;
  List<RotaIs> adimIsleri(RotaAdim a) => [for (final i in hepsi) if (i.adim == a) i];
}

/// Test sorusu kimliği ('t:<anahtar>') → konusu.
Map<String, String> testSoruKonulari(KonuAgaci agac, List<Question> testSorulari) => {
      for (var i = 0; i < testSorulari.length; i++)
        if (agac.testKonusu(i) != null) testSoruKimligi(testSorulari[i]): agac.testKonusu(i)!,
    };

bool _konuAcildi(Store s, String k) => s.gunluk.values.any((g) => g.konular.contains(k));

RotaIs _sinavYarisi(Store s, int n, int yari) {
  final a = s.sinav[n] ?? const <int>[];
  final bas = yari == 1 ? 0 : 30;
  var c = 0;
  for (var i = bas; i < bas + 30; i++) {
    if (i < a.length && a[i] >= 0) c++;
  }
  return RotaIs('sinav:$n:$yari', RotaAdim.soruCozumu, 30 * soruDakika, c / 30, adet: 30);
}

/// Günün planlı işleri: konu sayfaları, maddeler, sınav yarıları (telafiye taşınabilenler).
List<RotaIs> _planIsleri(GunlukPlan gp, GunPlani g, Store s, bool Function(String)? maddeVar) => [
      for (final k in g.konular) RotaIs('konu:$k', RotaAdim.yeniKonu, konuDakika, _konuAcildi(s, k) ? 1.0 : 0.0),
      for (final m in g.maddeler)
        if (maddeVar?.call(m) ?? true) RotaIs('madde:$m', RotaAdim.konuOgrenme, gp.maddeDakika(m), s.read.contains(m) ? 1.0 : 0.0),
      if (g.sinav != null) ...[_sinavYarisi(s, g.sinav!, 1), _sinavYarisi(s, g.sinav!, 2)],
    ];

/// Geciken iş bugün mü bitirildi (bitirildiyse bugünün emeği sayılır, rotada "bitti" görünür).
bool _bugunYapildi(RotaIs i, GunKaydi? k) {
  if (k == null) return false;
  final p = i.id.split(':');
  if (p[0] == 'madde') return k.maddeler.contains(i.id.substring(6));
  if (p[0] == 'konu') return k.konular.contains(i.id.substring(5));
  if (p[0] == 'sinav' && p.length == 3) {
    final bas = p[2] == '1' ? 0 : 30;
    return k.sinavCevap.keys.any((id) {
      final q = id.split(':');
      if (q.length != 3 || q[1] != p[1]) return false;
      final j = int.tryParse(q[2]) ?? -1;
      return j >= bas && j < bas + 30;
    });
  }
  return false;
}

RotaIs _konuSorusu(KonuAgaci agac, List<String> konular, GunKaydi? k, Map<String, String> testKonu, Set<String> haric, int adet) {
  var c = 0;
  for (final id in k?.soruCevap.keys ?? const <String>[]) {
    if (haric.contains(id)) continue;
    final kn = id.startsWith('t:') ? testKonu[id] : agac.soruKonusu(id);
    if (kn != null && konular.contains(kn)) c++;
  }
  return RotaIs('konusoru', RotaAdim.soruCozumu, adet * soruDakika, min(1.0, c / adet), adet: adet);
}

/// Günün rotası. Plandan önce ya da sonraysa null. [testSorulari] madde testi soruları (content.questions),
/// [maddeVar] silinmiş/eksik maddeleri ayıklamak için.
GunlukRota? gunlukRota(GunlukPlan gp, Store s, int bugun, {List<Question> testSorulari = const [], bool Function(String)? maddeVar}) {
  final k = gp.konum(bugun);
  if (k == null) return null;
  final hedef = s.gunlukHedef.toDouble();
  final gorevler = planGorevleri(k.hafta, s);
  if (k.sinavGunu) return GunlukRota(k, bugun, hedef, const [], const [], const [], gorevler, false);

  final bolum = gp.hafta(k.hafta);
  final kayit = s.gunluk[bugun];
  final testKonu = testSoruKonulari(gp.agac, testSorulari);
  final gunPlani = bolum.gunler[k.gun];
  final ertelenen = <Ertelenen>[];

  // 1–3: plandan gelen işler
  final plan = _planIsleri(gp, gunPlani, s, maddeVar);
  final isler = <RotaIs>[
    ...plan.where((i) => i.adim != RotaAdim.soruCozumu),
    if (gunPlani.soruKonulari.isNotEmpty) _konuSorusu(gp.agac, gunPlani.soruKonulari, kayit, testKonu, kayit?.tekrarEdilen ?? const <String>{}, konuSoruAdedi),
    ...plan.where((i) => i.adim == RotaAdim.soruCozumu),
  ];

  // 4: bugünün yanlışları (yeniden doğru çözülen listeden çıkar)
  final yanlislar = <String>[
    for (final e in kayit?.sinavCevap.entries ?? const <MapEntry<String, bool>>[]) if (!e.value) e.key,
    for (final e in kayit?.soruCevap.entries ?? const <MapEntry<String, bool>>[]) if (!e.value) e.key,
  ];
  bool bakildi(String id) {
    if (s.gunluk.values.any((g) => g.bakilan.contains(id))) return true;
    final p = id.split(':');
    return p.length == 3 && p[0] == 's' && s.sinavOgrenildi(int.tryParse(p[1]) ?? -1, int.tryParse(p[2]) ?? -1);
  }

  for (final id in yanlislar) {
    isler.add(RotaIs('yanlis:$id', RotaAdim.yanlisAnalizi, yanlisDakika, bakildi(id) ? 1.0 : 0.0));
  }

  // 5: zamanı gelen tekrar kartları ve yanlış tekrarları
  final kartBekleyen = s.cards.entries.where((e) => e.value.due <= bugun && (maddeVar?.call(e.key) ?? true)).length;
  final kartYapilan = kayit?.kart ?? 0;
  if (kartBekleyen + kartYapilan > 0) {
    final t = kartBekleyen + kartYapilan;
    isler.add(RotaIs('kartlar', RotaAdim.tekrar, t * kartDakika, kartYapilan / t, adet: t));
  }
  final ytYapilan = kayit?.tekrarEdilen.length ?? 0;
  final ytBekleyen = bugunTekrarSorulari(s, bugun, testSorulari: testSorulari).length;
  if (ytYapilan + ytBekleyen > 0) {
    final t = ytYapilan + ytBekleyen;
    isler.add(RotaIs('ytekrar', RotaAdim.tekrar, t * soruDakika, ytYapilan / t, adet: t));
  }

  // 6: gün sonu
  isler.add(RotaIs('gunsonu', RotaAdim.gunSonu, gunSonuDakika, kayit?.kapandi == true ? 1.0 : 0.0));

  // geciken işler: bu haftanın, günlük çalışmanın başladığı günden sonraki geçmiş günleri
  final baslangic = s.gunlukBaslangic ?? bugun;
  final aday = <RotaIs>[];
  final gorulen = {for (final i in isler) i.id}; // iki güne bölünen konu bir kez sayılır
  for (var d = 0; d < k.gun; d++) {
    if (k.haftaBasi + d < baslangic) continue;
    for (final i in _planIsleri(gp, bolum.gunler[d], s, maddeVar)) {
      if ((!i.bitti || _bugunYapildi(i, kayit)) && gorulen.add(i.id)) aday.add(i.telafiOlarak(d));
    }
  }
  int tur(RotaIs i) => i.id.startsWith('sinav:') ? 1 : 0; // maddeler sınavlardan önce (sonraki konuların ön koşulu)
  final sirali = [for (var i = 0; i < aday.length; i++) (i, aday[i])]
    ..sort((a, b) {
      final c = tur(a.$2).compareTo(tur(b.$2));
      if (c != 0) return c;
      final d = a.$2.gelinenGun!.compareTo(b.$2.gelinenGun!);
      return d != 0 ? d : a.$1.compareTo(b.$1);
    });
  final sinir = hedef * (k.gun == 6 ? 1.0 : telafiPayi);
  final telafi = <RotaIs>[];
  var kullanilan = 0.0;
  for (final (_, i) in sirali.where((x) => _bugunYapildi(x.$2, kayit))) {
    telafi.add(i); // bugün yapılan geciken iş her zaman sayılır
    kullanilan += i.dakika;
  }
  for (final (_, i) in sirali.where((x) => !_bugunYapildi(x.$2, kayit))) {
    if (kullanilan + i.kalan <= sinir + 1e-9) {
      telafi.add(i);
      kullanilan += i.kalan;
    } else {
      ertelenen.add(Ertelenen(i, k.gun == 6 ? ErtelemeNedeni.pazarSiniri : ErtelemeNedeni.telafiPayi));
    }
  }

  // günlük hedef aşıldıysa: önce konu soruları 5'e iner, sonra günün sınavının (başlanmamış) yarıları ertelenir
  double toplam() => [...telafi, ...isler].fold(0.0, (a, i) => a + i.dakika);
  var hafif = false;
  if (toplam() > hedef + 1e-9) {
    final ki = isler.indexWhere((i) => i.id == 'konusoru');
    if (ki >= 0) {
      isler[ki] = _konuSorusu(gp.agac, gunPlani.soruKonulari, kayit, testKonu, kayit?.tekrarEdilen ?? const <String>{}, hafifKonuSoruAdedi);
      hafif = true;
    }
    for (final yari in const [2, 1]) {
      if (toplam() <= hedef + 1e-9) break;
      final si = isler.indexWhere((i) => i.id.startsWith('sinav:') && i.id.endsWith(':$yari'));
      if (si >= 0 && isler[si].tamam == 0) {
        ertelenen.add(Ertelenen(isler.removeAt(si), ErtelemeNedeni.hedef));
        hafif = true;
      }
    }
  }
  return GunlukRota(k, bugun, hedef, isler, telafi, ertelenen, gorevler, hafif);
}

/// Haftanın bir gününün plan işlerinden (konu, madde, sınav) biten oranı; o gün plan işi yoksa null.
double? gunIlerlemesi(GunlukPlan gp, Store s, PlanHafta h, int gun, {bool Function(String)? maddeVar}) {
  final l = _planIsleri(gp, gp.hafta(h).gunler[gun], s, maddeVar);
  final t = l.fold(0.0, (a, i) => a + i.dakika);
  return t <= 0 ? null : l.fold(0.0, (a, i) => a + i.biten) / t;
}

/// Önceki haftalardan kalanlar (günlük rotaya karışmaz; haftalık görünümde gösterilir).
({List<String> maddeler, List<int> sinavlar}) oncekiHaftalardanKalan(GunlukPlan gp, Store s, int bugun) {
  final k = gp.konum(bugun);
  final maddeler = <String>[], sinavlar = <int>[];
  for (final h in gp.plan) {
    final b = gunNo(h.bas);
    if (k != null ? h.no >= k.hafta.no : b > bugun) continue;
    for (final m in gp.hafta(h).maddeler) {
      if (!s.read.contains(m) && !maddeler.contains(m)) maddeler.add(m);
    }
    for (final n in h.sinavlar) {
      if (!sinavBitti(s, n)) sinavlar.add(n);
    }
  }
  return (maddeler: maddeler, sinavlar: sinavlar);
}

// ---------------------------------------------------------------- konu soruları

/// Herhangi bir yerde cevaplanmış sorular ('s:<n>:<i>' ve madde testleri için 'q:<sıra>').
Set<String> cevaplananSorular(Store s, List<Question> testSorulari) {
  final out = <String>{};
  for (final e in s.sinav.entries) {
    for (var i = 0; i < e.value.length; i++) {
      if (e.value[i] >= 0) out.add('s:${e.key}:$i');
    }
  }
  out.addAll(s.konuCevap.keys);
  final test = <String>{for (final k in s.quizWrong.keys) 't:$k'};
  for (final g in s.gunluk.values) {
    out.addAll(g.sinavCevap.keys);
    for (final id in g.soruCevap.keys) {
      if (id.startsWith('t:')) {
        test.add(id);
      } else {
        out.add(id);
      }
    }
  }
  for (var i = 0; i < testSorulari.length; i++) {
    if (test.contains(testSoruKimligi(testSorulari[i]))) out.add('q:$i');
  }
  return out;
}

int _karistir(String s, int tohum) {
  var h = (tohum * 2654435761) & 0x3fffffff;
  for (final c in s.codeUnits) {
    h = (h * 31 + c) & 0x3fffffff;
  }
  return h;
}

int _sinavNo(String id) => int.tryParse(id.split(':')[1]) ?? 0;

/// Konulardan sırayla birer soru seçer. Önce madde testi soruları, sonra hazır sınav soruları (en az kullanılmış
/// sınavdan). Cevaplanmış sorular, 91–100. sınavlar, [haricSinavlar] ve sınır dolmuş sınavlar verilmez.
/// Aynı [tohum] ve aynı durum için hep aynı sonucu verir.
List<String> konuSorulariSec({
  required KonuAgaci agac,
  required List<String> konular,
  required int adet,
  required Set<String> cevaplanan,
  Set<int> haricSinavlar = const {},
  Map<int, int> sinavKullanimi = const {},
  int tohum = 0,
}) {
  final kullanim = Map.of(sinavKullanimi);
  final listeler = <List<String>>[];
  for (final k in konular) {
    final test = <String>[], sinav = <String>[];
    for (final id in agac.konuSorulari(k)) {
      if (cevaplanan.contains(id)) continue;
      if (id.startsWith('q:')) {
        test.add(id);
        continue;
      }
      final n = _sinavNo(id);
      if (n >= sakliSinavIlk || haricSinavlar.contains(n) || (kullanim[n] ?? 0) >= sinavBasinaKonuSorusu) continue;
      sinav.add(id);
    }
    test.sort((a, b) => _karistir(a, tohum).compareTo(_karistir(b, tohum)));
    sinav.sort((a, b) {
      final c = (kullanim[_sinavNo(a)] ?? 0).compareTo(kullanim[_sinavNo(b)] ?? 0);
      return c != 0 ? c : _karistir(a, tohum).compareTo(_karistir(b, tohum));
    });
    listeler.add([...test, ...sinav]);
  }
  final out = <String>[];
  final kume = <String>{}; // seçilenlerle aynı bilgiyi soranlar (aynı seçimde iki kez sorulmasın)
  final sira = List.filled(listeler.length, 0);
  var ilerledi = true;
  while (out.length < adet && ilerledi) {
    ilerledi = false;
    for (var k = 0; k < listeler.length && out.length < adet; k++) {
      while (sira[k] < listeler[k].length) {
        final id = listeler[k][sira[k]++];
        if (out.contains(id) || kume.contains(id)) continue;
        if (id.startsWith('s:')) {
          final n = _sinavNo(id);
          if ((kullanim[n] ?? 0) >= sinavBasinaKonuSorusu) continue;
          kullanim[n] = (kullanim[n] ?? 0) + 1;
        }
        out.add(id);
        kume.addAll(agac.ayniBilgi(id));
        ilerledi = true;
        break;
      }
    }
  }
  return out;
}

/// Konu sorusu olarak kullanılmayacak sınavlar (91–100 zaten hiç kullanılmaz): bu haftanın sınavları
/// (deneme olarak çözülecek) ve yarım bırakılmış sınavlar.
Set<int> konuSorusuHaricSinavlar(Store s, Iterable<int> buHafta) => {
      ...buHafta,
      for (final e in s.sinav.entries)
        if (e.value.any((a) => a >= 0) && !sinavBitti(s, e.key)) e.key,
    };

/// Bugünün konu soruları (önerilen): bu haftanın sınavları ve yarım bırakılmış sınavlar hariç.
List<String> gununKonuSorulari(GunlukPlan gp, Store s, int bugun, List<Question> testSorulari, {int adet = konuSoruAdedi}) {
  final k = gp.konum(bugun);
  if (k == null || k.sinavGunu) return const [];
  final konular = gp.hafta(k.hafta).gunler[k.gun].soruKonulari;
  if (konular.isEmpty) return const [];
  final kullanim = <int, int>{};
  for (final id in s.konuCevap.keys) {
    kullanim[_sinavNo(id)] = (kullanim[_sinavNo(id)] ?? 0) + 1;
  }
  return konuSorulariSec(
    agac: gp.agac,
    konular: konular,
    adet: adet,
    cevaplanan: cevaplananSorular(s, testSorulari),
    haricSinavlar: konuSorusuHaricSinavlar(s, k.hafta.sinavlar),
    sinavKullanimi: kullanim,
    tohum: bugun,
  );
}

// ---------------------------------------------------------------- yanlış tekrarı

/// Yanlış sorunun tekrarında önce aynı bilgiyi soran ikizi sorulur (ezberlenmiş şık değil bilgi ölçülsün).
/// Cevaplanmamış ve saklı olmayan ikiz yoksa sorunun kendisi.
String tekrarSorusu(String id, KonuAgaci agac, Set<String> cevaplanan, {Set<int> haricSinavlar = const {}}) {
  for (final x in agac.ayniBilgi(id)) {
    if (cevaplanan.contains(x)) continue;
    if (x.startsWith('s:')) {
      final n = _sinavNo(x);
      if (n >= sakliSinavIlk || haricSinavlar.contains(n)) continue;
    }
    return x;
  }
  return id;
}

/// Yanlış tekrarı kimliği bugünkü soru bankasında açılabilir mi? Metni sonradan değişen ya da kaldırılan madde testi
/// sorusunun eski 't:' kaydı açılamaz: silinmez, yalnızca rotada sayılmaz ve sorulmaz (yoksa adım hiç bitmezdi).
/// Soru listesi verilmezse hepsi açılabilir sayılır.
bool Function(String) tekrarAcilabilir(List<Question> testSorulari) {
  if (testSorulari.isEmpty) return (_) => true;
  final bankada = {for (final q in testSorulari) testSoruKimligi(q)};
  return (id) => !id.startsWith('t:') || bankada.contains(id);
}

/// Bugün tekrar edilecek yanlış sorular: zamanı gelmiş, döngüsü bitmemiş, bugün henüz tekrar edilmemiş, açılabilir;
/// en eski önce (aynı günde kayıt sırasıyla).
List<String> bugunTekrarSorulari(Store s, int bugun, {List<Question> testSorulari = const []}) {
  final yapilan = s.gunluk[bugun]?.tekrarEdilen ?? const <String>{};
  final acilir = tekrarAcilabilir(testSorulari);
  final l = <(int, int, String)>[];
  var sira = 0;
  for (final e in s.yanlisTekrar.entries) {
    if (!e.value.tamam && e.value.vade <= bugun && !yapilan.contains(e.key) && acilir(e.key)) l.add((e.value.vade, sira++, e.key));
  }
  l.sort((a, b) => a.$1 != b.$1 ? a.$1.compareTo(b.$1) : a.$2.compareTo(b.$2));
  return [for (final e in l) e.$3];
}

/// Soru hâlâ Yanlışlarım'da mı: hazır sınavda yanlış ya da boş bırakılmış ve "öğrendim" denmemiş; madde testi/deneme
/// sorusu yanlış listesinde.
bool halaYanlis(Store s, KonuAgaci agac, String id) {
  final p = id.split(':');
  if (p.length == 3 && p[0] == 's') {
    final n = int.tryParse(p[1]), i = int.tryParse(p[2]);
    final a = n == null ? null : s.sinav[n];
    if (a == null || i == null || i < 0 || i >= a.length || a[i] < 0) return false;
    final d = agac.sinavDogru(n!, i);
    return d != null && a[i] != d && !s.sinavOgrenildi(n, i);
  }
  return id.startsWith('t:') && s.quizWrong.containsKey(id.substring(2));
}

/// C aşamasından önce birikmiş yanlışlar, sırayla: hazır sınavlar (sınav sırasıyla, "öğrendim" denenler hariç),
/// sonra madde testi/deneme yanlışları ('t:' kimliğiyle; soru listesi verilirse yalnızca bugün bankada olanlar,
/// yani Yanlışlarım'da görünenler).
List<String> eskiYanlisKimlikleri(Store s, KonuAgaci agac, {List<Question> testSorulari = const []}) {
  final acilir = tekrarAcilabilir(testSorulari);
  final out = <String>[];
  final nolar = s.sinav.keys.toList()..sort();
  for (final n in nolar) {
    for (var i = 0; i < s.sinav[n]!.length; i++) {
      if (halaYanlis(s, agac, 's:$n:$i')) out.add('s:$n:$i');
    }
  }
  for (final k in s.quizWrong.keys) {
    if (acilir('t:$k')) out.add('t:$k');
  }
  return out;
}

/// Eski yanlışlardan sırada bekleyen (henüz tekrara girmemiş) soru sayısı.
int eskiSiradaBekleyen(Store s) => s.eskiKuyruk.length;

/// Tekrara alınmış ama henüz ilk kez sorulmamış eski yanlışlar (bugün ya da önceki günlerden kalan).
int eskiTekrarBekleyen(Store s) => s.yanlisTekrar.values.where((t) => t.eski && !t.tamam).length;

/// Eski yanlışları sıraya alır (bir kez) ve bugünün payını tekrara koyar; değişiklik varsa kaydeder.
/// Bir çalışma gününde (uygulamanın açıldığı gün) en fazla [eskiYanlisGunluk] eski yanlış ilk kez tekrara girer ve
/// tekrarda ilk kez sorulmayı bekleyen eski yanlış hiçbir zaman [eskiYanlisGunluk]'u geçmez: açılmayan günlerin payı
/// birikmez, sıradakiler sonraki çalışma günlerine kalır. Yeni yanlışlar ve planlı tekrarlar bu sınıra girmez.
/// Bugün tekrara giren eski yanlış sayısını döndürür.
int eskiYanlislariPlanla(Store s, KonuAgaci agac, int bugun, {List<Question> testSorulari = const []}) {
  var degisti = false;
  if (s.eskiYanlisDuzeni < 2) {
    _eskiSirayiKur(s, agac, testSorulari);
    degisti = true;
  }
  final once = s.eskiKuyruk.length;
  final alinan = _eskiGunlukPay(s, agac, bugun, testSorulari);
  if (degisti || s.eskiKuyruk.length != once) s.save();
  return alinan;
}

/// Bir kez: Yanlışlarım'daki eski yanlışlardan tekrar planı olmayanlar sırayla kuyruğa girer. v0.1.137–138 eski
/// yanlışları tek seferde ileri tarihlere yazmıştı; o planlardan henüz hiç sorulmamış olanlar (sıraları korunarak)
/// kuyruğa geri alınır. Sorulmuş olanların ve yeni yanlışların planlarına dokunulmaz.
void _eskiSirayiKur(Store s, KonuAgaci agac, List<Question> testSorulari) {
  final ids = eskiYanlisKimlikleri(s, agac, testSorulari: testSorulari);
  final kuyruk = <String>[];
  if (s.eskiYanlisDuzeni == 1) {
    final eski = ids.toSet();
    bool yeniYanlis(String id, int vade) {
      final k = s.gunluk[vade - yanlisAraliklari[0]];
      return k != null && (k.sinavCevap[id] == false || k.soruCevap[id] == false);
    }

    final donen = <(int, int, String)>[];
    var sira = 0;
    for (final e in s.yanlisTekrar.entries) {
      final t = e.value;
      if (t.basamak == 0 && !t.eski && eski.contains(e.key) && !yeniYanlis(e.key, t.vade)) donen.add((t.vade, sira, e.key));
      sira++;
    }
    donen.sort((a, b) => a.$1 != b.$1 ? a.$1.compareTo(b.$1) : a.$2.compareTo(b.$2));
    for (final (_, _, id) in donen) {
      s.yanlisTekrar.remove(id);
      kuyruk.add(id);
    }
  }
  final kuyrukta = {...s.eskiKuyruk, ...kuyruk};
  for (final id in ids) {
    if (!s.yanlisTekrar.containsKey(id) && kuyrukta.add(id)) kuyruk.add(id);
  }
  s.eskiKuyruk.addAll(kuyruk);
  s.eskiYanlisDuzeni = 2;
}

/// Bugünün payı: sıranın başından, bugün alınan ve sorulmayı bekleyen eski yanlışlarla birlikte en fazla
/// [eskiYanlisGunluk]. Sırada beklerken "öğrendim" denen, doğru çözülüp listeden çıkan ya da yeni bir yanlışla zaten
/// olağan tekrar planına girmiş soru sıradan çıkar (planı ve kaydı aynen kalır).
int _eskiGunlukPay(Store s, KonuAgaci agac, int bugun, List<Question> testSorulari) {
  final acilir = tekrarAcilabilir(testSorulari);
  var yer = min(eskiYanlisGunluk - eskiTekrarBekleyen(s), eskiYanlisGunluk - (s.gunluk[bugun]?.eskiAlinan.length ?? 0));
  var alinan = 0;
  while (yer > 0 && s.eskiKuyruk.isNotEmpty) {
    final id = s.eskiKuyruk.removeAt(0);
    final t = s.yanlisTekrar[id];
    if (t != null && !t.tamam) continue;
    if (!halaYanlis(s, agac, id) || !acilir(id)) continue;
    s.yanlisTekrar[id] = YanlisTekrar(0, bugun, eski: true);
    s.gunKaydi(bugun).eskiAlinan.add(id);
    yer--;
    alinan++;
  }
  return alinan;
}
