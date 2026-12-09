// MBSTS kaynak eserleri: assets/content/kaynaklar.json (tool/build_content.py üretir).
import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

class KaynakEser {
  final String id, ad, yazar, ikon, aciklama;
  final List<String> alanlar, odak, maddeler;
  const KaynakEser(this.id, this.ad, this.yazar, this.ikon, this.aciklama, this.alanlar, this.odak, this.maddeler);

  factory KaynakEser.fromJson(Map<String, dynamic> j) => KaynakEser(
        j['id'] as String,
        j['t'] as String,
        (j['y'] ?? '') as String,
        (j['ic'] ?? '📘') as String,
        (j['d'] ?? '') as String,
        List<String>.from(j['a'] ?? const []),
        List<String>.from(j['o'] ?? const []),
        List<String>.from(j['e'] ?? const []),
      );

  static List<KaynakEser>? _onbellek;

  static Future<List<KaynakEser>> yukle() async {
    if (_onbellek != null) return _onbellek!;
    final j = jsonDecode(await rootBundle.loadString('assets/content/kaynaklar.json')) as List;
    return _onbellek = [for (final x in j) KaynakEser.fromJson(x as Map<String, dynamic>)];
  }
}
