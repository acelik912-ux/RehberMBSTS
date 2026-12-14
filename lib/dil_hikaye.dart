// Dil bölümü hikâyeleri: assets/content/dil_hikaye.json (tool/dil_hikaye.py üretir).
// Her cümle Türkçe + Boşnakça, İngilizce, Arapça; her kelimenin Türkçesi, açıklaması ve varsa resmi.
import 'dart:convert';

import 'package:flutter/services.dart';

/// Kelime: [w] metindeki hâli (noktalama dahil), [g] Türkçesi, [n] açıklama, [r] kart resmi,
/// [p] Arapçada ek + gövde parçaları (ör. وَ = ve · ذَيْلٌ = kuyruk).
class HKelime {
  final String w, g, n, r;
  final List<(String, String)> p;
  const HKelime(this.w, this.g, this.n, this.r, this.p);

  factory HKelime.fromJson(Map<String, dynamic> j) => HKelime(
        j['w'] as String,
        (j['g'] ?? '') as String,
        (j['n'] ?? '') as String,
        (j['r'] ?? '') as String,
        [for (final x in (j['p'] as List? ?? const [])) ((x as List)[0] as String, x[1] as String)],
      );

  bool get anlamli => g.isNotEmpty;

  /// Cümle altında küçük resim olarak gösterilecek mi: yalnız somut şeyler (isim kartları).
  /// Sıfat, zarf, fiil, bağlaç kartlarının resimleri (ör. "küçük" = karınca) hikâyede karıştırır;
  /// onlar yalnız kelimeye dokununca çıkan pencerede görünür.
  bool get somut => r.isNotEmpty && _somut.hasMatch(r);
  static final _somut = RegExp(r'/c_(?!sifat|zarf|fiil|edat)[a-z]+\d*_\d+\.');

  /// Dinlerken ve başlıkta: noktalamasız kelime.
  String get yalin => w.replaceAll(RegExp(r'[.,!?;:"«»„“”()…—،؛؟]'), '');
}

class HCumle {
  final String tr;
  final List<String> metin; // [bs, en, ar]
  final List<List<HKelime>> kelimeler;
  const HCumle(this.tr, this.metin, this.kelimeler);
}

class Hikaye {
  final String id, ikon, kapak;
  final List<String> baslik; // [tr, bs, en, ar]
  final List<HCumle> cumleler;
  const Hikaye(this.id, this.ikon, this.kapak, this.baslik, this.cumleler);

  static const diller = ['bs', 'en', 'ar'];
  static List<Hikaye>? _onbellek;

  static Future<List<Hikaye>> yukle() async {
    if (_onbellek != null) return _onbellek!;
    final b = await rootBundle.load('assets/content/dil_hikaye.json');
    final l = jsonDecode(utf8.decode(b.buffer.asUint8List(b.offsetInBytes, b.lengthInBytes))) as List;
    return _onbellek = [
      for (final h in l.cast<Map<String, dynamic>>())
        Hikaye(
          h['id'] as String,
          h['ic'] as String,
          (h['g'] ?? '') as String,
          [for (final d in ['tr', ...diller]) ((h['t'] as Map)[d] ?? '') as String],
          [
            for (final c in (h['c'] as List).cast<Map<String, dynamic>>())
              HCumle(
                c['tr'] as String,
                [for (final d in diller) (c[d] as Map)['m'] as String],
                [
                  for (final d in diller) [for (final k in ((c[d] as Map)['k'] as List).cast<Map<String, dynamic>>()) HKelime.fromJson(k)]
                ],
              ),
          ],
        ),
    ];
  }
}
