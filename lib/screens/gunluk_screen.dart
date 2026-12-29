// Akıllı günlük çalışma: ekranlar (B aşaması).
// - GunlukRotaKarti: Bugün sekmesinin en üstündeki kart (yüzde, tamamlanan/kalan süre, sıradaki adım, Devam et).
// - GunlukScreen: 6 adımlı günlük rota (Gün) ve haftalık görünüm (Hafta).
// - BugununYanlislariScreen: bugünün yanlışları, doğru cevap ve açıklamasıyla (yanlış analizi adımı).
// - GunSonuScreen: gün sonu değerlendirmesi ve kısa not.
// Hesap lib/gunluk.dart'ta; bu dosya yalnızca gösterir ve var olan ekranlara geçirir. Adımlar var olan
// kayıtlardan (okunan madde, sınav cevabı, kart, plan kutusu) kendiliğinden işaretlenir.
import 'dart:math';

import 'package:flutter/material.dart';

import '../app_state.dart';
import '../content.dart';
import '../gunluk.dart';
import '../konu.dart';
import '../plan.dart';
import '../reminder.dart';
import '../store.dart';
import 'cards_screen.dart';
import 'gunluk_ders_icerigi.dart';
import 'gunluk_ders_icerigi.dart';
import 'entry_screen.dart';
import 'konu_haritasi_screen.dart';
import 'sinavlar_screen.dart';
import 'yanlislar_screen.dart';

const _koyuYesil = Color(0xFF173F33);
const _krem = Color(0xFFF7F1E3);
const _altin = Color(0xFFC59A2E);
const _yesil = Color(0xFF2E7D4F);
const _mavi = Color(0xFF2F6FD0);
const _gri = Color(0xFF8C9399);
const _turuncu = Color(0xFFE07B00);
const _yazi = Color(0xFF1E2A26);
const _soluk = Color(0xFF5E6B66);

const gunAdlari = ['Pazartesi', 'Salı', 'Çarşamba', 'Perşembe', 'Cuma', 'Cumartesi', 'Pazar'];
const _kisaGun = ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'];
const _aylar = ['Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran', 'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık'];

const adimAdlari = {
  RotaAdim.yeniKonu: 'Yeni konu',
  RotaAdim.konuOgrenme: 'Konu öğrenme',
  RotaAdim.soruCozumu: 'Soru çözümü',
  RotaAdim.yanlisAnalizi: 'Yanlış analizi',
  RotaAdim.tekrar: 'Akıllı tekrar',
  RotaAdim.gunSonu: 'Gün sonu değerlendirmesi',
};
const _adimIkonlari = {
  RotaAdim.yeniKonu: Icons.explore_outlined,
  RotaAdim.konuOgrenme: Icons.menu_book_outlined,
  RotaAdim.soruCozumu: Icons.quiz_outlined,
  RotaAdim.yanlisAnalizi: Icons.fact_check_outlined,
  RotaAdim.tekrar: Icons.style_outlined,
  RotaAdim.gunSonu: Icons.nightlight_outlined,
};

/// Planı bir kez kurar (plan + konu ağacı + madde okuma süreleri). Yalnızca biten sonuç saklanır.
class GunlukVeri {
  static GunlukPlan? hazir;
  static Future<GunlukPlan> yukle() async {
    final h = hazir;
    if (h != null) return h;
    final plan = await PlanHafta.yukle();
    final agac = await KonuAgaci.yukle();
    return hazir ??= GunlukPlan(plan, agac, (m) => maddeDakikasi(content.entries[m]));
  }
}

GunlukRota? gunlukRotaHesapla(GunlukPlan gp, int gun) =>
    gunlukRota(gp, store, gun, testSorulari: content.questions, maddeVar: entryExists);

String sureYaz(double dk) {
  final d = dk.round();
  if (d < 60) return '$d dk';
  final s = d ~/ 60, m = d % 60;
  return m == 0 ? '$s sa' : '$s sa $m dk';
}

String _yuzde(double o) => '%${(o * 100).round()}';

String _tarihYaz(DateTime t) => '${t.day} ${_aylar[t.month - 1]}';

/// Ezber onayları visual alanında ayrı bir ad alanında tutulur.
/// Eski sürümlerin ez: anahtarı da eşzamanlı güncellenir; böylece yeni yedek
/// eski sürümde açıldığında ezber onayları görünür ve kaldırılan onay geri gelmez.
String ezberTakipAnahtari(int gun, String madde) => 'ezber:v1:$gun:$madde';

String _eskiEzberTakipAnahtari(int gun, String madde) => 'ez:$gun:$madde';

bool ezberTamamlandi(Store s, int gun, String madde) {
  final yeni = ezberTakipAnahtari(gun, madde);
  if (s.visual.containsKey(yeni)) return s.visual[yeni] == true;
  if (s.visual[_eskiEzberTakipAnahtari(gun, madde)] == true) {
    s.visual[yeni] = true;
    s.save();
    return true;
  }
  return false;
}

void ezberDurumunuKaydet(Store s, int gun, String madde, bool tamam) {
  // Yeni ve eski anahtarlar aynı değeri taşır; eski sürüm de aynı onayı görür.
  s.visual[ezberTakipAnahtari(gun, madde)] = tamam;
  s.visual[_eskiEzberTakipAnahtari(gun, madde)] = tamam;
  s.save();
}

/// Hafta içi o günün yeni maddeleri; cumartesi haftanın tüm maddeleri;
/// pazar ise hafta içinde henüz ezber onayı verilmemiş maddeler.
List<String> gununEzberHedefleri(GunlukPlan gp, GunlukRota r, Store s) {
  final bolum = gp.hafta(r.konum.hafta);
  final gun = r.konum.gun;
  if (gun < 5) return bolum.gunler[gun].maddeler;
  if (gun == 5) return bolum.maddeler;
  return [
    for (final m in bolum.maddeler)
      if (!List.generate(6, (d) => ezberTamamlandi(s, r.konum.haftaBasi + d, m)).any((x) => x)) m,
  ];
}

/// Rotadaki işin okunur adı.
String isBasligi(GunlukPlan gp, RotaIs i) {
  final p = i.id.split(':');
  if (p[0] == 'konu') return gp.agac.konu(i.id.substring(5))?.ad ?? i.id.substring(5);
  if (p[0] == 'madde') return store.resolve(content, i.id.substring(6))?.title ?? i.id.substring(6);
  if (p[0] == 'konusoru') return '${i.adet} konu sorusu';
  if (p[0] == 'sinav' && p.length == 3) return 'Sınav ${p[1]} · ${p[2] == '1' ? '1–30' : '31–60'}. sorular';
  if (p[0] == 'yanlis') return 'Yanlış soru';
  if (p[0] == 'kartlar') return '${i.adet} tekrar kartı';
  if (p[0] == 'ytekrar') return '${i.adet} yanlış sorusunun tekrarı';
  if (p[0] == 'gunsonu') return 'Gün sonu değerlendirmesi';
  return i.id;
}

/// Sıradaki iş: bitmemiş işler arasında adım sırasıyla ilki (aynı adımda geciken iş önce).
RotaIs? siradakiIs(GunlukRota r) {
  final h = r.hepsi;
  final l = [for (var i = 0; i < h.length; i++) if (!h[i].bitti) (i, h[i])];
  if (l.isEmpty) return null;
  l.sort((a, b) {
    final c = a.$2.adim.index.compareTo(b.$2.adim.index);
    if (c != 0) return c;
    final d = (a.$2.gelinenGun == null ? 1 : 0).compareTo(b.$2.gelinenGun == null ? 1 : 0);
    return d != 0 ? d : a.$1.compareTo(b.$1);
  });
  return l.first.$2;
}

/// Günün konu soruları: seçildiği gibi günlük kayıtta saklanır; hepsi cevaplanınca yenileri eklenir.
List<String> gununSecilenSorulari(GunlukPlan gp, int gun) {
  final k = store.gunKaydi(gun);
  final cevaplanan = cevaplananSorular(store, content.questions);
  final bekleyen = [for (final id in k.secilen) if (!cevaplanan.contains(id)) id];
  if (bekleyen.isNotEmpty) return bekleyen;
  final yeni = [for (final id in gununKonuSorulari(gp, store, gun, content.questions)) if (!k.secilen.contains(id)) id];
  if (yeni.isNotEmpty) {
    k.secilen.addAll(yeni);
    store.save();
  }
  return yeni;
}

/// Yanlış tekrarı kimliklerini konu testi ekranının anladığı kimliklere çevirir: hazır sınav 's:' aynen,
/// madde testi 't:<anahtar>' → 'q:<sıra>'. Cevap yine aynı tekrar kaydına işlenir (markQuiz 't:' kimliğiyle).
List<String> tekrarTestKimlikleri(List<String> ids) {
  final dizin = <String, int>{};
  for (var j = content.questions.length - 1; j >= 0; j--) {
    dizin[testSoruKimligi(content.questions[j])] = j;
  }
  final out = <String>[];
  for (final id in ids) {
    if (id.startsWith('s:')) {
      out.add(id);
    } else if (dizin[id] != null) {
      out.add('q:${dizin[id]}');
    }
  }
  return out;
}

/// Günlük rota açıldığında: başlangıç günü; eski yanlışlar sıraya alınır (bir kez) ve bugünün payı (en fazla 15)
/// tekrara girer.
void gunlukIlkAcilis(int gun) {
  store.gunlukBaslat(gun);
  // Plan zaten bellekteyse tekrarları aynı karede hesapla; değilse yükleme bitince ekranı yenile.
  // Aksi hâlde ilk çizimde eski yanlışlar görünmez ve ListenableBuilder yeni durumu hiç fark etmez.
  final hazir = GunlukVeri.hazir;
  if (hazir != null) {
    eskiYanlislariPlanla(store, hazir.agac, gun, testSorulari: content.questions);
    store.degisiklikBildir();
    return;
  }
  GunlukVeri.yukle().then((gp) {
    eskiYanlislariPlanla(store, gp.agac, gun, testSorulari: content.questions);
    store.degisiklikBildir();
  });
}

/// İşin ilgili ekranını açar; dönünce çağıran ekran yeniden hesaplar.
Future<void> rotaIsiniAc(BuildContext context, GunlukPlan gp, RotaIs i, int gun) async {
  final p = i.id.split(':');
  Widget? sayfa;
  var ad = 'gunluk-is';
  if (p[0] == 'konu') {
    final k = i.id.substring(5);
    sayfa = KonuScreen(id: k);
    ad = 'konu:$k';
  } else if (p[0] == 'madde') {
    final m = i.id.substring(6);
    if (!entryExists(m)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Bu madde bulunamadı.')));
      return;
    }
    sayfa = EntryScreen(id: m);
    ad = 'e:$m';
  } else if (p[0] == 'konusoru') {
    final ids = gununSecilenSorulari(gp, gun);
    if (ids.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Bu konularda çözülmemiş soru kalmadı.')));
      return;
    }
    sayfa = KonuTestScreen(baslik: 'Günün konu soruları', soruIdleri: ids);
    ad = 'gunluk-konu-sorulari';
  } else if (p[0] == 'sinav' && p.length == 3) {
    sayfa = SinavTestScreen(n: int.parse(p[1]));
    ad = 'sinav:${p[1]}';
  } else if (p[0] == 'yanlis') {
    sayfa = BugununYanlislariScreen(gun: gun);
    ad = 'gunluk-yanlislar';
  } else if (p[0] == 'kartlar') {
    sayfa = const CardsScreen();
    ad = 'kartlar';
  } else if (p[0] == 'ytekrar') {
    final ids = tekrarTestKimlikleri(bugunTekrarSorulari(store, gun, testSorulari: content.questions));
    if (ids.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Bugün tekrar edilecek yanlış soru kalmadı.')));
      return;
    }
    sayfa = KonuTestScreen(baslik: 'Yanlış tekrarı', soruIdleri: ids, konuAtlama: false);
    ad = 'gunluk-yanlis-tekrari';
  } else if (p[0] == 'gunsonu') {
    sayfa = GunSonuScreen(gun: gun);
    ad = 'gunsonu';
  }
  final hedef = sayfa;
  if (hedef == null) return;
  await Navigator.of(context).push(MaterialPageRoute(settings: RouteSettings(name: ad), builder: (_) => hedef));
}

Future<void> gunlukHedefSec(BuildContext context) async {
  const secenekler = [60, 90, 120, 150, 180, 240, 300];
  final v = await showDialog<int>(
    context: context,
    builder: (ctx) => SimpleDialog(
      title: const Text('Günlük çalışma hedefi'),
      children: [
        for (final s in secenekler)
          SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx, s),
            child: Row(children: [
              Icon(s == store.gunlukHedef ? Icons.radio_button_checked : Icons.radio_button_unchecked, color: _koyuYesil, size: 20),
              const SizedBox(width: 12),
              Expanded(child: Text(sureYaz(s.toDouble()))),
            ]),
          ),
        const Padding(
          padding: EdgeInsets.fromLTRB(24, 4, 24, 8),
          child: Text('Hedef aşılırsa önce konu soruları azalır, sonra günün sınavı pazara kalır. Hiçbir iş silinmez.', style: TextStyle(fontSize: 12.5)),
        ),
      ],
    ),
  );
  if (v != null) store.gunlukHedefKaydet(v);
}

// ---------------------------------------------------------------- ortak parçalar

class IlerlemeHalkasi extends StatelessWidget {
  final double oran;
  final double boyut;
  final double kalinlik;
  final Color renk;
  final Color iz;
  final Color yaziRengi;
  const IlerlemeHalkasi({super.key, required this.oran, this.boyut = 72, this.kalinlik = 8, this.renk = _altin, this.iz = const Color(0x33FFFFFF), this.yaziRengi = Colors.white});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '${_yuzde(oran)} tamamlandı',
      child: SizedBox.square(
        dimension: boyut,
        child: CustomPaint(
          painter: _HalkaBoyasi(oran.clamp(0.0, 1.0), renk, iz, kalinlik),
          child: Padding(
            padding: EdgeInsets.all(kalinlik + 6),
            child: Center(
              child: FittedBox(
                child: Text(_yuzde(oran), style: TextStyle(color: yaziRengi, fontWeight: FontWeight.w800, fontSize: boyut * 0.24)),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HalkaBoyasi extends CustomPainter {
  final double oran;
  final Color renk, iz;
  final double kalinlik;
  _HalkaBoyasi(this.oran, this.renk, this.iz, this.kalinlik);

  @override
  void paint(Canvas canvas, Size size) {
    final r = (Offset.zero & size).deflate(kalinlik / 2);
    final kalem = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = kalinlik
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(r, 0, 2 * pi, false, kalem..color = iz);
    if (oran > 0) canvas.drawArc(r, -pi / 2, 2 * pi * oran, false, kalem..color = renk);
  }

  @override
  bool shouldRepaint(_HalkaBoyasi o) => o.oran != oran || o.renk != renk || o.iz != iz || o.kalinlik != kalinlik;
}

enum _Durum { bekliyor, suruyor, tamam, yok }

_Durum _durum(List<RotaIs> l) {
  if (l.isEmpty) return _Durum.yok;
  if (l.every((i) => i.bitti)) return _Durum.tamam;
  if (l.any((i) => i.tamam > 0)) return _Durum.suruyor;
  return _Durum.bekliyor;
}

const _durumAdi = {_Durum.bekliyor: 'Bekliyor', _Durum.suruyor: 'Sürüyor', _Durum.tamam: 'Tamamlandı', _Durum.yok: 'Bugün yok'};
const _durumRengi = {_Durum.bekliyor: _gri, _Durum.suruyor: _mavi, _Durum.tamam: _yesil, _Durum.yok: _gri};

class _Etiket extends StatelessWidget {
  final IconData? ikon;
  final String metin;
  final Color renk;
  const _Etiket(this.metin, {this.ikon, this.renk = _soluk});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(color: renk.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (ikon != null) ...[Icon(ikon, size: 14, color: renk), const SizedBox(width: 4)],
        Flexible(child: Text(metin, style: TextStyle(color: renk, fontSize: 12.5, fontWeight: FontWeight.w700))),
      ]),
    );
  }
}

Widget _bolumBasligi(String s, {String? alt}) => Padding(
      padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(s, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: _koyuYesil)),
        if (alt != null) Text(alt, style: const TextStyle(fontSize: 12.5, color: _soluk)),
      ]),
    );

/// Beyaz kart: içindeki liste satırlarının dokunma efekti görünsün diye Material üzerinde.
class _Kart extends StatelessWidget {
  final Widget child;
  final Color? kenar;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  const _Kart({super.key, required this.child, this.kenar, this.padding, this.margin});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: margin ?? EdgeInsets.zero,
      child: Material(
        color: Colors.white,
        elevation: 1,
        shadowColor: const Color(0x33173F33),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: kenar ?? const Color(0x1A173F33), width: kenar == null ? 1 : 2),
        ),
        clipBehavior: Clip.antiAlias,
        child: padding == null ? child : Padding(padding: padding!, child: child),
      ),
    );
  }
}

BoxDecoration _kartSusu({Color? kenar}) => BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: kenar ?? const Color(0x1A173F33), width: kenar == null ? 1 : 2),
      boxShadow: const [BoxShadow(color: Color(0x0F173F33), blurRadius: 10, offset: Offset(0, 3))],
    );

// ---------------------------------------------------------------- Bugün sekmesi kartı

class GunlukRotaKarti extends StatefulWidget {
  final int? gun; // testler için; boşsa bugün
  const GunlukRotaKarti({super.key, this.gun});

  @override
  State<GunlukRotaKarti> createState() => _GunlukRotaKartiState();
}

class _GunlukRotaKartiState extends State<GunlukRotaKarti> {
  int get _gun => widget.gun ?? today();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) gunlukIlkAcilis(_gun); // öncesindeki günler geciken sayılmaz; eski yanlışlar tekrar planına
    });
  }

  @override
  Widget build(BuildContext context) {
    final gp = GunlukVeri.hazir;
    if (gp != null) return _kart(context, gp);
    return FutureBuilder<GunlukPlan>(
      future: GunlukVeri.yukle(),
      builder: (context, s) => s.hasData ? _kart(context, s.data!) : const SizedBox.shrink(),
    );
  }

  Future<void> _ac(Future<void> Function() f) async {
    await f();
    if (mounted) setState(() {});
  }

  Widget _kart(BuildContext context, GunlukPlan gp) {
    final r = gunlukRotaHesapla(gp, _gun);
    if (r == null) return const SizedBox.shrink();
    final sira = siradakiIs(r);
    final geciken = [for (final i in r.telafi) if (!i.bitti) i];
    final gecikenDk = geciken.fold(0.0, (a, i) => a + i.kalan);
    const beyaz = TextStyle(color: Colors.white);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        key: const ValueKey('gunluk-rota-karti'),
        color: _koyuYesil,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => _ac(() => Navigator.push(context, MaterialPageRoute(settings: const RouteSettings(name: 'gunluk'), builder: (_) => GunlukScreen(gun: widget.gun)))),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                IlerlemeHalkasi(oran: r.sinavGunu ? 1.0 : r.yuzde, boyut: 72),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('Bugünün rotası', style: TextStyle(color: _krem, fontSize: 18, fontWeight: FontWeight.w800)),
                    Text('${r.konum.hafta.no}. hafta · ${gunAdlari[r.konum.gun]}', style: const TextStyle(color: Color(0xC0F7F1E3), fontSize: 12.5)),
                    const SizedBox(height: 6),
                    if (r.sinavGunu)
                      const Text('Bugün sınav günü. Başarılar!', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700))
                    else
                      Text('${sureYaz(r.biten)} tamam · ${sureYaz(r.kalan)} kaldı', style: beyaz.copyWith(fontSize: 14, fontWeight: FontWeight.w600)),
                  ]),
                ),
              ]),
              if (!r.sinavGunu) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(color: const Color(0x1FF7F1E3), borderRadius: BorderRadius.circular(12)),
                  child: Row(children: [
                    Icon(sira == null ? Icons.check_circle : _adimIkonlari[sira.adim], color: _altin, size: 22),
                    const SizedBox(width: 10),
                    Expanded(
                      child: sira == null
                          ? const Text('Bugünün rotası tamamlandı.', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700))
                          : Text.rich(
                              TextSpan(children: [
                                const TextSpan(text: 'Sıradaki: ', style: TextStyle(color: Color(0xC0F7F1E3))),
                                TextSpan(text: adimAdlari[sira.adim], style: const TextStyle(fontWeight: FontWeight.w800)),
                                TextSpan(text: ' · ${isBasligi(gp, sira)}'),
                              ]),
                              style: beyaz.copyWith(fontSize: 14),
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                            ),
                    ),
                  ]),
                ),
                if (geciken.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text('${geciken.length} geciken iş · bugün ${sureYaz(gecikenDk)} telafi', style: const TextStyle(color: _altin, fontWeight: FontWeight.w700)),
                ],
                if (r.ertelenen.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text('${r.ertelenen.length} iş sonraya bırakıldı (rotada görünüyor)', style: const TextStyle(color: Color(0xC0F7F1E3), fontSize: 12.5)),
                  ),
              ],
              const SizedBox(height: 12),
              Wrap(spacing: 8, runSpacing: 8, children: [
                if (sira != null)
                  FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: _altin, foregroundColor: _koyuYesil),
                    onPressed: () => _ac(() => rotaIsiniAc(context, gp, sira, _gun)),
                    icon: const Icon(Icons.play_arrow),
                    label: const Text('Devam et', style: TextStyle(fontWeight: FontWeight.w800)),
                  ),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(foregroundColor: _krem, side: const BorderSide(color: Color(0x80F7F1E3))),
                  onPressed: () => _ac(() => Navigator.push(context, MaterialPageRoute(settings: const RouteSettings(name: 'gunluk'), builder: (_) => GunlukScreen(gun: widget.gun)))),
                  icon: const Icon(Icons.route),
                  label: const Text('Rotayı aç'),
                ),
              ]),
            ]),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- günlük rota ekranı

class GunlukScreen extends StatefulWidget {
  final int? gun; // testler için; boşsa bugün
  const GunlukScreen({super.key, this.gun});

  @override
  State<GunlukScreen> createState() => _GunlukScreenState();
}

class _GunlukScreenState extends State<GunlukScreen> {
  bool _hafta = false;
  int? _seciliGun;
  int get _gun => _seciliGun ?? widget.gun ?? today();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) gunlukIlkAcilis(_gun);
    });
  }

  Future<void> _ac(GunlukPlan gp, RotaIs i) async {
    await rotaIsiniAc(context, gp, i, _gun);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: ThemeData(useMaterial3: true, colorScheme: ColorScheme.fromSeed(seedColor: _koyuYesil)),
      child: Scaffold(
        backgroundColor: _krem,
        appBar: AppBar(
          backgroundColor: _koyuYesil,
          foregroundColor: Colors.white,
          title: const Text('Günlük rota'),
          actions: [
            IconButton(tooltip: 'Günlük hedef', icon: const Icon(Icons.tune), onPressed: () => gunlukHedefSec(context)),
          ],
        ),
        body: ListenableBuilder(
          listenable: store,
          builder: (context, _) {
            final gp = GunlukVeri.hazir;
            if (gp != null) return _govde(context, gp);
            return FutureBuilder<GunlukPlan>(
              future: GunlukVeri.yukle(),
              builder: (context, s) => s.hasData ? _govde(context, s.data!) : const Center(child: CircularProgressIndicator()),
            );
          },
        ),
      ),
    );
  }

  Widget _govde(BuildContext context, GunlukPlan gp) {
    final r = gunlukRotaHesapla(gp, _gun);
    if (r == null) {
      return ListView(
        key: const PageStorageKey('gunluk-rota'),
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 32),
        children: [
          _tumGunlerKarti(gp, ilkAcilis: true),
          const SizedBox(height: 12),
          _not(Icons.calendar_month_outlined, 'Seçili tarih 17 haftalık MBSTS planının dışında. Yukarıdaki programdan 1–119. günlerden birini seçerek o günün bütün derslerini açabilirsin.'),
        ],
      );
    }
    return ListView(
      key: const PageStorageKey('gunluk-rota'),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 32),
      children: [
        _tumGunlerKarti(gp),
        const SizedBox(height: 12),
        Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: false, label: Text('Gün')),
                ButtonSegment(value: true, label: Text('Hafta')),
              ],
              selected: {_hafta},
              showSelectedIcon: false,
              onSelectionChanged: (s) => setState(() => _hafta = s.first),
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (_hafta) ..._haftaGorunumu(context, gp, r) else ..._gunGorunumu(context, gp, r),
      ],
    );
  }

  Widget _tumGunlerKarti(GunlukPlan gp, {bool ilkAcilis = false}) {
    return _Kart(
      padding: EdgeInsets.zero,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          key: const PageStorageKey('mbsts-butun-calisma-gunleri'),
          initiallyExpanded: ilkAcilis,
          leading: const Icon(Icons.calendar_month_outlined, color: _koyuYesil),
          title: const Text('Bütün çalışma günleri', style: TextStyle(color: _yazi, fontWeight: FontWeight.w900)),
          subtitle: Text('${gp.plan.length} hafta · ${gp.plan.length * 7} günlük program', style: const TextStyle(color: _soluk, fontSize: 12)),
          children: [
            for (final h in gp.plan)
              ExpansionTile(
                key: PageStorageKey('mbsts-gun-hafta-${h.no}'),
                initiallyExpanded: false,
                tilePadding: const EdgeInsets.symmetric(horizontal: 14),
                title: Text('${h.no}. Hafta', style: const TextStyle(color: _yazi, fontWeight: FontWeight.w800)),
                subtitle: Text(h.baslik, style: const TextStyle(color: _soluk, fontSize: 11.5)),
                children: [
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                    itemCount: 7,
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, mainAxisSpacing: 8, crossAxisSpacing: 8, childAspectRatio: 2.15),
                    itemBuilder: (context, i) {
                      final tarih = h.bas.add(Duration(days: i));
                      final gunId = gunNo(tarih);
                      final secili = gunId == _gun;
                      final gunSira = (h.no - 1) * 7 + i + 1;
                      final oran = gunIlerlemesi(gp, store, h, i, maddeVar: entryExists) ?? 0.0;
                      final tamam = oran >= 1;
                      final renk = secili ? _koyuYesil : (tamam ? _yesil : _soluk);
                      return OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          backgroundColor: secili ? _koyuYesil : (tamam ? const Color(0xFFE8F1EA) : Colors.white),
                          foregroundColor: secili ? Colors.white : _yazi,
                          side: BorderSide(color: secili ? _koyuYesil : (tamam ? _yesil : const Color(0xFFD8DED9))),
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
                        ),
                        onPressed: () => setState(() { _seciliGun = gunId; _hafta = false; }),
                        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                          Text('$gunSira. Gün', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13)),
                          const SizedBox(height: 2),
                          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                            Icon(tamam ? Icons.check_circle : Icons.circle_outlined, size: 11, color: secili ? Colors.white : renk),
                            const SizedBox(width: 3),
                            Text('${(oran * 100).round()}%', style: TextStyle(fontSize: 10, color: secili ? Colors.white : renk)),
                          ]),
                        ]),
                      );
                    },
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  // ------------------------------------------------ Gün

  List<Widget> _gunGorunumu(BuildContext context, GunlukPlan gp, GunlukRota r) {
    final tarih = gunTarihi(_gun);
    final kalanGun = daysToExam(tarih);
    final geciken = [for (final i in r.telafi) i];
    return [
      Container(
        key: const ValueKey('gunluk-ozet'),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [_koyuYesil, Color(0xFF24584A)], begin: Alignment.topLeft, end: Alignment.bottomRight),
          borderRadius: BorderRadius.circular(22),
        ),
        child: Row(children: [
          IlerlemeHalkasi(oran: r.sinavGunu ? 1.0 : r.yuzde, boyut: 104, kalinlik: 10),
          const SizedBox(width: 16),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${_tarihYaz(tarih)} ${gunAdlari[r.konum.gun]}', style: const TextStyle(color: _krem, fontSize: 17, fontWeight: FontWeight.w800)),
              Text('${r.konum.hafta.no}. hafta · ${r.konum.hafta.baslik}', style: const TextStyle(color: Color(0xC0F7F1E3), fontSize: 12.5), maxLines: 2, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 8),
              if (r.sinavGunu)
                const Text('Bugün sınav günü. Başarılar!', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700))
              else ...[
                Text('Tamamlanan: ${sureYaz(r.biten)}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                Text('Kalan: ${sureYaz(r.kalan)}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                Text('Hedef: ${sureYaz(r.hedef)}${kalanGun > 0 ? ' · sınava $kalanGun gün' : ''}', style: const TextStyle(color: Color(0xC0F7F1E3), fontSize: 12.5)),
              ],
            ]),
          ),
        ]),
      ),
      if (r.hafifletildi)
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: _not(Icons.info_outline, 'Rota günlük hedefi aştığı için hafifletildi: konu soruları azaldı, bazı işler sonraya bırakıldı. Hiçbiri silinmedi; aşağıda duruyor.'),
        ),
      if (r.sinavGunu)
        Padding(padding: const EdgeInsets.only(top: 14), child: _not(Icons.flag, 'Bugün yeni iş yok. Sakin ol, erken uyu, kimliğini ve sınav giriş belgeni unutma.'))
      else ...[
        if (geciken.isNotEmpty) ...[
          _bolumBasligi('Geciken işler (telafi)', alt: 'Bu haftanın önceki günlerinden, bugünün telafi payına sığanlar'),
          _Kart(
            key: const ValueKey('gunluk-telafi'),
            padding: const EdgeInsets.symmetric(vertical: 6),
            kenar: _altin,
            child: Column(children: [for (final i in geciken) _isSatiri(gp, i, alt: '${gunAdlari[i.gelinenGun!]} gününden')]),
          ),
        ],
        _bolumBasligi('Günün çalışma alanı', alt: 'Konu anlatımları, özetler ve tamamlandı işaretleri aynı ekranda'),
        GunlukDersIcerigi(plan: gp, rota: r),
        const SizedBox(height: 12),
        _bolumBasligi('Ezber kontrol listem', alt: 'Bir maddeyi gerçekten ezberlediğinde kendin onayla. Okuma kaydıyla karıştırılmaz.'),
        _ezberTakipKarti(gp, r),
        const SizedBox(height: 10),
        _bolumBasligi('Soru, yanlış ve tekrar araçları', alt: 'Konu anlatımlarından sonra soru çözümü ve tekrar kayıtlarını buradan sürdür'),
        for (final a in RotaAdim.values) _adimKarti(context, gp, r, a),
        if (r.gorevGunu && r.gorevler.isNotEmpty) ...[
          _bolumBasligi('Haftanın plan görevleri', alt: 'Plan ekranındaki kutularla aynı'),
          _gorevKarti(r),
        ],
        if (r.ertelenen.isNotEmpty) ...[
          _bolumBasligi('Sonraya bırakılanlar', alt: 'Silinmedi; uygun gün yeniden gelir'),
          _ertelenenKarti(gp, r),
        ],
      ],
    ];
  }


  Widget _ezberTakipKarti(GunlukPlan gp, GunlukRota r) {
    final hedefler = gununEzberHedefleri(gp, r, store).where(entryExists).toList();
    final tamam = hedefler.where((m) => ezberTamamlandi(store, r.bugun, m)).length;
    final oran = hedefler.isEmpty ? 0.0 : tamam / hedefler.length;
    return _Kart(
      key: const ValueKey('gunluk-ezber-karti'),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
      kenar: _altin,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          const Icon(Icons.psychology_alt_outlined, color: _koyuYesil, size: 21),
          const SizedBox(width: 8),
          const Expanded(child: Text('Bugünün ezber hedefleri', style: TextStyle(fontWeight: FontWeight.w800, color: _yazi, fontSize: 15))),
          Text('$tamam/${hedefler.length}', style: const TextStyle(fontWeight: FontWeight.w900, color: _koyuYesil)),
        ]),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(value: hedefler.isEmpty ? 0 : oran, minHeight: 7, color: _yesil, backgroundColor: const Color(0x1A173F33)),
        ),
        if (hedefler.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Text('Bugün için yeni ezber maddesi yok. Haftalık tekrar hedeflerini kontrol edebilirsin.', style: TextStyle(color: _soluk, fontSize: 13)),
          )
        else ...[
          const SizedBox(height: 5),
          for (final id in hedefler)
            if (store.resolve(content, id) case final e?)
              CheckboxListTile(
                key: ValueKey('ezber-$id'),
                dense: true,
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                activeColor: _yesil,
                value: ezberTamamlandi(store, r.bugun, id),
                title: Text(e.title, style: const TextStyle(fontSize: 13.5, color: _yazi, fontWeight: FontWeight.w600)),
                subtitle: Text(
                  ezberTamamlandi(store, r.bugun, id)
                      ? 'Ezberlendi olarak onaylandı'
                      : (store.read.contains(id) ? 'Okundu · şimdi ezberini kontrol et' : 'Önce maddeyi oku, sonra kendini dene'),
                  style: const TextStyle(fontSize: 11.5, color: _soluk),
                ),
                secondary: IconButton(
                  tooltip: 'Maddeyi aç',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.open_in_new, size: 19),
                  onPressed: () => openEntry(context, id),
                ),
                onChanged: (v) {
                  ezberDurumunuKaydet(store, r.bugun, id, v == true);
                  setState(() {});
                },
              ),
        ],
      ]),
    );
  }

  Widget _not(IconData ikon, String s) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: _altin.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(14)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(ikon, color: _koyuYesil, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text(s, style: const TextStyle(color: _yazi, fontSize: 13.5))),
        ]),
      );

  String _adimAciklamasi(GunlukPlan gp, GunlukRota r, RotaAdim a, List<RotaIs> l) {
    final gun = r.konum.gun;
    switch (a) {
      case RotaAdim.yeniKonu:
        if (l.isEmpty) return gun == 5 ? 'Bugün yeni konu yok; haftanın konularından soru çöz.' : 'Bugün yeni konu yok.';
        return '${[for (final i in l) isBasligi(gp, i)].join(' · ')}. Konunun haritadaki yerine ve ön koşullarına bak.';
      case RotaAdim.konuOgrenme:
        if (l.isEmpty) return 'Bugün okunacak yeni madde yok.';
        return '${l.length} maddeyi oku. Okuduğun madde kendiliğinden işaretlenir.';
      case RotaAdim.soruCozumu:
        {
          if (l.isEmpty) return 'Bugün soru çözümü yok.';
          final parca = <String>[for (final i in l) if (i.id == 'konusoru') '${i.adet} konu sorusu'];
          final sinavlar = <String>{for (final i in l) if (i.id.startsWith('sinav:')) i.id.split(':')[1]};
          parca.addAll([for (final n in sinavlar) 'Sınav $n']);
          return '${parca.join(' + ')}.';
        }
      case RotaAdim.yanlisAnalizi:
        if (l.isEmpty) return 'Bugün henüz yanlış yok. Soru çözdükçe yanlışların burada toplanır.';
        return '${l.length} yanlışın doğru cevabına ve açıklamasına bak.';
      case RotaAdim.tekrar:
        {
          final sirada = eskiSiradaBekleyen(store);
          final siraNotu = sirada == 0 ? '' : ' Sırada $sirada eski yanlış bekliyor; her çalışma gününde en fazla $eskiYanlisGunluk tanesi tekrara girer.';
          if (l.isEmpty) return 'Bugün bekleyen tekrar yok.$siraNotu';
          final yt = l.where((i) => i.id == 'ytekrar');
          final bugunkuler = bugunTekrarSorulari(store, _gun, testSorulari: content.questions);
          final eskiBugun = bugunkuler.where((id) => store.yanlisTekrar[id]?.eski ?? false).length;
          final sorular = tekrarTestKimlikleri(bugunkuler.take(30).toList());
          final konular = <String>{
            for (final id in sorular)
              if (gp.agac.soruKonusu(id) case final k?) gp.agac.konu(k)?.ad ?? k,
          };
          final ek = yt.isEmpty
              ? ''
              : ' Yanlış sorular 1 gün sonra, yine yanlışsa 3 ve 7 gün sonra sorulur; doğru cevap döngüyü bitirir.${konular.isEmpty ? '' : ' Konular: ${konular.take(4).join(', ')}${konular.length > 4 ? '…' : ''}.'}';
          final eskiNotu = eskiBugun == 0 ? '' : ' Bunların $eskiBugun tanesi eski yanlış.';
          return '${[for (final i in l) isBasligi(gp, i)].join(' · ')}.$eskiNotu$ek$siraNotu';
        }
      case RotaAdim.gunSonu:
        return 'Bugünün özeti, yarına kalanlar ve kısa bir not.';
    }
  }

  Widget _adimKarti(BuildContext context, GunlukPlan gp, GunlukRota r, RotaAdim a) {
    final l = r.isler.where((i) => i.adim == a).toList();
    final d = _durum(l);
    final dk = l.fold(0.0, (x, i) => x + i.dakika);
    final ilk = l.where((i) => !i.bitti).firstOrNullIs;
    final satirli = a == RotaAdim.yeniKonu || a == RotaAdim.konuOgrenme || a == RotaAdim.soruCozumu || a == RotaAdim.tekrar;
    final renk = _durumRengi[d]!;
    return _Kart(
      key: ValueKey('adim-${a.index + 1}'),
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
      kenar: d == _Durum.suruyor ? _mavi : null,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: renk.withValues(alpha: d == _Durum.tamam ? 1 : 0.16),
            child: d == _Durum.tamam
                ? const Icon(Icons.check, color: Colors.white, size: 20)
                : Text('${a.index + 1}', style: TextStyle(color: renk == _gri ? _yazi : renk, fontWeight: FontWeight.w800)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Icon(_adimIkonlari[a], size: 18, color: _koyuYesil),
                const SizedBox(width: 6),
                Expanded(child: Text(adimAdlari[a]!, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: _yazi))),
              ]),
              const SizedBox(height: 3),
              Text(_adimAciklamasi(gp, r, a, l), style: const TextStyle(fontSize: 13, color: _soluk, height: 1.3)),
            ]),
          ),
        ]),
        const SizedBox(height: 10),
        Wrap(spacing: 8, runSpacing: 6, children: [
          if (l.isNotEmpty) _Etiket('~${sureYaz(dk)}', ikon: Icons.schedule),
          _Etiket(_durumAdi[d]!, renk: renk),
        ]),
        if (satirli && l.isNotEmpty) ...[
          const SizedBox(height: 6),
          for (final i in l.take(8)) _isSatiri(gp, i),
          if (l.length > 8) Padding(padding: const EdgeInsets.only(left: 8), child: Text('+${l.length - 8} iş daha', style: const TextStyle(color: _soluk, fontSize: 12.5))),
        ],
        if (l.isNotEmpty)
          Align(
            alignment: Alignment.centerRight,
            child: ilk == null
                ? TextButton.icon(onPressed: () => _ac(gp, l.first), icon: const Icon(Icons.open_in_new, size: 18), label: const Text('Yeniden aç'))
                : FilledButton.tonalIcon(
                    onPressed: () => _ac(gp, ilk),
                    icon: const Icon(Icons.arrow_forward, size: 18),
                    label: Text(d == _Durum.suruyor ? 'Devam et' : 'Başla'),
                  ),
          ),
      ]),
    );
  }

  Widget _isSatiri(GunlukPlan gp, RotaIs i, {String? alt}) {
    final ikon = i.bitti ? Icons.check_circle : (i.tamam > 0 ? Icons.timelapse : Icons.radio_button_unchecked);
    final renk = i.bitti ? _yesil : (i.tamam > 0 ? _mavi : _gri);
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () => _ac(gp, i),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
        child: Row(children: [
          Icon(ikon, color: renk, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(isBasligi(gp, i), maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: _yazi, fontSize: 14, decoration: i.bitti ? TextDecoration.lineThrough : null)),
              if (alt != null) Text(alt, style: const TextStyle(color: _soluk, fontSize: 12)),
            ]),
          ),
          const SizedBox(width: 8),
          Text(i.bitti ? 'bitti' : sureYaz(i.kalan), style: const TextStyle(color: _soluk, fontSize: 12.5)),
        ]),
      ),
    );
  }

  Widget _gorevKarti(GunlukRota r) => _Kart(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(children: [
          for (final g in r.gorevler)
            CheckboxListTile(
              dense: true,
              value: g.yapildi,
              activeColor: _yesil,
              title: Text(g.metin, style: const TextStyle(fontSize: 14, color: _yazi)),
              subtitle: g.ipucu == null ? null : Text(g.ipucu!, style: const TextStyle(color: _soluk)),
              onChanged: (v) => setState(() => planGoreviIsaretle(store, r.konum.hafta, g.sira, v == true)),
            ),
        ]),
      );

  Widget _ertelenenKarti(GunlukPlan gp, GunlukRota r) {
    String neden(ErtelemeNedeni n) => switch (n) {
          ErtelemeNedeni.hedef => 'Günlük hedef aşıldı · pazara kaldı',
          ErtelemeNedeni.telafiPayi => 'Telafi payına sığmadı · pazara kaldı',
          ErtelemeNedeni.pazarSiniri => 'Bu haftaya sığmadı · listede duruyor',
        };
    return _Kart(
      key: const ValueKey('gunluk-ertelenen'),
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(children: [
        for (final e in r.ertelenen)
          _isSatiri(gp, e.isi, alt: '${e.isi.gelinenGun != null ? '${gunAdlari[e.isi.gelinenGun!]} gününden · ' : ''}${neden(e.neden)}'),
      ]),
    );
  }

  // ------------------------------------------------ Hafta

  List<Widget> _haftaGorunumu(BuildContext context, GunlukPlan gp, GunlukRota r) {
    final h = r.konum.hafta;
    final b = gp.hafta(h);
    final bas = gunTarihi(r.konum.haftaBasi), son = gunTarihi(r.konum.haftaBasi + 6);
    final kalan = oncekiHaftalardanKalan(gp, store, _gun);
    final geciken = [for (final i in r.telafi) if (!i.bitti) i];
    final ilerlemeler = [for (var g = 0; g < 7; g++) gunIlerlemesi(gp, store, h, g, maddeVar: entryExists)].whereType<double>().toList();
    final tamamlananGun = ilerlemeler.where((x) => x >= 1).length;
    final haftaOrani = ilerlemeler.isEmpty ? 0.0 : ilerlemeler.reduce((a, b) => a + b) / ilerlemeler.length;
    return [
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: _koyuYesil, borderRadius: BorderRadius.circular(18)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${h.no}. hafta · ${_tarihYaz(bas)} – ${_tarihYaz(son)}', style: const TextStyle(color: _krem, fontWeight: FontWeight.w800, fontSize: 16)),
          const SizedBox(height: 2),
          Text(h.baslik, style: const TextStyle(color: Color(0xCCF7F1E3), fontSize: 13)),
        ]),
      ),
      const SizedBox(height: 10),
      _Kart(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Icon(Icons.insights_outlined, color: _koyuYesil),
            const SizedBox(width: 8),
            const Expanded(child: Text('Haftalık ilerleme', style: TextStyle(fontWeight: FontWeight.w800, color: _yazi))),
            Text(_yuzde(haftaOrani), style: const TextStyle(fontWeight: FontWeight.w900, color: _koyuYesil)),
          ]),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(value: haftaOrani, minHeight: 9, color: _yesil, backgroundColor: const Color(0x1A173F33)),
          ),
          const SizedBox(height: 8),
          Text('$tamamlananGun/${ilerlemeler.length} takip edilen gün tamamlandı · ' + b.konular.length.toString() + ' konu · ' + b.maddeler.length.toString() + ' okunacak madde', style: const TextStyle(color: _soluk, fontSize: 12.5)),
          const SizedBox(height: 4),
          const Text('Bir güne dokunarak o günün görevlerine geçebilirsin.', style: TextStyle(color: _soluk, fontSize: 12)),
        ]),
      ),
      const SizedBox(height: 10),
      for (var g = 0; g < 7; g++) _gunSatiri(gp, b, g, r),
      _bolumBasligi('Haftanın sınavları'),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final n in h.sinavlar) _sinavCipi(n),
      ]),
      if (r.gorevler.isNotEmpty) ...[
        _bolumBasligi('Plan görevleri', alt: 'Plan ekranındaki kutularla aynı'),
        _gorevKarti(r),
      ],
      _bolumBasligi('Geciken işler'),
      if (geciken.isEmpty && r.ertelenen.isEmpty)
        _not(Icons.check_circle_outline, 'Bu hafta geciken iş yok.')
      else ...[
        if (geciken.isNotEmpty)
          _Kart(
            padding: const EdgeInsets.symmetric(vertical: 6),
            kenar: _altin,
            child: Column(children: [for (final i in geciken) _isSatiri(gp, i, alt: '${gunAdlari[i.gelinenGun!]} gününden · bugün telafide')]),
          ),
        if (r.ertelenen.isNotEmpty) ...[const SizedBox(height: 8), _ertelenenKarti(gp, r)],
      ],
      _bolumBasligi('Önceki haftalardan kalan', alt: 'Günlük rotaya karışmaz; istediğin zaman buradan aç'),
      if (kalan.maddeler.isEmpty && kalan.sinavlar.isEmpty)
        _not(Icons.check_circle_outline, 'Önceki haftalardan kalan iş yok.')
      else
        _Kart(
          key: const ValueKey('gunluk-onceki'),
          child: Theme(
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              title: Text('${kalan.maddeler.length} madde okunmadı · ${kalan.sinavlar.length} sınav bitmedi', style: const TextStyle(fontWeight: FontWeight.w700, color: _yazi, fontSize: 14.5)),
              childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              children: [
                if (kalan.sinavlar.isNotEmpty) Wrap(spacing: 8, runSpacing: 8, children: [for (final n in kalan.sinavlar) _sinavCipi(n)]),
                const SizedBox(height: 6),
                for (final m in kalan.maddeler.take(40))
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.menu_book_outlined, size: 20, color: _soluk),
                    title: Text(store.resolve(content, m)?.title ?? m, style: const TextStyle(color: _yazi)),
                    onTap: () => _ac(gp, RotaIs('madde:$m', RotaAdim.konuOgrenme, 0, 0)),
                  ),
                if (kalan.maddeler.length > 40) Text('+${kalan.maddeler.length - 40} madde daha', style: const TextStyle(color: _soluk)),
              ],
            ),
          ),
        ),
    ];
  }

  Widget _gunSatiri(GunlukPlan gp, HaftaBolumu b, int g, GunlukRota r) {
    final p = b.gunler[g];
    final bugun = g == r.konum.gun;
    final oran = gunIlerlemesi(gp, store, b.hafta, g, maddeVar: entryExists);
    final sonHafta = identical(b.hafta, gp.plan.last);
    final konu = g < 5
        ? (p.konular.isEmpty ? (p.sinav != null ? 'Deneme günü' : 'Tekrar günü') : [for (final k in p.konular) gp.agac.konu(k)?.ad ?? k].join(' · '))
        : g == 5
            ? (p.soruKonulari.isEmpty ? (p.sinav != null ? 'Deneme günü' : 'Tekrar günü') : 'Haftanın tekrarı: konulardan karışık soru')
            : (sonHafta ? 'Sınav günü' : 'Telafi ve haftalık değerlendirme');
    final renk = oran == null ? _gri : (oran >= 1 ? _yesil : (oran > 0 ? _mavi : _gri));
    return _Kart(
      key: ValueKey('hafta-gun-$g'),
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      kenar: bugun ? _altin : null,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => setState(() {
          _seciliGun = gunNo(gunTarihi(r.konum.haftaBasi + g));
          _hafta = false;
        }),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(
            child: Text(
              '${gunAdlari[g]}, ${_tarihYaz(gunTarihi(r.konum.haftaBasi + g))}${bugun ? ' · bugün' : ''}',
              style: TextStyle(fontWeight: FontWeight.w800, color: bugun ? _koyuYesil : _yazi, fontSize: 14.5),
            ),
          ),
          if (p.sinav != null) ...[Flexible(child: _Etiket('Sınav ${p.sinav}', renk: _koyuYesil)), const SizedBox(width: 6)],
          Text(oran == null ? '—' : _yuzde(oran), style: TextStyle(fontWeight: FontWeight.w800, color: renk)),
        ]),
        const SizedBox(height: 4),
        Text(konu, maxLines: 3, overflow: TextOverflow.ellipsis, style: const TextStyle(color: _soluk, fontSize: 13)),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(value: oran ?? 0, minHeight: 8, color: renk, backgroundColor: const Color(0x1A173F33)),
        ),
      ]),
      ),
    );
  }

  Widget _sinavCipi(int n) {
    final cevap = store.sinav[n]?.where((a) => a >= 0).length ?? 0;
    final bitti = sinavBitti(store, n);
    final renk = bitti ? _yesil : (cevap > 0 ? _mavi : _gri);
    return ActionChip(
      avatar: Icon(bitti ? Icons.check_circle : (cevap > 0 ? Icons.timelapse : Icons.radio_button_unchecked), size: 18, color: renk),
      label: Text(bitti ? 'Sınav $n' : (cevap > 0 ? 'Sınav $n · $cevap/60' : 'Sınav $n')),
      onPressed: () async {
        await Navigator.push(context, MaterialPageRoute(settings: RouteSettings(name: 'sinav:$n'), builder: (_) => SinavTestScreen(n: n)));
        if (mounted) setState(() {});
      },
    );
  }
}

extension _IlkVeyaBos<T> on Iterable<T> {
  T? get firstOrNullIs {
    for (final x in this) {
      return x;
    }
    return null;
  }
}

// ---------------------------------------------------------------- bugünün yanlışları

class _YanlisSoru {
  final String id;
  final Question q;
  final String? konu;
  final int? verilen; // 0..4 şık, 9 boş; bilinmiyorsa null
  _YanlisSoru(this.id, this.q, this.konu, this.verilen);
}

/// Bugünün yanlışları (sınav ekranı, konu testi, madde testi, deneme): doğru cevap ve açıklamasıyla.
class BugununYanlislariScreen extends StatefulWidget {
  final int gun;
  const BugununYanlislariScreen({super.key, required this.gun});

  @override
  State<BugununYanlislariScreen> createState() => _BugununYanlislariScreenState();
}

class _BugununYanlislariScreenState extends State<BugununYanlislariScreen> {
  late final Future<List<_YanlisSoru>> _veri = _yukle();

  Future<List<_YanlisSoru>> _yukle() async {
    final gp = await GunlukVeri.yukle();
    final k = store.gunluk[widget.gun];
    if (k == null) return const [];
    final ids = <String>[
      for (final e in k.sinavCevap.entries) if (!e.value) e.key,
      for (final e in k.soruCevap.entries) if (!e.value) e.key,
    ];
    final testKonu = testSoruKonulari(gp.agac, content.questions);
    final out = <_YanlisSoru>[];
    for (final id in ids) {
      Question? q;
      int? verilen;
      if (id.startsWith('t:')) {
        for (final x in content.questions) {
          if (testSoruKimligi(x) == id) {
            q = x;
            break;
          }
        }
      } else {
        q = await soruGetir(id, sinavYukle, content.questions);
        final p = id.split(':');
        if (p.length == 3) {
          final n = int.tryParse(p[1]) ?? -1, i = int.tryParse(p[2]) ?? -1;
          final a = store.sinav[n];
          if (a != null && i >= 0 && i < a.length && a[i] >= 0) verilen = a[i];
          verilen ??= store.konuCevap[id]?.cevap;
        }
      }
      if (q != null) out.add(_YanlisSoru(id, q, id.startsWith('t:') ? testKonu[id] : gp.agac.soruKonusu(id), verilen));
    }
    return out;
  }

  bool _bakildi(String id) => store.gunluk.values.any((g) => g.bakilan.contains(id));

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: ThemeData(useMaterial3: true, colorScheme: ColorScheme.fromSeed(seedColor: _koyuYesil)),
      child: Scaffold(
        backgroundColor: _krem,
        appBar: AppBar(backgroundColor: _koyuYesil, foregroundColor: Colors.white, title: const Text('Bugünün yanlışları')),
        body: FutureBuilder<List<_YanlisSoru>>(
          future: _veri,
          builder: (context, s) {
            final l = s.data;
            if (l == null) return const Center(child: CircularProgressIndicator());
            if (l.isEmpty) {
              return const Center(child: Padding(padding: EdgeInsets.all(24), child: Text('Bugün yanlış yok.', style: TextStyle(color: _yazi))));
            }
            final agac = GunlukVeri.hazir?.agac;
            final gruplar = <String, List<_YanlisSoru>>{};
            for (final y in l) {
              gruplar.putIfAbsent(y.konu == null ? 'Konusu belirsiz' : (agac?.konu(y.konu!)?.ad ?? y.konu!), () => []).add(y);
            }
            final bakilan = l.where((y) => _bakildi(y.id)).length;
            return ListView(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 32),
              children: [
                Text('$bakilan / ${l.length} yanlışın açıklamasına bakıldı', style: const TextStyle(fontWeight: FontWeight.w800, color: _koyuYesil, fontSize: 15)),
                const SizedBox(height: 2),
                const Text('Bir sorunun üstüne dokun: doğru cevap ve açıklama açılır.', style: TextStyle(color: _soluk, fontSize: 12.5)),
                for (final g in gruplar.entries) ...[
                  _bolumBasligi(g.key, alt: '${g.value.length} yanlış'),
                  for (final y in g.value) _yanlisKarti(y),
                ],
                const SizedBox(height: 12),
                FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: _koyuYesil, foregroundColor: Colors.white),
                  onPressed: () => Navigator.push(context, MaterialPageRoute(settings: const RouteSettings(name: 'yanlislar'), builder: (_) => const YanlislarScreen())),
                  icon: const Icon(Icons.replay),
                  label: const Text('Yanlışlarım: yeniden çöz'),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _yanlisKarti(_YanlisSoru y) {
    const harf = ['A', 'B', 'C', 'D', 'E'];
    final p = y.id.split(':');
    final kaynak = y.id.startsWith('s:') && p.length == 3 ? 'Hazır sınav ${p[1]}, soru ${(int.tryParse(p[2]) ?? 0) + 1}' : 'Madde testi';
    final bakildi = _bakildi(y.id);
    return _Kart(
      margin: const EdgeInsets.only(bottom: 8),
      kenar: bakildi ? null : _turuncu,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          key: PageStorageKey('yanlis-${y.id}'),
          onExpansionChanged: (a) {
            if (a && !bakildi) setState(() => store.gunlukBakildi(y.id));
          },
          title: Text(y.q.text, maxLines: 3, overflow: TextOverflow.ellipsis, style: const TextStyle(color: _yazi, fontSize: 14.5, fontWeight: FontWeight.w600)),
          subtitle: Text('$kaynak · ${bakildi ? 'açıklamasına bakıldı' : 'açmak için dokun'}', style: TextStyle(color: bakildi ? _yesil : _turuncu, fontSize: 12.5)),
          childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
          expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(y.q.text, style: const TextStyle(color: _yazi, fontSize: 15, height: 1.4)),
            const SizedBox(height: 10),
            for (var k = 0; k < y.q.options.length; k++)
              Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  color: k == y.q.answer ? _yesil.withValues(alpha: 0.16) : (k == y.verilen ? const Color(0xFFA8402F).withValues(alpha: 0.14) : const Color(0x0D173F33)),
                ),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${k < harf.length ? harf[k] : k + 1}) ', style: const TextStyle(fontWeight: FontWeight.w800, color: _yazi)),
                  Expanded(child: Text(y.q.options[k], style: const TextStyle(color: _yazi))),
                  if (k == y.q.answer) const Icon(Icons.check_circle, color: _yesil, size: 20),
                  if (k == y.verilen && k != y.q.answer) const Icon(Icons.cancel, color: Color(0xFFA8402F), size: 20),
                ]),
              ),
            if (y.verilen == 9) const Text('Bu soruyu boş bıraktın.', style: TextStyle(color: _soluk)),
            const SizedBox(height: 6),
            Text('Doğru cevap: ${y.q.answer < harf.length ? harf[y.q.answer] : y.q.answer + 1}) ${y.q.options[y.q.answer]}', style: const TextStyle(fontWeight: FontWeight.w800, color: _yesil)),
            const SizedBox(height: 6),
            Text(y.q.explanation.isEmpty ? 'Bu sorunun açıklaması yok.' : 'Açıklama: ${y.q.explanation}', style: const TextStyle(color: _yazi, height: 1.4)),
            if (y.konu != null)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => Navigator.push(context, MaterialPageRoute(settings: RouteSettings(name: 'konu:${y.konu}'), builder: (_) => KonuScreen(id: y.konu!))),
                  icon: const Icon(Icons.hub_outlined, size: 18),
                  label: const Text('Konuyu aç'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- gün sonu

class GunSonuScreen extends StatefulWidget {
  final int gun;
  const GunSonuScreen({super.key, required this.gun});

  @override
  State<GunSonuScreen> createState() => _GunSonuScreenState();
}

class _GunSonuScreenState extends State<GunSonuScreen> {
  late final TextEditingController _not = TextEditingController(text: store.gunluk[widget.gun]?.not ?? '');

  @override
  void dispose() {
    _not.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: ThemeData(useMaterial3: true, colorScheme: ColorScheme.fromSeed(seedColor: _koyuYesil)),
      child: Scaffold(
        backgroundColor: _krem,
        appBar: AppBar(backgroundColor: _koyuYesil, foregroundColor: Colors.white, title: const Text('Gün sonu')),
        body: FutureBuilder<GunlukPlan>(
          future: GunlukVeri.yukle(),
          initialData: GunlukVeri.hazir,
          builder: (context, s) => s.hasData ? _govde(context, s.data!) : const Center(child: CircularProgressIndicator()),
        ),
      ),
    );
  }

  Widget _govde(BuildContext context, GunlukPlan gp) {
    final k = store.gunluk[widget.gun];
    final r = gunlukRotaHesapla(gp, widget.gun);
    final cevaplar = {...?k?.sinavCevap, ...?k?.soruCevap};
    final dogru = cevaplar.values.where((v) => v).length;
    final testKonu = testSoruKonulari(gp.agac, content.questions);
    final yanlisKonu = <String, int>{};
    for (final e in cevaplar.entries.where((e) => !e.value)) {
      final kn = e.key.startsWith('t:') ? testKonu[e.key] : gp.agac.soruKonusu(e.key);
      final ad = kn == null ? 'Konusu belirsiz' : (gp.agac.konu(kn)?.ad ?? kn);
      yanlisKonu[ad] = (yanlisKonu[ad] ?? 0) + 1;
    }
    final kalan = r == null ? const <RotaIs>[] : [for (final i in r.hepsi) if (!i.bitti && i.id != 'gunsonu') i];
    final kapandi = k?.kapandi ?? false;
    final pazar = r != null && r.konum.gun == 6;
    Widget sayi(String b, String d) => Container(
          width: 140,
          padding: const EdgeInsets.all(12),
          decoration: _kartSusu(),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(d, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: _koyuYesil)),
            Text(b, style: const TextStyle(color: _soluk, fontSize: 12.5)),
          ]),
        );
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 32),
      children: [
        Text('${_tarihYaz(gunTarihi(widget.gun))} ${r == null ? '' : gunAdlari[r.konum.gun]}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: _koyuYesil)),
        const SizedBox(height: 10),
        Wrap(spacing: 8, runSpacing: 8, children: [
          if (r != null) sayi('rota', _yuzde(r.yuzde)),
          sayi('okunan madde', '${k?.maddeler.length ?? 0}'),
          sayi('çözülen soru · $dogru doğru', '${cevaplar.length}'),
          sayi('tekrar edilen kart', '${k?.kart ?? 0}'),
        ]),
        if (yanlisKonu.isNotEmpty) ...[
          _bolumBasligi('Yanlışların konuları'),
          Wrap(spacing: 8, runSpacing: 8, children: [for (final e in yanlisKonu.entries) _Etiket('${e.key} · ${e.value}', renk: const Color(0xFFA8402F))]),
        ],
        _bolumBasligi(pazar ? 'Bu haftadan kalanlar' : 'Yarına kalanlar', alt: pazar ? 'Önceki haftalardan kalan olarak haftalık görünümde durur' : 'Bu hafta içinde telafi payıyla geri gelir'),
        if (kalan.isEmpty)
          const Text('Bugünün bütün işleri bitti.', style: TextStyle(color: _yazi))
        else
          Container(
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 10),
            decoration: _kartSusu(),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              for (final i in kalan.take(20))
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Text('• ${adimAdlari[i.adim]}: ${isBasligi(gp, i)} (${sureYaz(i.kalan)})', style: const TextStyle(color: _yazi)),
                ),
              if (kalan.length > 20) Text('+${kalan.length - 20} iş daha', style: const TextStyle(color: _soluk)),
            ]),
          ),
        if (pazar) ...[
          _bolumBasligi('Haftanın günleri'),
          for (var g = 0; g < 7; g++)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(children: [
                SizedBox(width: 56, child: Text(_kisaGun[g], style: const TextStyle(fontWeight: FontWeight.w700, color: _yazi))),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(value: gunIlerlemesi(gp, store, r.konum.hafta, g, maddeVar: entryExists) ?? 0, minHeight: 8, color: _yesil, backgroundColor: const Color(0x1A173F33)),
                  ),
                ),
              ]),
            ),
        ],
        _bolumBasligi('Kısa not', alt: 'Bugün ne zorladı, yarın neye dikkat edeceksin?'),
        TextField(
          controller: _not,
          minLines: 2,
          maxLines: 5,
          decoration: InputDecoration(filled: true, fillColor: Colors.white, border: OutlineInputBorder(borderRadius: BorderRadius.circular(14))),
        ),
        const SizedBox(height: 14),
        FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: _koyuYesil, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 14)),
          onPressed: () {
            store.gunKaydi(widget.gun)
              ..kapandi = true
              ..not = _not.text.trim();
            store.save();
            Navigator.pop(context);
          },
          icon: Icon(kapandi ? Icons.save_outlined : Icons.nightlight_round),
          label: Text(kapandi ? 'Notu güncelle' : 'Günü kapat'),
        ),
      ],
    );
  }
}
