// Fıkıh terim sözlüğü: fıkıh maddelerinde kalın yazılan terimlere dokununca anlam + küçük örnek çıkar.
// Veri: assets/content/terim.json (tool/build_content.py üretir). Anahtar normu, build_content.py'deki terim_norm ile aynı olmalı.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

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
