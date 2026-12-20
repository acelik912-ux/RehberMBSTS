import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import 'content.dart';

/// Konu ağacının bir alt konusu (ör. Hadis › Sened kopukluğu).
class Konu {
  final String id, alan, ad;
  final int soruSayisi;
  final List<String> onKosul, sonra, ilgili, karsilastir, maddeler;
  const Konu(this.id, this.alan, this.ad, this.soruSayisi, this.onKosul, this.sonra, this.ilgili, this.karsilastir, this.maddeler);

  factory Konu.fromJson(Map<String, dynamic> j) => Konu(
        j['id'] as String,
        j['a'] as String,
        j['ad'] as String,
        (j['n'] as num).toInt(),
        List<String>.from(j['on'] as List),
        List<String>.from(j['sn'] as List),
        List<String>.from(j['ilg'] as List),
        List<String>.from(j['kars'] as List),
        List<String>.from(j['m'] as List),
      );
}

/// Sınavda birbirine karıştırılan kavramlar (doğru cevapla çeldiricinin yan yana gelmesinden).
class KarisanKume {
  final String alan;
  final String? konu;
  final int agirlik;
  final List<String> kavramlar;
  const KarisanKume(this.alan, this.konu, this.agirlik, this.kavramlar);
}

/// Konu ağacı + soru→konu eşlemesi + aynı bilgi kümeleri + karışan kavramlar (tool/konu_analiz.py üretir).
class KonuAgaci {
  final Map<String, Konu> konular; // ağaç sırasıyla
  final Map<String, List<String>> alanSirasi; // alan → öğrenme sırasıyla alt konu kimlikleri
  final List<String> _dizin; // soru_konu.json'daki sayı → konu kimliği
  final Map<int, List<int>> _sinav; // sınav no → 60 sorunun konu numarası (-1 eşleşmedi)
  final List<int> _test; // madde testi sorusu → konu numarası
  final Map<int, String> _dogru; // sınav no → 60 sorunun doğru şıkkı ("0".."4")
  final List<List<String>> kumeler; // aynı bilgiyi ölçen sorular
  final Map<String, int> _kumeNo; // soru kimliği → küme numarası
  final List<KarisanKume> karisanlar;

  KonuAgaci._(this.konular, this.alanSirasi, this._dizin, this._sinav, this._test, this._dogru, this.kumeler, this._kumeNo, this.karisanlar);

  static KonuAgaci? _onbellek;
  static KonuAgaci? get hazir => _onbellek;

  static Future<Map<String, dynamic>> _json(String ad) async {
    // loadString büyük dosyada ayrı isolate açar; doğrudan çözmek hem hızlı hem testlerde güvenli.
    final b = await rootBundle.load('assets/content/$ad');
    return jsonDecode(utf8.decode(b.buffer.asUint8List(b.offsetInBytes, b.lengthInBytes))) as Map<String, dynamic>;
  }

  static Future<List<dynamic>> _liste(String ad) async {
    final b = await rootBundle.load('assets/content/$ad');
    return jsonDecode(utf8.decode(b.buffer.asUint8List(b.offsetInBytes, b.lengthInBytes))) as List;
  }

  static Future<KonuAgaci> yukle() async {
    if (_onbellek != null) return _onbellek!;
    final a = await _json('konu_agaci.json');
    final konular = <String, Konu>{};
    for (final j in a['konular'] as List) {
      final k = Konu.fromJson(j as Map<String, dynamic>);
      konular[k.id] = k;
    }
    final sira = <String, List<String>>{
      for (final al in a['alanlar'] as List) (al['id'] as String): List<String>.from(al['s'] as List),
    };
    final sk = await _json('soru_konu.json');
    final nolar = [for (final n in sk['n'] as List) (n as num).toInt()];
    final sl = sk['s'] as List;
    final sinav = <int, List<int>>{
      for (var i = 0; i < nolar.length; i++) nolar[i]: [for (final v in sl[i] as List) (v as num).toInt()],
    };
    final test = [for (final v in sk['q'] as List) (v as num).toInt()];
    final dl = (sk['c'] as List?) ?? const [];
    final dogru = <int, String>{for (var i = 0; i < nolar.length && i < dl.length; i++) nolar[i]: dl[i] as String};
    final kumeler = [for (final k in await _liste('soru_kume.json')) List<String>.from(k as List)];
    final kumeNo = <String, int>{};
    for (var i = 0; i < kumeler.length; i++) {
      for (final s in kumeler[i]) {
        kumeNo[s] = i;
      }
    }
    final kar = [
      for (final k in await _liste('karisan.json'))
        KarisanKume(k['a'] as String, k['konu'] as String?, (k['w'] as num).toInt(), List<String>.from(k['k'] as List)),
    ];
    return _onbellek = KonuAgaci._(konular, sira, konular.keys.toList(), sinav, test, dogru, kumeler, kumeNo, kar);
  }

  Konu? konu(String id) => konular[id];

  /// Alanın alt konuları, öğrenme sırasıyla.
  List<Konu> alanKonulari(String alan) => [for (final id in alanSirasi[alan] ?? const <String>[]) konular[id]!];

  String? _kimlik(int v) => v >= 0 && v < _dizin.length ? _dizin[v] : null;

  /// Soru kimliğinin konusu: 's:<sınav>:<sıra>' ya da 'q:<sıra>'.
  String? soruKonusu(String soruId) {
    final p = soruId.split(':');
    if (p.length == 3 && p[0] == 's') {
      final l = _sinav[int.tryParse(p[1]) ?? -1];
      final i = int.tryParse(p[2]) ?? -1;
      return l != null && i >= 0 && i < l.length ? _kimlik(l[i]) : null;
    }
    if (p.length == 2 && p[0] == 'q') {
      final i = int.tryParse(p[1]) ?? -1;
      return i >= 0 && i < _test.length ? _kimlik(_test[i]) : null;
    }
    return null;
  }

  /// Hazır sınav sorusunun doğru şıkkı (0–4); bilinmiyorsa null.
  int? sinavDogru(int n, int i) {
    final d = _dogru[n];
    return d != null && i >= 0 && i < d.length ? int.tryParse(d[i]) : null;
  }

  /// Hazır sınav sorusunun konusu (dizgi ayrıştırmadan, toplu hesap için).
  String? sinavKonusu(int n, int i) {
    final l = _sinav[n];
    return l != null && i >= 0 && i < l.length ? _kimlik(l[i]) : null;
  }

  /// Madde testi sorusunun konusu.
  String? testKonusu(int i) => i >= 0 && i < _test.length ? _kimlik(_test[i]) : null;

  /// Bir alt konuya bağlı bütün soru kimlikleri (önce hazır sınavlar, sonra madde testleri).
  List<String> konuSorulari(String konuId) {
    final v = _dizin.indexOf(konuId);
    if (v < 0) return const [];
    final out = <String>[];
    for (final e in _sinav.entries) {
      for (var i = 0; i < e.value.length; i++) {
        if (e.value[i] == v) out.add('s:${e.key}:$i');
      }
    }
    for (var i = 0; i < _test.length; i++) {
      if (_test[i] == v) out.add('q:$i');
    }
    return out;
  }

  /// Aynı bilgiyi ölçen öteki sorular (yoksa boş).
  List<String> ayniBilgi(String soruId) {
    final k = _kumeNo[soruId];
    return k == null ? const [] : [for (final s in kumeler[k]) if (s != soruId) s];
  }

  /// Konuda birden fazla soruda sorulan bilgi sayısı (aynı bilgi kümesi sayısı).
  int konuKumeSayisi(String konuId) => kumeler.where((k) => k.any((s) => soruKonusu(s) == konuId)).length;

  List<KarisanKume> konuKarisanlari(String konuId) => [for (final k in karisanlar) if (k.konu == konuId) k];
}

/// Soru kimliğinden soruyu getirir: hazır sınav dosyası ihtiyaç anında yüklenir.
Future<Question?> soruGetir(String soruId, Future<List<Question>> Function(int n) sinavYukle, List<Question> testSorulari) async {
  final p = soruId.split(':');
  if (p.length == 3 && p[0] == 's') {
    final n = int.tryParse(p[1]), i = int.tryParse(p[2]);
    if (n == null || i == null) return null;
    final qs = await sinavYukle(n);
    return i >= 0 && i < qs.length ? qs[i] : null;
  }
  if (p.length == 2 && p[0] == 'q') {
    final i = int.tryParse(p[1]);
    return i != null && i >= 0 && i < testSorulari.length ? testSorulari[i] : null;
  }
  return null;
}
