// Haftalık çalışma planı: assets/content/plan.json (tool/build_content.py üretir).
import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

class PlanHafta {
  final int no;
  final DateTime bas; // pazartesi
  final String baslik, aciklama;
  final List<String> gorevler, maddeler;
  final List<int> sinavlar;
  const PlanHafta(this.no, this.bas, this.baslik, this.aciklama, this.gorevler, this.maddeler, this.sinavlar);

  DateTime get son => bas.add(const Duration(days: 6));

  bool icerir(DateTime gun) {
    final g = DateTime(gun.year, gun.month, gun.day);
    return !g.isBefore(bas) && !g.isAfter(son);
  }

  factory PlanHafta.fromJson(Map<String, dynamic> j) => PlanHafta(
        (j['n'] as num).toInt(),
        DateTime.parse(j['d'] as String),
        j['t'] as String,
        (j['x'] ?? '') as String,
        List<String>.from(j['g'] ?? const []),
        List<String>.from(j['e'] ?? const []),
        [for (final x in (j['s'] as List? ?? const [])) (x as num).toInt()],
      );

  static List<PlanHafta>? _onbellek;

  static Future<List<PlanHafta>> yukle() async {
    if (_onbellek != null) return _onbellek!;
    final j = jsonDecode(await rootBundle.loadString('assets/content/plan.json')) as List;
    return _onbellek = [for (final x in j) PlanHafta.fromJson(x as Map<String, dynamic>)];
  }

  /// Bugünün düştüğü hafta; plandan önceyse ilk, sonraysa son hafta.
  static PlanHafta? buHafta(List<PlanHafta> l, [DateTime? simdi]) {
    if (l.isEmpty) return null;
    final g = simdi ?? DateTime.now();
    for (final h in l) {
      if (h.icerir(g)) return h;
    }
    return g.isBefore(l.first.bas) ? l.first : l.last;
  }
}
