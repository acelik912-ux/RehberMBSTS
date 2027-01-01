import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import 'content.dart';

/// Kullanıcının notu: yazı + görseller. entryId boşsa serbest not.
class Note {
  final String id;
  String entryId;
  String text;
  List<String> images; // uygulama klasöründeki dosya adları
  final int created;
  Note({required this.id, required this.entryId, required this.text, required this.images, required this.created});

  factory Note.fromJson(Map<String, dynamic> j) => Note(
        id: j['id'] as String,
        entryId: (j['e'] ?? '') as String,
        text: (j['t'] ?? '') as String,
        images: List<String>.from(j['i'] ?? const []),
        created: (j['c'] ?? 0) as int,
      );
  Map<String, dynamic> toJson() => {'id': id, 'e': entryId, 't': text, 'i': images, 'c': created};
}

/// Ekranda basılı tutarak eklenen baloncuk not: yazı ve/veya resimler.
/// [x] sayfa genişliğinin oranı (0..1), [y] sayfa içeriğindeki konum (piksel, kaydırmayla birlikte hareket eder).
class Bubble {
  final String id;
  double x, y;
  String text;
  List<String> images;
  Bubble({required this.id, required this.x, required this.y, this.text = '', List<String>? images}) : images = images ?? [];

  factory Bubble.fromJson(Map<String, dynamic> j) => Bubble(
        id: j['id'] as String,
        x: (j['x'] as num).toDouble(),
        y: (j['y'] as num).toDouble(),
        text: (j['t'] ?? '') as String,
        images: List<String>.from(j['m'] ?? const []),
      );
  Map<String, dynamic> toJson() => {'id': id, 'x': x, 'y': y, 't': text, 'm': images};
}

/// Leitner kartı durumu.
class CardState {
  int box; // 1..5
  int due; // gün numarası (epoch gün)
  CardState(this.box, this.due);
  factory CardState.fromJson(Map<String, dynamic> j) => CardState(j['b'] as int, j['d'] as int);
  Map<String, dynamic> toJson() => {'b': box, 'd': due};
}

const boxDays = [0, 1, 3, 7, 21, 45]; // kutu -> sonraki tekrar aralığı (gün)

// ---------------- akıllı günlük çalışma: veri ----------------
// İşin bitip bitmediği eski alanlardan (read, sinav, cards, visual) okunur; aşağıdakiler yalnızca
// "hangi gün" bilgisini ve günlük çalışmaya özgü kayıtları ekler. Hepsi rehber_veri.json içinde yeni
// anahtarlar (gl, ks, yt, ga); eski dosyalarda yoktur, boş kabul edilir.

/// Bir günde yapılanlar. Soru kimlikleri: 's:<sınav>:<sıra>' hazır sınav, 't:<metin anahtarı>' madde testi/deneme sorusu.
class GunKaydi {
  final Set<String> maddeler; // açılan maddeler
  final Set<String> konular; // açılan konu sayfaları
  int kart; // değerlendirilen tekrar kartı sayısı
  final Map<String, bool> sinavCevap; // hazır sınav ekranında cevaplanan soru → doğru mu
  final Map<String, bool> soruCevap; // konu testi, madde testi, deneme, yanlış tekrarı → doğru mu
  final Set<String> bakilan; // yanlış analizinde açıklamasına bakılan ya da "öğrendim" denen soru
  final Set<String> tekrarEdilen; // zamanı gelmiş yanlış tekrarlarından bugün çözülenler
  final Set<String> eskiAlinan; // bugün günlük paydan ilk kez tekrara alınan eski yanlışlar (en fazla 15)
  final List<String> secilen; // günün konu soruları (seçildiği gibi saklanır)
  int saniye;
  bool kapandi;
  String not;

  GunKaydi({
    Set<String>? maddeler,
    Set<String>? konular,
    this.kart = 0,
    Map<String, bool>? sinavCevap,
    Map<String, bool>? soruCevap,
    Set<String>? bakilan,
    Set<String>? tekrarEdilen,
    Set<String>? eskiAlinan,
    List<String>? secilen,
    this.saniye = 0,
    this.kapandi = false,
    this.not = '',
  })  : maddeler = maddeler ?? {},
        konular = konular ?? {},
        sinavCevap = sinavCevap ?? {},
        soruCevap = soruCevap ?? {},
        bakilan = bakilan ?? {},
        tekrarEdilen = tekrarEdilen ?? {},
        eskiAlinan = eskiAlinan ?? {},
        secilen = secilen ?? [];

  static Map<String, bool> _cevaplar(Object? v) =>
      ((v as Map?) ?? const {}).map((k, x) => MapEntry(k as String, x == 1 || x == true));

  factory GunKaydi.fromJson(Map<String, dynamic> j) => GunKaydi(
        maddeler: Set<String>.from(j['m'] ?? const []),
        konular: Set<String>.from(j['kn'] ?? const []),
        kart: (j['kr'] as num?)?.toInt() ?? 0,
        sinavCevap: _cevaplar(j['s']),
        soruCevap: _cevaplar(j['q']),
        bakilan: Set<String>.from(j['y'] ?? const []),
        tekrarEdilen: Set<String>.from(j['te'] ?? const []),
        eskiAlinan: Set<String>.from(j['ea'] ?? const []),
        secilen: List<String>.from(j['sec'] ?? const []),
        saniye: (j['sn'] as num?)?.toInt() ?? 0,
        kapandi: j['kp'] == true,
        not: (j['n'] ?? '') as String,
      );

  Map<String, dynamic> toJson() => {
        if (maddeler.isNotEmpty) 'm': maddeler.toList(),
        if (konular.isNotEmpty) 'kn': konular.toList(),
        if (kart > 0) 'kr': kart,
        if (sinavCevap.isNotEmpty) 's': sinavCevap.map((k, v) => MapEntry(k, v ? 1 : 0)),
        if (soruCevap.isNotEmpty) 'q': soruCevap.map((k, v) => MapEntry(k, v ? 1 : 0)),
        if (bakilan.isNotEmpty) 'y': bakilan.toList(),
        if (tekrarEdilen.isNotEmpty) 'te': tekrarEdilen.toList(),
        if (eskiAlinan.isNotEmpty) 'ea': eskiAlinan.toList(),
        if (secilen.isNotEmpty) 'sec': secilen,
        if (saniye > 0) 'sn': saniye,
        if (kapandi) 'kp': true,
        if (not.isNotEmpty) 'n': not,
      };
}

/// Madde testi/deneme sorusunun günlük kayıttaki kimliği (Yanlışlarım'daki metin anahtarıyla aynı).
String testSoruKimligi(Question q) => 't:${qKey(q)}';

/// Konu testinde çözülen hazır sınav sorusu. Sınav cevaplarına (Store.sinav) yazılmaz: sınav yarım başlanmış görünmesin.
/// Konu testinde çözülen soru ('s:<sınav>:<sıra>' ya da madde testi 'q:<sıra>'): son cevap, günü, doğru mu.
/// [cevap] < 0: soru atlandı (konu uyuşmuyor); yanlış sayılmaz, yeniden konu sorusu olarak verilmez.
class KonuCevap {
  final int cevap, gun;
  final bool? dogru; // eski kayıtlarda yok
  const KonuCevap(this.cevap, this.gun, [this.dogru]);
  bool get atlandi => cevap < 0;
}

/// Yanlış sorunun aralıklı tekrarı (C aşaması kuralı): yanlıştan 1 gün sonra sorulur; tekrar da yanlışsa
/// 3 gün, o da yanlışsa 7 gün sonra (sonrakiler 7 günde bir). Tekrarda doğru cevap döngüyü tamamlar.
const yanlisAraliklari = [1, 3, 7];

class YanlisTekrar {
  final int basamak; // 0, 1, 2: sıradaki aralık 1, 3, 7 gün; 3 = döngü tamamlandı
  final int vade; // gün numarası
  /// Eski (C aşamasından önceki) yanlış: günlük paydan tekrara alındı, henüz ilk kez sorulmadı. İlk cevapla düşer;
  /// sonrası olağan 1–3–7 döngüsüdür.
  final bool eski;
  const YanlisTekrar(this.basamak, this.vade, {this.eski = false});
  bool get tamam => basamak >= yanlisAraliklari.length;
}

/// Cevaptan sonra tekrar durumunun yeni hâli; null: tekrar kaydı gerekmez.
/// - Kaydı olmayan soru yanlışsa plan açılır (1 gün sonra).
/// - Zamanı gelmemiş plan, cevap ne olursa olsun değişmez (bilerek yeniden çözmek planı bozmaz, ikinci plan açılmaz).
/// - Zamanı gelince doğru cevap döngüyü tamamlar; yanlış cevap bir sonraki aralığa geçer (1 → 3 → 7 → 7 …).
/// - Tamamlanmış soru yeniden yanlış cevaplanırsa aynı kayıtta yeni döngü başlar.
YanlisTekrar? yanlisTekrarSonraki(YanlisTekrar? eski, bool dogru, int bugun) {
  if (eski == null || eski.tamam) return dogru ? eski : YanlisTekrar(0, bugun + yanlisAraliklari[0]);
  if (eski.vade > bugun) return eski;
  if (dogru) return YanlisTekrar(yanlisAraliklari.length, bugun);
  final b = math.min(eski.basamak + 1, yanlisAraliklari.length - 1);
  return YanlisTekrar(b, bugun + yanlisAraliklari[b]);
}

String qKey(Question q) => q.text.length > 70 ? q.text.substring(0, 70) : q.text;

int today() => DateTime.now().difference(DateTime(2024)).inDays;

/// Tüm kişisel veriler tek bir JSON dosyasında, görseller "gorseller" klasöründe tutulur.
class Store extends ChangeNotifier {
  late Directory dir;
  late Directory imgDir;
  final List<Note> notes = [];
  final Map<String, Entry> custom = {}; // kullanıcının eklediği maddeler
  final Map<String, String> overrides = {}; // düzenlenen hazır madde metinleri
  final Map<String, CardState> cards = {};
  final Set<String> favorites = {};
  final Set<String> read = {};
  final Map<String, int> quizWrong = {}; // soru metni hash -> yanlış sayısı
  final List<String> history = [];
  double ttsRate = 0.5;
  String ttsVoice = ''; // '' = otomatik (erkek sesi aranır)
  bool remindOn = false;
  int remindH = 20, remindM = 30;
  final List<DenemeResult> denemeler = [];
  final Map<int, List<int>> sinav = {}; // hazır sınav no -> cevaplar (-1 boş, 0-4 şık, 9 boş bırakıldı)
  final Map<String, List<String>> attach = {}; // yer anahtarı (ör. e:abdest, d:bs-selam-1) -> eklenen resim dosyaları
  final Map<String, List<Bubble>> bubbles = {}; // sayfa anahtarı (ör. e:abdest, home) -> baloncuk notlar
  final Map<String, CardState> dilCards = {}; // 'satırId|dilNo' -> aralıklı tekrar kartı
  final Map<String, bool> visual = {}; // kapalı şema kutusu / saray durağı -> bildim mi
  // akıllı günlük çalışma (yeni alanlar; eski dosyalarda yok)
  final Map<int, GunKaydi> gunluk = {}; // gün numarası -> o gün yapılanlar
  final Map<String, KonuCevap> konuCevap = {}; // konu testinde çözülen hazır sınav sorusu -> son cevap
  final Map<String, YanlisTekrar> yanlisTekrar = {}; // yanlış soru -> 1-3-7 gün tekrar basamağı
  int gunlukHedef = 180; // dakika
  int? gunlukBaslangic; // günlük rotanın ilk açıldığı gün (öncesi "kayıt yok", geciken sayılmaz)
  /// Eski (C aşamasından önceki) yanlışların düzeni: 0 hiç, 1 v0.1.137–138'in tek seferlik tarihli planı,
  /// 2 sıra (kuyruk): [eskiKuyruk]'tan her çalışma günü en fazla 15 soru tekrara girer.
  int eskiYanlisDuzeni = 0;
  bool get eskiYanlislarPlanlandi => eskiYanlisDuzeni >= 2;
  set eskiYanlislarPlanlandi(bool v) => eskiYanlisDuzeni = v ? 2 : 0;
  final List<String> eskiKuyruk = []; // tekrara girmeyi bekleyen eski yanlışlar, sırayla
  // veri dosyası koruması
  VeriSorunu? veriSorunu; // açılışta veri dosyası okunamadıysa (kullanıcı seçim yapana kadar)
  bool kayitKapali = false; // okunamayan dosya kenara alınamadıysa hiçbir kayıt yazılmaz (üstüne yazılmasın)

  File get _file => File('${dir.path}/rehber_veri.json');

  Future<void> load() async {
    dir = await getApplicationDocumentsDirectory();
    imgDir = Directory('${dir.path}/gorseller');
    if (!imgDir.existsSync()) imgDir.createSync(recursive: true);
    dosyadanYukle();
  }

  // ---------------- veri dosyası koruması ----------------
  // Açılışta dosya okunabilirse günde bir kopyası otomatik_yedek/rehber_veri-YYYYAAGG.json olarak saklanır (son 7 gün).
  // Okunamazsa: dosya silinmez, üstüne yazılmaz; rehber_veri.bozuk-<tarih-saat>.json adıyla kenara alınır, o ana
  // kadarki otomatik yedekler otomatik_yedek/bozulma-<tarih-saat>/ klasörüne taşınır (kendiliğinden silinmez),
  // okunabilenler kullanıcıya kurtarma seçeneği olarak sunulur. Seçim yapılana kadar her açılışta yeniden sorulur.
  static const otomatikYedekGun = 7;
  static final _gunlukYedekAdi = RegExp(r'^rehber_veri-\d{8}\.json$');
  Directory get _yedekDir => Directory('${dir.path}/otomatik_yedek');

  static String _iki(int x) => x.toString().padLeft(2, '0');
  static String _gun8(DateTime t) => '${t.year}${_iki(t.month)}${_iki(t.day)}';
  static String _damga(DateTime t) => '${_gun8(t)}-${_iki(t.hour)}${_iki(t.minute)}${_iki(t.second)}';
  static String _ad(FileSystemEntity f) => f.uri.pathSegments.lastWhere((x) => x.isNotEmpty);

  /// [dir] içindeki veri dosyasını okur (testler [simdi] verebilir).
  void dosyadanYukle([DateTime? simdi]) {
    simdi ??= DateTime.now();
    veriSorunu = null;
    kayitKapali = false;
    if (_file.existsSync()) {
      Object? hata;
      try {
        _fromJson(jsonDecode(_file.readAsStringSync()) as Map<String, dynamic>);
      } catch (e) {
        hata = e;
      }
      if (hata != null) {
        debugPrint('veri okunamadı: $hata');
        _fromJson(const {}); // yarım okunmuş veriyle devam edilmez
        _bozukDosyayiKoru(simdi, '$hata');
        return;
      }
      _gunlukYedekAl(simdi);
    }
    veriSorunu = _cozulmemisSorun();
  }

  void _gunlukYedekAl(DateTime simdi) {
    try {
      final d = _yedekDir..createSync(recursive: true);
      final f = File('${d.path}/rehber_veri-${_gun8(simdi)}.json');
      if (!f.existsSync()) _file.copySync(f.path);
      final l = d.listSync().whereType<File>().where((x) => _gunlukYedekAdi.hasMatch(_ad(x))).toList()
        ..sort((a, b) => _ad(b).compareTo(_ad(a)));
      for (final x in l.skip(otomatikYedekGun)) {
        x.deleteSync();
      }
    } catch (e) {
      debugPrint('otomatik yedek alınamadı: $e');
    }
  }

  void _bozukDosyayiKoru(DateTime simdi, String hata) {
    final ts = _damga(simdi);
    final kopya = File('${dir.path}/rehber_veri.bozuk-$ts.json');
    var tasindi = false, kopyalandi = false;
    try {
      _file.renameSync(kopya.path);
      tasindi = true;
    } catch (_) {
      try {
        _file.copySync(kopya.path);
        kopyalandi = true;
      } catch (_) {}
    }
    kayitKapali = !tasindi; // dosya yerinde kaldıysa üstüne hiçbir şey yazılmaz
    try {
      final k = Directory('${_yedekDir.path}/bozulma-$ts')..createSync(recursive: true);
      if (_yedekDir.existsSync()) {
        for (final f in _yedekDir.listSync().whereType<File>()) {
          if (_gunlukYedekAdi.hasMatch(_ad(f))) f.renameSync('${k.path}/${_ad(f)}');
        }
      }
      final tmp = File('${_file.path}.tmp');
      if (tmp.existsSync()) tmp.copySync('${k.path}/rehber_veri-son-yazim.json');
      File('${k.path}/bilgi.txt').writeAsStringSync('${tasindi || kopyalandi ? _ad(kopya) : ''}\n${hata.replaceAll('\n', ' ')}\n');
    } catch (e) {
      debugPrint('bozulma klasörü hazırlanamadı: $e');
    }
    veriSorunu = _cozulmemisSorun() ?? VeriSorunu(ts, tasindi || kopyalandi ? kopya.path : null, const [], hata);
  }

  /// Seçim yapılmamış (çözüldü işareti olmayan) en yeni bozulma kaydı.
  VeriSorunu? _cozulmemisSorun() {
    try {
      if (!_yedekDir.existsSync()) return null;
      final l = _yedekDir.listSync().whereType<Directory>().where((d) => _ad(d).startsWith('bozulma-') && !File('${d.path}/cozuldu').existsSync()).toList()
        ..sort((a, b) => _ad(b).compareTo(_ad(a)));
      if (l.isEmpty) return null;
      final k = l.first;
      final ts = _ad(k).substring('bozulma-'.length);
      final bilgi = File('${k.path}/bilgi.txt');
      final satir = bilgi.existsSync() ? bilgi.readAsLinesSync() : const <String>[];
      final kopya = satir.isNotEmpty && satir.first.isNotEmpty && File('${dir.path}/${satir.first}').existsSync() ? '${dir.path}/${satir.first}' : null;
      final adaylar = k.listSync().whereType<File>().where((f) => _ad(f).endsWith('.json')).map(_aday).whereType<KurtarmaAdayi>().toList()
        ..sort((a, b) => b.zaman.compareTo(a.zaman));
      return VeriSorunu(ts, kopya, adaylar, satir.length > 1 ? satir[1] : '');
    } catch (e) {
      debugPrint('bozulma kaydı okunamadı: $e');
      return null;
    }
  }

  /// Okunabilen bir yedek dosyası (değilse null) ve içindekilerin kısa özeti.
  static KurtarmaAdayi? _aday(File f) {
    try {
      final t = Store()..replaceAllSync(jsonDecode(f.readAsStringSync()) as Map<String, dynamic>);
      final ozet = '${t.read.length} madde okundu · ${t.sinav.length} sınav · ${t.cards.length} kart · ${t.notes.length} not';
      return KurtarmaAdayi(f, f.lastModifiedSync(), ozet);
    } catch (_) {
      return null;
    }
  }

  /// Ayarlar › Yedekle için: okunabilen otomatik yedekler (günlükler ve bozulma klasörlerindekiler), yeniden eskiye.
  List<KurtarmaAdayi> otomatikYedekler() {
    try {
      if (!_yedekDir.existsSync()) return const [];
      return _yedekDir.listSync(recursive: true).whereType<File>().where((f) => _ad(f).endsWith('.json')).map(_aday).whereType<KurtarmaAdayi>().toList()
        ..sort((a, b) => b.zaman.compareTo(a.zaman));
    } catch (_) {
      return const [];
    }
  }

  /// Yedekten geri yükler. Yedek okunamazsa false döner ve hiçbir şey değişmez. Şu anki dosya (varsa) önce
  /// rehber_veri.geri-yukleme-oncesi-<tarih-saat>.json olarak saklanır.
  Future<bool> yedektenKurtar(File f, [DateTime? simdi]) async {
    final Map<String, dynamic> j;
    try {
      j = jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
      Store().replaceAllSync(j); // önce ayrı bir yerde dene
    } catch (e) {
      debugPrint('yedek okunamadı: $e');
      return false;
    }
    try {
      if (_file.existsSync()) _file.copySync('${dir.path}/rehber_veri.geri-yukleme-oncesi-${_damga(simdi ?? DateTime.now())}.json');
    } catch (e) {
      debugPrint('geri yükleme öncesi kopya alınamadı: $e');
      return false; // şu anki dosya korunamıyorsa üstüne yazılmaz
    }
    _fromJson(j);
    kayitKapali = false;
    _sorunCozuldu();
    await save();
    return true;
  }

  /// Kurtarmadan vazgeçip boş verilerle devam. Okunamayan dosyanın kopyası saklandıysa kayıt açılır; saklanamadıysa
  /// kapalı kalır (dosyanın üstüne yazılmaz).
  void bosVerilerleDevam() {
    if (veriSorunu?.bozukKopya != null) kayitKapali = false;
    _sorunCozuldu();
  }

  void _sorunCozuldu() {
    final s = veriSorunu;
    if (s != null) {
      try {
        File('${_yedekDir.path}/bozulma-${s.zaman}/cozuldu').writeAsStringSync('${DateTime.now()}');
      } catch (_) {}
    }
    veriSorunu = null;
    notifyListeners();
  }

  void _fromJson(Map<String, dynamic> j) {
    notes
      ..clear()
      ..addAll((j['notes'] as List? ?? []).map((e) => Note.fromJson(e as Map<String, dynamic>)));
    custom
      ..clear()
      ..addEntries((j['custom'] as List? ?? []).map((e) {
        final en = Entry.fromJson(e as Map<String, dynamic>, custom: true);
        return MapEntry(en.id, en);
      }));
    overrides
      ..clear()
      ..addAll(Map<String, String>.from(j['overrides'] ?? const {}));
    cards
      ..clear()
      ..addAll((j['cards'] as Map? ?? {}).map((k, v) => MapEntry(k as String, CardState.fromJson(v as Map<String, dynamic>))));
    favorites
      ..clear()
      ..addAll(List<String>.from(j['fav'] ?? const []));
    read
      ..clear()
      ..addAll(List<String>.from(j['read'] ?? const []));
    quizWrong
      ..clear()
      ..addAll(Map<String, int>.from(j['qw'] ?? const {}));
    history
      ..clear()
      ..addAll(List<String>.from(j['hist'] ?? const []));
    ttsRate = (j['tts'] as num?)?.toDouble() ?? 0.5;
    ttsVoice = (j['ttsv'] as String?) ?? '';
    final rem = (j['rem'] as Map?) ?? const {};
    remindOn = rem['on'] == true;
    remindH = (rem['h'] as num?)?.toInt() ?? 20;
    remindM = (rem['m'] as num?)?.toInt() ?? 30;
    denemeler
      ..clear()
      ..addAll((j['dnm'] as List? ?? []).map((e) => DenemeResult.fromJson(e as Map<String, dynamic>)));
    sinav
      ..clear()
      ..addAll(((j['snv'] as Map?) ?? const {}).map((k, v) => MapEntry(int.parse(k as String), [for (final x in v as List) (x as num).toInt()])));
    dilCards
      ..clear()
      ..addAll(((j['wc'] as Map?) ?? const {}).map((k, v) => MapEntry(k as String, CardState.fromJson(v as Map<String, dynamic>))));
    attach
      ..clear()
      ..addAll(((j['att'] as Map?) ?? const {}).map((k, v) => MapEntry(k as String, List<String>.from(v as List))));
    bubbles
      ..clear()
      ..addAll(((j['bb'] as Map?) ?? const {}).map((k, v) => MapEntry(k as String, (v as List).map((e) => Bubble.fromJson(e as Map<String, dynamic>)).toList())));
    visual
      ..clear()
      ..addAll(((j['vk'] as Map?) ?? const {}).map((k, v) => MapEntry(k as String, v == true)));
    // Yeni alanlar: biri bozuk olsa bile eski veriler ve öteki alanlar yüklenir.
    gunluk.clear();
    konuCevap.clear();
    yanlisTekrar.clear();
    gunlukHedef = 180;
    gunlukBaslangic = null;
    eskiYanlisDuzeni = 0;
    eskiKuyruk.clear();
    _guvenli(() => gunluk.addAll(((j['gl'] as Map?) ?? const {})
        .map((k, v) => MapEntry(int.parse(k as String), GunKaydi.fromJson(Map<String, dynamic>.from(v as Map))))));
    _guvenli(() => konuCevap.addAll(((j['ks'] as Map?) ?? const {}).map((k, v) {
          final l = v as List;
          return MapEntry(k as String, KonuCevap((l[0] as num).toInt(), (l[1] as num).toInt(), l.length > 2 ? l[2] == 1 || l[2] == true : null));
        })));
    _guvenli(() => yanlisTekrar.addAll(((j['yt'] as Map?) ?? const {}).map((k, v) {
          final l = v as List;
          return MapEntry(k as String, YanlisTekrar((l[0] as num).toInt(), (l[1] as num).toInt(), eski: l.length > 2 && l[2] == 1));
        })));
    _guvenli(() {
      final ga = (j['ga'] as Map?) ?? const {};
      gunlukHedef = (ga['h'] as num?)?.toInt() ?? 180;
      gunlukBaslangic = (ga['b'] as num?)?.toInt();
      final e = ga['e'];
      eskiYanlisDuzeni = e == true ? 1 : (e as num?)?.toInt() ?? 0;
    });
    _guvenli(() => eskiKuyruk.addAll(List<String>.from((j['ek'] as List?) ?? const [])));
  }

  static void _guvenli(void Function() f) {
    try {
      f();
    } catch (e) {
      debugPrint('günlük çalışma verisi okunamadı: $e');
    }
  }

  Map<String, dynamic> toJson() => {
        'v': 1,
        'notes': notes.map((n) => n.toJson()).toList(),
        'custom': custom.values.map((e) => e.toJson()).toList(),
        'overrides': overrides,
        'cards': cards.map((k, v) => MapEntry(k, v.toJson())),
        'fav': favorites.toList(),
        'read': read.toList(),
        'qw': quizWrong,
        'hist': history,
        'tts': ttsRate,
        'ttsv': ttsVoice,
        'rem': {'on': remindOn, 'h': remindH, 'm': remindM},
        'dnm': denemeler.map((d) => d.toJson()).toList(),
        'snv': {for (final e in sinav.entries) '${e.key}': e.value},
        'vk': visual,
        'att': attach,
        'bb': bubbles.map((k, v) => MapEntry(k, v.map((b) => b.toJson()).toList())),
        'wc': dilCards.map((k, v) => MapEntry(k, v.toJson())),
        if (gunluk.isNotEmpty) 'gl': {for (final e in gunluk.entries) '${e.key}': e.value.toJson()},
        if (konuCevap.isNotEmpty) 'ks': konuCevap.map((k, v) => MapEntry(k, [v.cevap, v.gun, if (v.dogru != null) v.dogru! ? 1 : 0])),
        if (yanlisTekrar.isNotEmpty) 'yt': yanlisTekrar.map((k, v) => MapEntry(k, [v.basamak, v.vade, if (v.eski) 1])),
        if (gunlukHedef != 180 || gunlukBaslangic != null || eskiYanlisDuzeni > 0)
          'ga': {'h': gunlukHedef, if (gunlukBaslangic != null) 'b': gunlukBaslangic, if (eskiYanlisDuzeni > 0) 'e': eskiYanlisDuzeni},
        if (eskiKuyruk.isNotEmpty) 'ek': eskiKuyruk,
      };

  Future<void> _sonYazma = Future.value();

  /// Testler için: önceki bir test bölgesinde yarım kalmış yazma zinciri yeni kayıtları bekletmesin.
  @visibleForTesting
  void kayitSirasiniSifirla() => _sonYazma = Future.value();

  /// Kayıtlar sırayla yazılır: üst üste gelen iki kayıt aynı geçici dosyaya aynı anda yazıp
  /// veri dosyasını bozmasın. Her yazım o anki son durumu yazar.
  Future<void> save() {
    if (kayitKapali) return Future.value();
    final f = _sonYazma.then((_) => _yaz());
    _sonYazma = f.then((_) {}, onError: (Object e) => debugPrint('veri yazılamadı: $e'));
    return f;
  }

  Future<void> _yaz() async {
    final tmp = File('${_file.path}.tmp');
    await tmp.writeAsString(jsonEncode(toJson()));
    await tmp.rename(_file.path);
    notifyListeners();
  }

  // ---------------- maddeler ----------------
  Entry? resolve(Content c, String id) {
    final e = custom[id] ?? c.entries[id];
    if (e == null) return null;
    final o = overrides[id];
    return o == null ? e : e.copyWith(body: o);
  }

  List<Entry> allEntries(Content c) => [
        ...c.entries.values.map((e) => resolve(c, e.id)!),
        ...custom.values,
      ];

  void visit(String id) {
    read.add(id);
    gunKaydi().maddeler.add(id);
    history.remove(id);
    history.insert(0, id);
    if (history.length > 30) history.removeLast();
    save();
  }

  Future<void> saveCustom(Entry e) async {
    custom[e.id] = e;
    await save();
  }

  Future<void> deleteCustom(String id) async {
    custom.remove(id);
    cards.remove(id);
    await save();
  }

  Future<void> setOverride(String id, String? body) async {
    if (body == null) {
      overrides.remove(id);
    } else {
      overrides[id] = body;
    }
    await save();
  }

  void toggleFav(String id) {
    favorites.contains(id) ? favorites.remove(id) : favorites.add(id);
    save();
  }

  // ---------------- notlar ----------------
  List<Note> notesFor(String entryId) => notes.where((n) => n.entryId == entryId).toList()
    ..sort((a, b) => b.created.compareTo(a.created));

  File imageFile(String name) => File('${imgDir.path}/$name');

  /// Klavyeden (Gboard vb.) veya panodan gelen resim baytlarını kaydeder.
  Future<String> importBytes(List<int> bytes, [String ext = '.png']) async {
    final name = 'g${DateTime.now().microsecondsSinceEpoch}$ext';
    await imageFile(name).writeAsBytes(bytes);
    return name;
  }

  void addBubble(String page, Bubble b) {
    bubbles.putIfAbsent(page, () => []).add(b);
    save();
  }

  Future<void> removeBubble(String page, Bubble b) async {
    // Kimliğe göre sil: ekran yeniden kurulduğunda nesne örneği değişmiş olsa bile kayıt kalkar.
    bubbles[page]?.removeWhere((item) => item.id == b.id);
    if (bubbles[page]?.isEmpty ?? false) bubbles.remove(page);
    await save();
  }

  void attachImage(String slot, String name) {
    attach.putIfAbsent(slot, () => []).add(name);
    save();
  }

  void detachImage(String slot, String name) {
    attach[slot]?.remove(name);
    if (attach[slot]?.isEmpty ?? false) attach.remove(slot);
    save();
  }

  Future<String> importImage(String path) async {
    final ext = path.contains('.') ? path.substring(path.lastIndexOf('.')) : '.jpg';
    final name = 'g${DateTime.now().microsecondsSinceEpoch}$ext';
    await File(path).copy(imageFile(name).path);
    return name;
  }

  Future<void> upsertNote(Note n) async {
    notes.removeWhere((x) => x.id == n.id);
    notes.add(n);
    await save();
  }

  Future<void> deleteNote(Note n) async {
    notes.removeWhere((x) => x.id == n.id);
    for (final i in n.images) {
      final f = imageFile(i);
      if (f.existsSync()) f.deleteSync();
    }
    await save();
  }

  /// Bir maddeye bağlı ilk kullanıcı görseli (çağrışım resmi).
  String? cueImage(String entryId) {
    for (final n in notesFor(entryId)) {
      if (n.images.isNotEmpty) return n.images.first;
    }
    return null;
  }

  // ---------------- tekrar kartları ----------------
  bool inCards(String id) => cards.containsKey(id);

  void addCard(String id) {
    cards.putIfAbsent(id, () => CardState(1, today()));
    save();
  }

  void addCards(Iterable<String> ids) {
    for (final id in ids) {
      cards.putIfAbsent(id, () => CardState(1, today()));
    }
    save();
  }

  /// Görsel yoklamada (kapalı şema, saray) bir kutuyu işaretler; bilinmeyen madde tekrar kartlarına girer.
  void markVisual(String key, bool known, String entryId) {
    visual[key] = known;
    if (!known && entryId.isNotEmpty) {
      cards.putIfAbsent(entryId, () => CardState(1, today()));
    }
    save();
  }

  /// Dil satırında bir dili işaretler (dil: 0 Boşnakça, 1 İngilizce, 2 Arapça). Bilinmeyen tekrar kartına girer.
  void dilMark(String id, int dil, bool known) {
    visual['dl:$id:$dil'] = known;
    if (!known) dilCards.putIfAbsent('$id|$dil', () => CardState(1, today()));
    save();
  }

  List<String> dueDil() {
    final t = today();
    final l = dilCards.entries.where((e) => e.value.due <= t).map((e) => e.key).toList();
    l.sort((a, b) => dilCards[a]!.box.compareTo(dilCards[b]!.box));
    return l;
  }

  void dilGrade(String key, bool known) {
    final c = dilCards[key];
    if (c == null) return;
    c.box = known ? (c.box + 1).clamp(1, 5) : 1;
    c.due = today() + (known ? boxDays[c.box] : 0);
    final p = key.split('|');
    visual['dl:${p[0]}:${p[1]}'] = known;
    save();
  }

  void removeCard(String id) {
    cards.remove(id);
    save();
  }

  /// İçerikten kaldırılan maddelere ait kart ve favorileri temizler (notlar korunur).
  void prune(bool Function(String id) exists) {
    final before = cards.length + favorites.length;
    cards.removeWhere((id, _) => !exists(id));
    favorites.removeWhere((id) => !exists(id));
    if (cards.length + favorites.length != before) save();
  }

  List<String> dueCards() {
    final t = today();
    final l = cards.entries.where((e) => e.value.due <= t).map((e) => e.key).toList();
    l.sort((a, b) => cards[a]!.box.compareTo(cards[b]!.box));
    return l;
  }

  void grade(String id, bool known) {
    final c = cards[id];
    if (c == null) return;
    c.box = known ? (c.box + 1).clamp(1, 5) : 1;
    c.due = today() + (known ? boxDays[c.box] : 0);
    gunKaydi().kart++;
    save();
  }

  // ---------------- ayarlar ----------------
  /// Ana ekrandaki Dil sekmesi gizli mi (Ayarlar). Ayrı alan yerine visual içinde: veri biçimi değişmez.
  bool get dilGizli => visual['ayar:dil_gizli'] == true;
  set dilGizli(bool v) {
    if (v) {
      visual['ayar:dil_gizli'] = true;
    } else {
      visual.remove('ayar:dil_gizli');
    }
    notifyListeners(); // ekran dosya yazımını beklemeden güncellensin
    save();
  }

  // ---------------- konu haritası ----------------
  /// Kullanıcının konuya elle verdiği durum: 'c' çalışılıyor, 'o' öğrenildi, 't' tekrar gerekiyor; null = otomatik.
  /// Ayrı alan yerine visual içinde (kd:<konu>:<durum>): veri biçimi değişmez, eski sürümler yok sayar.
  String? konuDurumKaydi(String konuId) {
    for (final d in const ['t', 'o', 'c']) {
      if (visual['kd:$konuId:$d'] == true) return d;
    }
    return null;
  }

  void konuDurumKaydet(String konuId, String? d) {
    for (final x in const ['c', 'o', 't']) {
      visual.remove('kd:$konuId:$x');
    }
    if (d != null) visual['kd:$konuId:$d'] = true;
    notifyListeners(); // ekran dosya yazımını beklemeden güncellensin
    save();
  }

  // ---------------- test ----------------
  /// Yanlış (ya da bilinmeyen) sorunun konusu tekrar kartlarına girer; true: yeni eklendi.
  bool yanlisKonu(String entryId) {
    if (entryId.isEmpty || cards.containsKey(entryId)) return false;
    cards[entryId] = CardState(1, today());
    return true;
  }

  void markQuiz(Question q, bool right) {
    final k = qKey(q);
    gunKaydi().soruCevap[testSoruKimligi(q)] = right;
    yanlisTekrarIsle(testSoruKimligi(q), right);
    if (right) {
      if (quizWrong.containsKey(k)) quizWrong[k] = (quizWrong[k]! - 1).clamp(0, 99);
      if (quizWrong[k] == 0) quizWrong.remove(k);
    } else {
      quizWrong[k] = (quizWrong[k] ?? 0) + 1;
      yanlisKonu(q.entryId);
    }
    save();
  }

  /// Hazır (ÖSYM tarzı) sınavda "öğrendim" denip Yanlışlarım'dan çıkarılan soru.
  bool sinavOgrenildi(int n, int i) => visual['sy:$n:$i'] == true;
  void sinavOgrendim(int n, int i) {
    visual['sy:$n:$i'] = true;
    gunKaydi().bakilan.add('s:$n:$i');
    save();
  }

  bool isWrongBefore(Question q) => quizWrong.containsKey(qKey(q));

  /// Yanlışlarım'da "öğrendim" denen test sorusu listeden çıkar.
  void testOgrendim(Question q) {
    quizWrong.remove(qKey(q));
    gunKaydi().bakilan.add(testSoruKimligi(q));
    save();
  }

  /// Deneme sonucunu kaydeder; yanlış ve boş soruları "Yanlışlarım"a ekler.
  Future<void> addDeneme(DenemeResult d, List<Question> qs, List<int?> answers) async {
    final g = gunKaydi();
    for (var i = 0; i < qs.length; i++) {
      final k = qKey(qs[i]);
      g.soruCevap[testSoruKimligi(qs[i])] = answers[i] == qs[i].answer;
      yanlisTekrarIsle(testSoruKimligi(qs[i]), answers[i] == qs[i].answer);
      if (answers[i] == qs[i].answer) {
        if (quizWrong.containsKey(k)) quizWrong[k] = (quizWrong[k]! - 1).clamp(0, 99);
        if (quizWrong[k] == 0) quizWrong.remove(k);
      } else {
        quizWrong[k] = (quizWrong[k] ?? 0) + 1;
        yanlisKonu(qs[i].entryId);
      }
    }
    denemeler.insert(0, d);
    if (denemeler.length > 50) denemeler.removeLast();
    await save();
  }

  // ---------------- akıllı günlük çalışma ----------------
  /// Ekranlar, bellekte güncellenen günlük çalışma verisini yeniden çizsin.
  void degisiklikBildir() => notifyListeners();

  /// O günün kaydı (yoksa açılır).
  GunKaydi gunKaydi([int? gun]) => gunluk.putIfAbsent(gun ?? today(), () => GunKaydi());

  /// Günlük rota ilk açıldığında çağrılır; öncesindeki günler geciken sayılmaz.
  void gunlukBaslat([int? gun]) {
    if (gunlukBaslangic != null) return;
    gunlukBaslangic = gun ?? today();
    save();
  }

  void gunlukHedefKaydet(int dakika) {
    gunlukHedef = dakika.clamp(30, 900);
    notifyListeners();
    save();
  }

  void gunlukKonuAcildi(String konuId) {
    gunKaydi().konular.add(konuId);
    save();
  }

  /// Hazır sınav ekranında cevaplanan soru (çağıran kaydeder).
  void gunlukSinavCevap(int n, int i, bool dogru) => gunKaydi().sinavCevap['s:$n:$i'] = dogru;

  void gunlukBakildi(String soruId) {
    gunKaydi().bakilan.add(soruId);
    save();
  }

  /// Konu testinde çözülen soru: konuCevap'a (son cevap, gün, doğru mu) yazılır; sınav cevaplarına yazılmaz.
  /// Hazır sınav sorusu ('s:') ayrıca günlük kayda ve yanlış tekrarına işlenir. Madde testi sorusu ('q:<sıra>')
  /// bunları markQuiz ile ('t:' kimliğiyle) zaten aldığı için burada yalnızca cevap kaydı tutulur.
  void konuCevapKaydet(String soruId, int cevap, bool dogru) {
    konuCevap[soruId] = KonuCevap(cevap, today(), dogru);
    if (soruId.startsWith('s:')) {
      gunKaydi().soruCevap[soruId] = dogru;
      yanlisTekrarIsle(soruId, dogru);
    }
    notifyListeners();
    save();
  }

  /// Konusu uyuşmadığı için atlanan soru: yanlış sayılmaz, yanlış tekrarına girmez, yeniden konu sorusu olarak verilmez.
  /// Daha önce cevaplanmışsa cevabı korunur.
  void konuSorusuAtla(String soruId) {
    if (konuCevap[soruId]?.atlandi == false) return;
    konuCevap[soruId] = KonuCevap(-1, today());
    notifyListeners();
    save();
  }

  /// Yanlış sorunun 1-3-7 gün tekrarını cevaba göre ilerletir ya da başa alır (çağıran kaydeder).
  void yanlisTekrarIsle(String soruId, bool dogru, [int? gun]) {
    final g = gun ?? today();
    final eski = yanlisTekrar[soruId];
    if (eski != null && !eski.tamam && eski.vade <= g) gunKaydi(g).tekrarEdilen.add(soruId);
    final yeni = yanlisTekrarSonraki(eski, dogru, g);
    if (yeni == null) {
      yanlisTekrar.remove(soruId);
    } else {
      yanlisTekrar[soruId] = yeni;
    }
  }

  void gunuKapat(String not) {
    final g = gunKaydi();
    g.kapandi = true;
    g.not = not;
    notifyListeners();
    save();
  }

  // ---------------- yedek ----------------
  @visibleForTesting
  void replaceAllSync(Map<String, dynamic> j) => _fromJson(j);

  /// Validates backup data using an isolated Store without touching the live instance.
  static void validateBackupData(Map<String, dynamic> j) => Store()._fromJson(j);

  /// Restores the in-memory snapshot after a failed backup transaction.
  void restoreInMemorySnapshot(Map<String, dynamic> j) => _fromJson(j);

  Future<void> replaceAll(Map<String, dynamic> j) async {
    _fromJson(j);
    await save();
  }
}

/// Açılışta veri dosyası okunamadı: ne yapıldığı ve kurtarma seçenekleri.
class VeriSorunu {
  final String zaman; // YYYYAAGG-SSDDss
  final String? bozukKopya; // okunamayan dosyanın saklandığı yol; null: kenara alınamadı
  final List<KurtarmaAdayi> adaylar; // okunabilen yedekler, yeniden eskiye
  final String hata;
  const VeriSorunu(this.zaman, this.bozukKopya, this.adaylar, this.hata);
}

class KurtarmaAdayi {
  final File dosya;
  final DateTime zaman;
  final String ozet;
  const KurtarmaAdayi(this.dosya, this.zaman, this.ozet);
}

/// Bir deneme sınavının özeti. [areas]: alan -> [doğru, yanlış, boş]
class DenemeResult {
  final int time; // millisecondsSinceEpoch
  final int seconds; // harcanan süre
  final Map<String, List<int>> areas;
  DenemeResult(this.time, this.seconds, this.areas);

  int _sum(int i) => areas.values.fold(0, (a, v) => a + v[i]);
  int get right => _sum(0);
  int get wrong => _sum(1);
  int get empty => _sum(2);
  int get total => right + wrong + empty;

  factory DenemeResult.fromJson(Map<String, dynamic> j) => DenemeResult(
        (j['t'] as num).toInt(),
        (j['s'] as num?)?.toInt() ?? 0,
        (j['a'] as Map).map((k, v) => MapEntry(k as String, (v as List).map((x) => (x as num).toInt()).toList())),
      );
  Map<String, dynamic> toJson() => {'t': time, 's': seconds, 'a': areas};
}
