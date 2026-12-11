import 'dart:convert';

import 'package:flutter/services.dart';

/// Üç dilin ortak tanımı: her satırda sırayla Boşnakça, İngilizce, Arapça alt alta gösterilir.
class DilTanim {
  final String flag, name, voice;
  final String? fallback;
  final bool rtl;
  const DilTanim(this.flag, this.name, this.voice, this.fallback, this.rtl);
}

const dilTanimlari = [
  DilTanim('🇧🇦', 'Boşnakça', 'bs-BA', 'hr-HR', false),
  DilTanim('🇬🇧', 'İngilizce', 'en-US', null, false),
  DilTanim('🇸🇦', 'Arapça', 'ar-SA', null, true),
];

/// Bir satır: Türkçe karşılık + üç dilde metin ve okunuş.
class Cumle {
  final String id, emoji, turkish, hook;
  final List<String> texts; // [Boşnakça, İngilizce, Arapça]
  final List<String> readings;

  /// Resimli kartlarda: görsel yolu (yoksa boş) ve görsel anahtarı.
  final String resim, anahtar;
  Cumle(this.id, this.emoji, this.turkish, this.texts, this.readings, this.hook, {this.resim = '', this.anahtar = ''});
}

class DilGrup {
  final String id, bolum, title, icon, story;
  final List<Cumle> items;

  /// Resimli setlerde görselleri üretmek için Gemini istemi.
  final String istem;
  DilGrup(this.id, this.bolum, this.title, this.icon, this.story, this.items, {this.istem = ''});
  bool get resimli => bolum == 'R';
  bool get sirali => bolum == 'A'; // hikâye gruplarında sahneler sırayla gelir
}

class DilBolum {
  final String id, title, desc;
  DilBolum(this.id, this.title, this.desc);
}

/// Gemini'ye verilecek bir görsel isteminin kapsadığı kartlar (en çok 9).
class GorselSet {
  final int no;
  final String baslik, istem;
  final List<String> anahtarlar, kelimeler;
  GorselSet(this.no, this.baslik, this.istem, this.anahtarlar, this.kelimeler);
}

class DilVeri {
  final List<DilBolum> bolumler;
  final List<DilGrup> gruplar;
  final List<GorselSet> gorselSetleri;
  DilVeri(this.bolumler, this.gruplar, [this.gorselSetleri = const []]);

  /// Görseli hazır olan anahtarlar.
  Set<String> get hazirGorseller => {for (final c in all) if (c.resim.isNotEmpty) c.anahtar};

  int get count => gruplar.fold(0, (a, g) => a + g.items.length);
  List<DilGrup> of(String bolum) => gruplar.where((g) => g.bolum == bolum).toList();
  List<Cumle> get all => [for (final g in gruplar) ...g.items];
  Cumle? byId(String id) {
    for (final g in gruplar) {
      for (final c in g.items) {
        if (c.id == id) return c;
      }
    }
    return null;
  }

  static DilVeri? _cache;

  static Future<DilVeri> load() async {
    if (_cache != null) return _cache!;
    final j = jsonDecode(await rootBundle.loadString('assets/content/dil.json')) as Map<String, dynamic>;
    const sira = 'ARKBC';
    final bolumler = [for (final b in j['b'] as List) DilBolum(b['id'] as String, b['t'] as String, b['d'] as String)]
      ..sort((a, b) => sira.indexOf(a.id).compareTo(sira.indexOf(b.id)));
    return _cache = DilVeri(
      bolumler,
      [
        for (final g in j['g'] as List)
          DilGrup(g['id'] as String, g['b'] as String, g['t'] as String, g['ic'] as String, g['s'] as String, [
            for (final c in g['c'] as List)
              Cumle(c['id'] as String, c['e'] as String, c['t'] as String, [c['bs'] as String, c['en'] as String, c['ar'] as String],
                  [c['bo'] as String, c['eo'] as String, c['ao'] as String], c['k'] as String,
                  resim: (c['g'] ?? '') as String, anahtar: (c['r'] ?? '') as String),
          ], istem: (g['p'] ?? '') as String),
      ],
      [
        for (final x in (j['gs'] as List? ?? const []))
          GorselSet((x['no'] as num).toInt(), x['t'] as String, x['p'] as String, List<String>.from(x['k'] as List), List<String>.from(x['w'] as List)),
      ],
    );
  }
}
