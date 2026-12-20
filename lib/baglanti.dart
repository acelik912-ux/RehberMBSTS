// Bağlantı haritası: assets/content/baglantilar.json (tool/build_content.py üretir, kaynak content/baglantilar.txt).
// Her kişi / eser / mezhep / kavram için uygulamada geçtiği bütün yerler ve birlikte geçtiği diğer varlıklar.
import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

const bagTurAd = {'kisi': 'Kişi', 'mezhep': 'Mezhep / fırka', 'din': 'Din', 'eser': 'Eser', 'kavram': 'Kavram', 'olay': 'Olay / yer'};
const bagTurIkon = {'kisi': '👤', 'mezhep': '🧭', 'din': '🌍', 'eser': '📘', 'kavram': '💡', 'olay': '📍'};

class Baglanti {
  final String id, ad, tur, madde;

  /// Yer anahtarları: m:maddeId · t:tabloId:bölüm:satır · q:soruNo · s:sınavNo:soruNo
  final List<String> yerler;

  /// Birlikte geçtiği varlıklar: (id, ortak yer sayısı)
  final List<(String, int)> birlikte;
  const Baglanti(this.id, this.ad, this.tur, this.madde, this.yerler, this.birlikte);

  String get ikon => bagTurIkon[tur] ?? '🔗';
  Iterable<String> tip(String on) => yerler.where((y) => y.startsWith(on));
  int say(String on) => tip(on).length;

  factory Baglanti.fromJson(Map<String, dynamic> j) => Baglanti(
        j['id'] as String,
        j['ad'] as String,
        j['tur'] as String,
        (j['e'] ?? '') as String,
        List<String>.from(j['y'] as List),
        [for (final b in (j['b'] as List? ?? const [])) ((b as List)[0] as String, (b[1] as num).toInt())],
      );

  static List<Baglanti>? _liste;

  /// Yüklendiyse liste (ekranlar ilk karede beklemeden çizsin).
  static List<Baglanti>? get hazir => _liste;
  static final Map<String, Baglanti> _id = {};
  static final Map<String, List<Baglanti>> _yer = {};

  static Future<List<Baglanti>> yukle() async {
    if (_liste != null) return _liste!;
    // loadString büyük dosyada ayrı isolate açar; doğrudan çözmek hem hızlı hem testlerde güvenli.
    final d = await rootBundle.load('assets/content/baglantilar.json');
    final j = jsonDecode(utf8.decode(d.buffer.asUint8List(d.offsetInBytes, d.lengthInBytes))) as List;
    final l = [for (final x in j) Baglanti.fromJson(x as Map<String, dynamic>)];
    for (final b in l) {
      _id[b.id] = b;
      for (final y in b.yerler) {
        _yer.putIfAbsent(y, () => []).add(b);
      }
    }
    return _liste = l;
  }

  static Baglanti? bul(String id) => _id[id];

  /// Bir yerde (madde, tablo satırı, soru) geçen varlıklar.
  static List<Baglanti> yerde(String yer) => _yer[yer] ?? const [];

  /// Bu maddenin kendisi olan varlık (ör. "Mutezile" maddesi → Mutezile).
  static Baglanti? maddesi(String maddeId) {
    for (final b in _liste ?? const <Baglanti>[]) {
      if (b.madde == maddeId) return b;
    }
    return null;
  }
}
