// Fıkıh terim sözlüğü: fıkıh maddelerinde kalın yazılan terimlere dokununca anlam + küçük örnek çıkar.
// Veri: assets/content/terim.json (tool/build_content.py üretir). Anahtar normu, build_content.py'deki terim_norm ile aynı olmalı.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_svg/flutter_svg.dart';

class TerimSozluk {
  static Map<String, List<String>> _s = {};
  static bool _yuklendi = false;

  static Future<void> yukle() async {
    if (_yuklendi) return;
    _yuklendi = true;
    try {
      final j = jsonDecode(await rootBundle.loadString('assets/content/terim.json')) as Map<String, dynamic>;
      _s = {for (final e in j.entries) e.key: [for (final x in e.value as List) x as String]};
    } catch (_) {}
  }

  static String norm(String s) {
    var t = s.replaceAll('İ', 'i').replaceAll('I', 'ı').toLowerCase();
    const m = {'â': 'a', 'î': 'i', 'û': 'u', 'ı': 'i', 'ş': 's', 'ğ': 'g', 'ü': 'u', 'ö': 'o', 'ç': 'c'};
    m.forEach((a, b) => t = t.replaceAll(a, b));
    return t.replaceAll(RegExp(r'[^a-z0-9]'), '');
  }

  /// Kalın yazılan metne uyan terim: [ad, anlam, örnek] ya da null.
  static List<String>? bul(String kalin) {
    for (final c in {kalin, kalin.replaceAll(RegExp(r'\s*\(.*?\)'), ''), kalin.split(':').first}) {
      final r = _s[norm(c)];
      if (r != null) return r;
    }
    return null;
  }

  static String _gorselYolu(String ad) {
    final k = norm(ad);

    // Her terimi en yakın konu haritasına yönlendir. Terim sözlüğü Fıkıh
    // odaklı olduğu için kartlarda Hadis/Kelâm/Kur'an haritası kullanılmaz.
    const taharet = {
      'mutlaksu', 'mustemelsu', 'mukayyetsu', 'mukayyet', 'hades', 'necaset',
      'abdest', 'gusul', 'teyemmum', 'mest', 'hayiz', 'nifas', 'sahibiozur',
      'necasetigaliza', 'necasetihafife', 'istinca', 'mustemel', 'mazmaza',
      'istinsak', 'hayizadet', 'nifaslohusalik', 'mestuzerinemesh', 'istihaze',
      'mustehaza', 'kuru', 'istibra', 'muvalat', 'delk',
    };
    const namaz = {
      'fecrisadik', 'feyizeval', 'surukistivagurub', 'altisart', 'altifarz',
      'vacipler', 'tumaninet', 'sehivsecdesi', 'kazanamazi', 'mesbuklahik',
      'cuma', 'kasrcem', 'cenazenamazi', 'nafile', 'suruk', 'istiva', 'gurub',
      'isfar', 'taglis', 'ibrad', 'teharri', 'tadilierkan', 'kunut',
      'tilavetsecdesi', 'subhaneke', 'amelikesir', 'tenahnuh', 'kahkaha',
      'kamis', 'izar', 'lifafe', 'techizvetekfin',
      'itimad', 'kavme', 'celse', 'teverruk', 'mufteriz', 'muteneffil',
      'istihlaf', 'istinaf', 'muhazat', 'faite', 'sahibitertib', 'tertip',
      'mudrik', 'mesbuk', 'lahik', 'cemitakdim', 'cemitehir', 'takdim', 'tehir',
    };
    const oruc = {
      'niyetvakti', 'fidye', 'keffaret',
    };
    const zekat = {
      'fitirsadakasi', 'nisap', 'havelanihavl', 'osur', 'sekizsinif',
      'nami', 'havl', 'zekatiseriyye',
    };
    const ibadet = {
      'ihram', 'tavaf', 'say', 'vakfe', 'ifradtemettukiran', 'tahallul',
      'ihsarfevat', 'ifrad', 'temettu', 'kiran', 'muzdelife', 'arafat',
      'hedy', 'ihsar', 'fevat', 'ilktahallul', 'buyukikincitahallul',
      'udhiyye', 'akika', 'adakyemin',
      'buyuktahallul', 'niyet',
    };
    const muamelat = {
      'nikah', 'mehir', 'talak', 'hul', 'iddet', 'hidane', 'ashabulferaiz',
      'asabe', 'miras', 'bey', 'selem', 'istisna', 'icare', 'riba', 'garar',
      'sirketler', 'muhayyerlik', 'rehinkefalethavale', 'had', 'kisas', 'diyet',
      'tazir', 'siyer', 'gabin', 'tagrir', 'ihtikar', 'necs', 'hiyar', 'zebh',
      'sahihhalvet', 'ricitalak', 'baintalak', 'ihdadyas', 'mehrimusemma',
      'mehrimisil', 'hulle',
      'nahr', 'carih', 'adakkurbani', 'kurban', 'veli', 'vasiyet', 'zevilerham',
      'mirascilik', 'mirasci', 'nafaka', 'nesep', 'mesken', 'hibe', 'ariyet',
      'karz', 'vedia', 'sarf', 'rehin', 'kefalet', 'havale', 'vekalet',
      'mudarebe', 'muzaraa', 'musakat', 'inan', 'ebdan', 'amal', 'sanayi',
      'vucuh', 'murabaha', 'tevliye', 'vazia', 'araya', 'muzabene', 'teati',
      'ine', 'mutekavvimgayrimutekavvim', 'mislikiyemi', 'menkulgayrimenkul',
      'sirb', 'mecra', 'mesil', 'murur', 'tealli', 'ikrar', 'sehadet', 'nukul',
      'kitabet', 'karineemare', 'karine', 'icapvekabul', 'iradebeyani',
      'fasidsart', 'ehliyet', 'velayet', 'vesayet', 'techizvetekfin',
    };
    const mezhepler = {
      'hanefi', 'maliki', 'safii', 'hanbeli', 'mebsut', 'minhac',
      'minhacuttalibin', 'errisale', 'cumhur',
    };
    const deliller = {
      'icma', 'kiyas', 'istihsan', 'istislah', 'istishab', 'orf', 'asl', 'fer',
      'zahir', 'munzabit', 'munasip', 'muteaddi', 'fethizerai', 'furuk',
      'kavaid', 'edebulkadi', 'harac', 'ahkamussultaniyye', 'sarihicma',
      'sarih', 'sukutiicma', 'sukuti', 'inkirazulasr', 'muvakkat', 'mukayyed', 'umumibelva',
    };
    const hukumler = {
      'farz', 'vacip', 'sunnet', 'mustehap', 'mubah', 'mekruh', 'haram',
      'azimetruhsat', 'azimet', 'ruhsat', 'farziayin', 'farzikifaye',
      'aynikifai', 'muayyenmuhayyer', 'mutlakmukayyedmuvakkat',
      'muhaddedgayrimuhadded', 'sunnetimuekkede', 'muekkede',
      'gayrimuekkede', 'tahrimenmekruh', 'tenzihenmekruh', 'mendup',
      'mendupmustehapadab', 'ibadat',
      'muamelat', 'ukubat', 'hakkullah', 'hakkulibad',
    };
    const vazi = {
      'rukun', 'sihhatfesadbutlan', 'sahih', 'fasid', 'batil', 'sebep',
      'sart', 'mani', 'hukum', 'illet', 'munakit', 'gamus', 'lagv', 'zihar',
      'ila', 'lian', 'bidi', 'ahsen', 'hasen',
    };

    if (taharet.contains(k)) return 'assets/sema/taharet_akis.svg';
    if (namaz.contains(k)) return 'assets/sema/namaz_haritasi.svg';
    if (oruc.contains(k)) return 'assets/sema/oruc_haritasi.svg';
    if (zekat.contains(k)) return 'assets/sema/zekat_haritasi.svg';
    if (ibadet.contains(k)) return 'assets/sema/fikih_ibadet_ozet.svg';
    if (muamelat.contains(k)) return 'assets/sema/fikih_muamelat.svg';
    if (mezhepler.contains(k)) return 'assets/sema/fikhi_mezhepler.svg';
    if (deliller.contains(k)) return 'assets/sema/fikih_deliller_haritasi.svg';
    if (hukumler.contains(k)) return 'assets/sema/fikih_hukumler.svg';
    if (vazi.contains(k)) return 'assets/sema/vazi_hukum_iliski.svg';
    return 'assets/sema/fikih_hayat_ve_muamelat.svg';
  }

  static void ac(BuildContext context, List<String> t) {
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Text(t[0], style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Color(0xFF0F5C63))),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Container(
                color: const Color(0xFF101A32),
                padding: const EdgeInsets.all(6),
                child: SvgPicture.asset(_gorselYolu(t[0]), height: 150, width: double.infinity, fit: BoxFit.contain),
              ),
            ),
            const SizedBox(height: 12),
            _satir(Icons.menu_book, 'Anlamı', t[1]),
            _satir(Icons.lightbulb_outline, 'Örnek', t[2]),
          ]),
        ),
      ),
    );
  }

  static Widget _satir(IconData ic, String baslik, String metin) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(ic, size: 22, color: const Color(0xFF0F5C63)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(baslik, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: Color(0xFF0F5C63))),
              Text(metin, style: const TextStyle(fontSize: 16, height: 1.4)),
            ]),
          ),
        ]),
      );
}
