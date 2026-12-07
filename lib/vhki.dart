// VHKİ (Veri Hazırlama ve Kontrol İşletmeni) rehberi verisi: assets/content/vhki.json (tool/build_content.py üretir).
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

class VhkiBlok {
  /// p paragraf, h alt başlık, b madde, n not kutusu, th tablo başlığı, t tablo satırı, e örnek metin, q hızlı tekrar kartı
  final String k;
  final String x; // metin / soru / örnek başlığı
  final String a; // cevap (q)
  final List<String> r; // tablo hücreleri
  final List<String> l; // örnek metin satırları
  VhkiBlok(this.k, this.x, this.a, this.r, this.l);
}

class VhkiBolum {
  final String id, baslik, ikon;
  final Color renk;
  final List<VhkiBlok> bloklar;
  VhkiBolum(this.id, this.baslik, this.ikon, this.renk, this.bloklar);

  List<VhkiBlok> get kartlar => bloklar.where((b) => b.k == 'q').toList();

  /// Alt başlık (h:) gruplarına böler; ilk başlıktan önceki giriş metni "Genel bilgi" olur.
  /// 3B bahçede her grubun başlığı ağacın üstünde bir etiket olur.
  List<(String, List<VhkiBlok>)> get gruplar {
    final out = <(String, List<VhkiBlok>)>[];
    var ad = 'Genel bilgi';
    var cur = <VhkiBlok>[];
    for (final b in bloklar) {
      if (b.k == 'h') {
        if (cur.isNotEmpty) out.add((ad, cur));
        ad = b.x;
        cur = [];
      } else {
        cur.add(b);
      }
    }
    if (cur.isNotEmpty) out.add((ad, cur));
    return out;
  }
}

class VhkiVeri {
  final List<VhkiBolum> bolumler;
  VhkiVeri(this.bolumler);

  int get kartSayisi => bolumler.fold(0, (a, b) => a + b.kartlar.length);

  static VhkiVeri? _onbellek;

  static Future<VhkiVeri> yukle() async {
    if (_onbellek != null) return _onbellek!;
    final j = jsonDecode(await rootBundle.loadString('assets/content/vhki.json')) as List;
    final out = <VhkiBolum>[];
    for (final s in j) {
      final c = int.parse((s['c'] as String).substring(1), radix: 16);
      out.add(VhkiBolum(s['id'] as String, s['t'] as String, s['ic'] as String, Color(0xFF000000 | c), [
        for (final b in s['b'] as List)
          VhkiBlok(
            b['k'] as String,
            (b['x'] ?? b['s'] ?? '') as String,
            (b['a'] ?? '') as String,
            [for (final c in (b['r'] ?? const []) as List) c as String],
            [for (final c in (b['l'] ?? const []) as List) c as String],
          ),
      ]));
    }
    return _onbellek = VhkiVeri(out);
  }
}
