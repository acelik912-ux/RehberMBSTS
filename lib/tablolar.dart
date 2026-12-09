// Tablolar bölümü: assets/content/tablolar.json (tool/build_content.py üretir).
// "bizim" tablolar uygulamanın kendi maddelerinden, "dkab" tablolar content/tablolar/*.txt dosyalarından gelir.
import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

class TabloSatir {
  final int no;
  final String ikon, madde;
  final List<String> hucre;
  const TabloSatir(this.no, this.ikon, this.hucre, this.madde);
}

class TabloBolum {
  final String baslik;
  final List<String> sutun;
  final List<TabloSatir> satir;
  const TabloBolum(this.baslik, this.sutun, this.satir);
}

class Tablo {
  final String id, ad, ikon, alan, kaynak;
  final List<String> notlar;
  final List<TabloBolum> bolumler;
  const Tablo(this.id, this.ad, this.ikon, this.alan, this.kaynak, this.notlar, this.bolumler);

  bool get bizim => kaynak == 'bizim';
  bool get mbstsDisi => alan == 'oabt';
  int get satirSayisi => bolumler.fold(0, (t, b) => t + b.satir.length);
  int get enCokSutun => bolumler.fold(2, (m, b) => b.sutun.length > m ? b.sutun.length : m);

  factory Tablo.fromJson(Map<String, dynamic> j) => Tablo(
        j['id'] as String,
        j['t'] as String,
        (j['ic'] ?? '📋') as String,
        j['a'] as String,
        j['k'] as String,
        List<String>.from(j['n'] ?? const []),
        [
          for (final b in j['s'] as List)
            TabloBolum(
              (b['t'] ?? '') as String,
              List<String>.from(b['c'] as List),
              [
                for (final r in b['r'] as List)
                  TabloSatir((r['n'] as num).toInt(), (r['i'] ?? '') as String, List<String>.from(r['c'] as List), (r['e'] ?? '') as String),
              ],
            ),
        ],
      );

  static List<Tablo>? _onbellek;

  static Future<List<Tablo>> yukle() async {
    if (_onbellek != null) return _onbellek!;
    final j = jsonDecode(await rootBundle.loadString('assets/content/tablolar.json')) as List;
    return _onbellek = [for (final x in j) Tablo.fromJson(x as Map<String, dynamic>)];
  }
}
