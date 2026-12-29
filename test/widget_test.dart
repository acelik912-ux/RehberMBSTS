import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:rehber_mbsts/screens/sinavlar_screen.dart';
import 'package:rehber_mbsts/app_state.dart';
import 'package:rehber_mbsts/content.dart';
import 'package:rehber_mbsts/reminder.dart';
import 'package:rehber_mbsts/screens/area_screen.dart';
import 'package:rehber_mbsts/screens/cards_screen.dart';
import 'package:rehber_mbsts/screens/deneme_screen.dart';
import 'package:rehber_mbsts/screens/entry_screen.dart';
import 'package:rehber_mbsts/dil.dart';
import 'package:rehber_mbsts/hafiza.dart';
import 'package:rehber_mbsts/screens/dil_screen.dart';
import 'package:rehber_mbsts/screens/dil_tani_screen.dart';
import 'package:rehber_mbsts/screens/resimli_screen.dart';
import 'package:rehber_mbsts/screens/home_screen.dart';
import 'package:rehber_mbsts/screens/gorsel_soru_screen.dart';
import 'package:rehber_mbsts/screens/kapali_sema_screen.dart';
import 'package:rehber_mbsts/screens/saray_screen.dart';
import 'package:rehber_mbsts/screens/notebook_screen.dart';
import 'package:rehber_mbsts/screens/quiz_screen.dart';
import 'package:rehber_mbsts/screens/settings_screen.dart';
import 'package:rehber_mbsts/screens/tahta_screen.dart';
import 'package:rehber_mbsts/terim.dart';
import 'package:rehber_mbsts/screens/vhki_screen.dart';
import 'package:rehber_mbsts/vhki.dart';
import 'package:rehber_mbsts/kaynaklar.dart';
import 'package:rehber_mbsts/plan.dart';
import 'package:rehber_mbsts/tablolar.dart';
import 'package:rehber_mbsts/baglanti.dart';
import 'package:rehber_mbsts/screens/baglanti_screen.dart';
import 'package:rehber_mbsts/screens/backup_screen.dart';
import 'package:rehber_mbsts/screens/hadis_ornek_screen.dart';
import 'package:rehber_mbsts/screens/plan_screen.dart';
import 'package:rehber_mbsts/screens/kaynaklar_screen.dart';
import 'package:rehber_mbsts/screens/tablolar_screen.dart';
import 'package:rehber_mbsts/store.dart';
import 'package:rehber_mbsts/tts.dart';
import 'package:rehber_mbsts/widgets/alan_gorseli.dart';
import 'package:rehber_mbsts/widgets/not_katman.dart';
import 'package:rehber_mbsts/widgets/player_bar.dart';
import 'package:rehber_mbsts/widgets/read_bar.dart';
import 'package:rehber_mbsts/widgets/rich_body.dart';
import 'package:rehber_mbsts/screens/note_editor.dart';
import 'package:rehber_mbsts/screens/yanlislar_screen.dart';
import 'package:rehber_mbsts/screens/hikaye_screen.dart';
import 'package:rehber_mbsts/dil_hikaye.dart';
import 'package:rehber_mbsts/konu.dart';
import 'package:rehber_mbsts/konu_durum.dart';
import 'package:rehber_mbsts/screens/konu_haritasi_screen.dart';
import 'package:rehber_mbsts/gunluk.dart';
import 'package:rehber_mbsts/screens/gunluk_screen.dart';

void main() {
  sinavTestleri();
  gunlukTestleri();
  gunlukEkranTestleri();
  konuSorusuVeTekrarTestleri();
  TestWidgetsFlutterBinding.ensureInitialized();

  test('içerik yüklenir, bütün bağlantılar ve soru konuları var olan maddelere gider', () async {
    final c = await Content.load();
    expect(c.entries.length, greaterThan(50));
    final broken = <String>[];
    for (final e in c.entries.values) {
      expect(areas.any((a) => a.id == e.area), isTrue, reason: '${e.id} alanı geçersiz');
      for (final l in linksIn(e.body + e.summary)) {
        if (!c.entries.containsKey(l)) broken.add('${e.id} -> $l');
      }
    }
    expect(broken, isEmpty, reason: broken.join('\n'));
    final noIcon = c.entries.values.where((e) => e.icon.isEmpty || e.hint.isEmpty).map((e) => e.id).toList();
    expect(noIcon, isEmpty, reason: 'görseli olmayan maddeler: $noIcon');
    for (final q in c.questions) {
      expect(q.answer, inInclusiveRange(0, q.options.length - 1));
      if (q.entryId.isNotEmpty) expect(c.entries.containsKey(q.entryId), isTrue, reason: q.text);
    }
  });

  test('sesli okuma metni temizlenir', () async {
    final c = await Content.load();
    expect(clean('Me\'mûn 218/833\'te [[mihne|mihneyi]] başlattı'), "Me'mûn hicri 218, miladi 833'te mihneyi başlattı");
    expect(clean('Koca 1/2, karı 1/4'), 'Koca ikide bir, karı dörtte bir');
    final t = speechText(c.entries['mihne']!);
    expect(t.contains('[['), isFalse);
    expect(t.contains('**'), isFalse);
    expect(chunks(t).every((x) => x.length < 3000), isTrue);
    expect(clean('bkz. https://youtu.be/x ve [[https://a.b|site]]').contains('http'), isFalse);
  });

  test('arama anahtarı şapka ve kesmeden bağımsız', () {
    expect(norm("Mu'tezile"), norm('mutezile'));
    expect(norm('İstishâb'), 'istishab');
  });

  testWidgets('ana sayfa ve bağlantılı metin çizilir', (tester) async {
    content = (await tester.runAsync(() => Content.load()))!;
    await tester.runAsync(() => Baglanti.yukle());
    // Ana sayfa tembel liste: düğme sayısı arttıkça "Hadis" ekran dışında kalıyordu; uzun bir ekran kullan.
    tester.view.physicalSize = const Size(1000, 6000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.runAsync(() => PlanHafta.yukle());
    final tmp0 = Directory.systemTemp.createTempSync('rehber-ana');
    store.dir = tmp0;
    store.imgDir = Directory('${tmp0.path}/gorseller')..createSync();
    await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    // Bugün sekmesi: haftanın planı, tekrar kartları, yanlışlar sırayla
    expect(find.text('Rehber MBSTS'), findsOneWidget);
    expect(find.text('Bugünün rotası'), findsOneWidget);
    expect(find.text('Tekrar kartları'), findsOneWidget);
    expect(find.text('Yanlışlarım'), findsOneWidget);
    expect(notRegistry.homeTab, 'bugun');
    // Konular sekmesi: alanlar ve toplu bakış
    await tester.tap(find.text('Konular').first);
    await tester.pump();
    expect(notRegistry.homeTab, 'konular');
    expect(find.text('Hadis', skipOffstage: false), findsWidgets);
    expect(find.text('Tablolar', skipOffstage: false), findsOneWidget);
    expect(find.text('Bağlantı haritası', skipOffstage: false), findsOneWidget);
    // Sınav sekmesi: bütün testler ve tek Yanlışlarım
    await tester.tap(find.text('Sınav'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('ÖSYM tarzı sınavlar · 100 sınav'), findsOneWidget);
    expect(find.text('Yanlışlarım'), findsOneWidget);
    // Hafıza sekmesi
    await tester.tap(find.text('Hafıza'));
    await tester.pump();
    expect(find.text('Cami sarayı'), findsOneWidget);
    expect(find.text('Defterim'), findsOneWidget);
    // Dil sekmesi Ayarlar'dan gizlenebilir
    expect(find.text('Dil'), findsOneWidget);
    store.dilGizli = true;
    await tester.pump();
    expect(find.text('Dil'), findsNothing);
    store.dilGizli = false;
    await tester.pump();
    expect(find.text('Dil'), findsOneWidget);
    await tester.tap(find.text('Bugün'));
    await tester.pump();
    expect(notRegistry.homeTab, 'bugun');
    expect(tester.takeException(), isNull);

    String? tapped;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: RichBody(text: '## Başlık\nMutezile **adl** ilkesi [[mihne|mihne]]ye götürdü.\n> ipucu\n!! tuzak\n%% kod\n- madde', exists: (_) => true, onLink: (id) => tapped = id),
      ),
    ));
    expect(find.textContaining('Başlık'), findsOneWidget);
    expect(tapped, isNull);
  });

  testWidgets('madde, alan, kart, test ve defter ekranları hatasız açılır', (tester) async {
    content = (await tester.runAsync(() => Content.load()))!;
    await tester.runAsync(() => Baglanti.yukle());
    final tmp = Directory.systemTemp.createTempSync('rehber');
    store.dir = tmp;
    store.imgDir = Directory('${tmp.path}/gorseller')..createSync();
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    for (final w in <Widget>[
      const EntryScreen(id: 'mutezile'),
      const EntryScreen(id: 'mihne'),
      const EntryScreen(id: 'hadis'),
      AreaScreen(area: areas.first),
      AreaScreen(area: areas[1]),
      const QuizScreen(area: 'kelam'),
      const NotebookScreen(),
    ]) {
      await tester.pumpWidget(MaterialApp(home: w));
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);
    }
    store.addCards(['adl', 'mihne']);
    await tester.pumpWidget(const MaterialApp(home: CardsScreen()));
    await tester.pump();
    expect(find.text('Kartı çevir'), findsOneWidget);
    await tester.tap(find.text('Kartı çevir'));
    await tester.pump();
    await tester.scrollUntilVisible(find.text('Bildim'), 300, scrollable: find.byType(Scrollable).first);
    expect(find.text('Bildim'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('deneme gerçek dağılımla 60 soru üretir', () async {
    content = await Content.load();
    final qs = buildDeneme();
    expect(qs.length, 60);
    for (final a in areas.where((a) => a.questions > 0)) {
      expect(qs.where((q) => q.area == a.id).length, a.questions, reason: a.id);
    }
    expect(qs.map((q) => q.text).toSet().length, 60);
  });

  test('eski veri dosyası yeni alanlar olmadan okunur, deneme kaydı gidip gelir', () {
    final s = Store();
    s.replaceAllSync({'v': 1, 'notes': [], 'fav': ['adl']});
    expect(s.denemeler, isEmpty);
    expect(s.remindOn, isFalse);
    expect(s.favorites.contains('adl'), isTrue);
    final d = DenemeResult(1, 3000, {'fikih': [15, 3, 2], 'hadis': [5, 2, 0]});
    final back = DenemeResult.fromJson(Map<String, dynamic>.from(d.toJson()));
    expect(back.right, 20);
    expect(back.wrong, 5);
    expect(back.empty, 2);
    expect(back.total, 27);
    expect(daysToExam(DateTime(2027, 4, 3, 23)), 1);
  });

  testWidgets('deneme, sonuç, test menüsü ve ayarlar ekranları açılır', (tester) async {
    content = (await tester.runAsync(() => Content.load()))!;
    await tester.runAsync(() => Baglanti.yukle());
    final tmp = Directory.systemTemp.createTempSync('rehber2');
    store.dir = tmp;
    store.imgDir = Directory('${tmp.path}/gorseller')..createSync();
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const MaterialApp(home: DenemeScreen()));
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('Soru 1 / 60'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Sonraki'), 300, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('Sonraki'));
    await tester.pump();
    expect(find.text('Soru 2 / 60'), findsOneWidget);
    expect(tester.takeException(), isNull);

    final qs = buildDeneme();
    final ans = List<int?>.generate(qs.length, (i) => i.isEven ? qs[i].answer : null);
    final res = DenemeResult(DateTime.now().millisecondsSinceEpoch, 4000, {'fikih': [10, 5, 5]});
    for (final w in <Widget>[
      DenemeResultScreen(result: res, questions: qs, answers: ans),
      const QuizMenuScreen(),
      const SettingsScreen(),
      const DenemeHistoryScreen(),
    ]) {
      await tester.pumpWidget(MaterialApp(home: w));
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('tek Yanlışlarım: test ve ÖSYM tarzı sınav yanlışları birlikte; yanlışın konusu karta girer', (tester) async {
    content = (await tester.runAsync(() => Content.load()))!;
    await tester.runAsync(() => Baglanti.yukle());
    final qs = (await tester.runAsync(() => sinavYukle(1)))!;
    final tmp = Directory.systemTemp.createTempSync('rehber-yanlis');
    store.dir = tmp;
    store.imgDir = Directory('${tmp.path}/gorseller')..createSync();
    store.replaceAllSync({'v': 1});
    // konu testi: yanlış -> Yanlışlarım + konusu tekrar kartı
    final tq = content.questions.firstWhere((q) => q.entryId.isNotEmpty);
    store.markQuiz(tq, false);
    expect(store.isWrongBefore(tq), isTrue);
    expect(store.inCards(tq.entryId), isTrue);
    // ÖSYM tarzı sınav 1: ilk soru yanlış, ikinci boş bırakıldı, üçüncü doğru
    store.sinav[1] = [for (var i = 0; i < 60; i++) i == 0 ? (qs[0].answer + 1) % 5 : (i == 1 ? 9 : (i == 2 ? qs[2].answer : -1))];
    var l = (await tester.runAsync(() => tumYanlislar()))!;
    expect(l.length, 3);
    expect(l.where((y) => y.s != null).map((y) => y.s!.i), [0, 1]);
    expect(l.firstWhere((y) => y.s?.i == 1).s!.bos, isTrue);
    store.sinavOgrendim(1, 0);
    l = (await tester.runAsync(() => tumYanlislar()))!;
    expect(l.length, 2);
    expect(store.toJson()['vk'], containsPair('sy:1:0', true));
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: YanlislarScreen()));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump();
    expect(find.text('Hepsi · 2'), findsOneWidget);
    expect(find.text('ÖSYM tarzı · 1'), findsOneWidget);
    expect(find.text('Boş bıraktın'), findsOneWidget);
    await tester.pumpWidget(MaterialApp(home: YanlisTekrarScreen(yanlislar: l)));
    await tester.pump();
    expect(find.textContaining('Yanlışlar · 1 / 2'), findsOneWidget);
    expect(tester.takeException(), isNull);
    store.replaceAllSync({'v': 1});
  });

  testWidgets('dil hikâyeleri: her kelimenin Türkçesi var, resimler gerçek; kelimeye dokununca anlamı çıkar', (tester) async {
    final l = (await tester.runAsync(() => Hikaye.yukle()))!;
    expect(l.length, greaterThanOrEqualTo(12));
    for (final h in l) {
      expect(h.baslik.every((t) => t.isNotEmpty), isTrue, reason: h.id);
      expect(h.kapak.isEmpty || File(h.kapak).existsSync(), isTrue, reason: h.kapak);
      for (final c in h.cumleler) {
        expect(c.tr, isNotEmpty);
        for (var d = 0; d < 3; d++) {
          for (final k in c.kelimeler[d]) {
            if (k.yalin.trim().isEmpty) continue;
            expect(k.anlamli, isTrue, reason: '${h.id} ${k.w}');
            if (k.r.isNotEmpty) expect(File(k.r).existsSync(), isTrue, reason: k.r);
          }
        }
      }
    }
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: HikayelerScreen()));
    await tester.pump();
    expect(find.textContaining('Tavşanım'), findsOneWidget);
    await tester.pumpWidget(MaterialApp(home: HikayeScreen(hikaye: l.firstWhere((h) => h.id == 'tavsan'))));
    await tester.pump();
    expect(find.text('My Rabbit'), findsOneWidget);
    await tester.tap(find.text('rabbit.').first);
    await tester.pumpAndSettle();
    expect(find.text('tavşan'), findsWidgets);
    expect(find.text('Küçük, beyaz bir tavşanım var.'), findsOneWidget);
    Navigator.of(tester.element(find.text('tavşan').first)).pop();
    await tester.pumpAndSettle();
    // Arapça: ön ek ayrılır (وَ + ذَيْلٌ)
    await tester.tap(find.textContaining('Arap'));
    await tester.pump();
    // test yazı tipinde her Arapça harf/hareke geniş kutu: cümleler uzar, kaydırarak bul
    await tester.scrollUntilVisible(find.text('وَذَيْلٌ'), 200, scrollable: find.byType(Scrollable).first);
    await tester.pump();
    await tester.tap(find.text('وَذَيْلٌ'));
    await tester.pumpAndSettle();
    expect(find.text('ve + kuyruk'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('soru sesli okuma metni şıkları ve cevabı içerir', () async {
    content = await Content.load();
    final q = content.questions.first;
    final t = questionItem(q, no: 3, withAnswer: true, chosen: 0).text;
    expect(t.startsWith('3. soru'), isTrue);
    expect(t.contains('A şıkkı'), isTrue);
    expect(t.contains('Doğru cevap'), isTrue);
    expect(questionItem(q).text.contains('Doğru cevap'), isFalse);
  });

  testWidgets('her sayfanın altında Sesli oku çubuğu ve not ekranında mikrofon düğmesi var', (tester) async {
    content = (await tester.runAsync(() => Content.load()))!;
    await tester.runAsync(() => Baglanti.yukle());
    final tmp = Directory.systemTemp.createTempSync('rehber3');
    store.dir = tmp;
    store.imgDir = Directory('${tmp.path}/gorseller')..createSync();
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    Widget app(Widget home) => MaterialApp(
          navigatorObservers: [readRegistry],
          builder: (c, child) => AppFrame(player: const PlayerBar(), child: child!),
          home: home,
        );
    await tester.pumpWidget(app(const EntryScreen(id: 'mihne')));
    await tester.pump();
    await tester.pump();
    expect(find.text('Sesli oku: bu madde'), findsOneWidget);
    await tester.pumpWidget(app(const NoteEditor(entryId: 'mihne')));
    await tester.pump();
    await tester.pump();
    expect(find.text('Sesle not al'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('görsel hafıza içeriği tutarlı, eski veri yeni alan olmadan okunur', () async {
    final c = await Content.load();
    final h = await Hafiza.load();
    expect(h.duraklar.length, 10);
    expect(buildGorselSorular(h).length, 10);
    expect(h.semalar, isNotEmpty);
    for (final t in h.turlar) {
      expect(c.entries.containsKey(t.entryId), isTrue, reason: t.id);
      expect(t.items, isNotEmpty);
      for (final o in t.items) {
        expect(o.stop, inInclusiveRange(1, 10));
        expect(c.entries.containsKey(o.entryId), isTrue, reason: '${t.id} ${o.info}');
      }
    }
    for (final s in h.semalar) {
      expect(s.boxes, isNotEmpty, reason: s.id);
      for (final b in s.boxes) {
        expect(b.rects, isNotEmpty, reason: '${s.id} ${b.text}');
        if (b.entryId.isNotEmpty) expect(c.entries.containsKey(b.entryId), isTrue, reason: '${s.id} ${b.entryId}');
      }
    }
    final st = Store();
    st.replaceAllSync({'v': 1, 'notes': []});
    expect(st.visual, isEmpty);
    st.replaceAllSync({'v': 1, 'vk': {'a|0': true, 'b|1': false}});
    expect(st.visual['a|0'], isTrue);
    expect(st.toJson()['vk'], {'a|0': true, 'b|1': false});
  });

  testWidgets('kapalı şema ve cami sarayı ekranları açılır, bilemedim kart ekler', (tester) async {
    content = (await tester.runAsync(() => Content.load()))!;
    await tester.runAsync(() => Baglanti.yukle());
    final h = (await tester.runAsync(() => Hafiza.load()))!;
    final tmp = Directory.systemTemp.createTempSync('rehber3');
    store.dir = tmp;
    store.imgDir = Directory('${tmp.path}/gorseller')..createSync();
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    for (final w in <Widget>[
      const KapaliSemaListScreen(),
      KapaliSemaScreen(sema: h.semalar.first),
      const SarayScreen(),
      SarayTurScreen(tur: h.turlar.first, duraklar: h.duraklar),
      const GorselSoruScreen(),
    ]) {
      await tester.pumpWidget(MaterialApp(home: w));
      await tester.pump(const Duration(milliseconds: 200));
      expect(tester.takeException(), isNull);
    }
    // Sına: bilemedim dersen maddenin kartı eklenir.
    await tester.pumpWidget(MaterialApp(home: SarayTurScreen(tur: h.turlar.first, duraklar: h.duraklar)));
    await tester.tap(find.text('Sına'));
    await tester.pump();
    await tester.scrollUntilVisible(find.text('Bilemedim'), 200, scrollable: find.byType(Scrollable).last);
    await tester.tap(find.text('Bilemedim'));
    await tester.pump();
    expect(store.cards.containsKey(h.turlar.first.items.first.entryId), isTrue);
  });

  testWidgets('dil bölümü açılır, üç dil alt alta; eklenen resim verisi korunur', (tester) async {
    final v = (await tester.runAsync(() => DilVeri.load()))!;
    expect(v.bolumler.length, 5);
    expect(v.of('R').length, greaterThanOrEqualTo(11));
    expect(v.of('R').every((g) => g.items.length == 9 && g.istem.contains('NINE separate')), isTrue);
    expect(v.gorselSetleri.length, greaterThan(100));
    expect(v.all.every((c) => c.anahtar.isNotEmpty), isTrue);
    final setteki = <String>{for (final s in v.gorselSetleri) ...s.anahtarlar};
    expect(v.all.every((c) => setteki.contains(c.anahtar)), isTrue);
    expect(v.count, greaterThan(500));
    for (final g in v.gruplar) {
      expect(g.items, isNotEmpty);
      for (final c in g.items) {
        expect(c.texts.length, 3);
        expect(c.readings.every((x) => x.isNotEmpty), isTrue, reason: c.id);
      }
    }
    final tmp = Directory.systemTemp.createTempSync('rehber4');
    store.dir = tmp;
    store.imgDir = Directory('${tmp.path}/gorseller')..createSync();
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    for (final w in <Widget>[
      const DilScreen(),
      DilCalisScreen(grup: v.gruplar.first),
      DilCalisScreen(grup: v.gruplar.first, sinaBasla: true),
      DilCalisScreen(grup: v.of('B').first),
      DilCalisScreen(grup: v.of('C').first, sinaBasla: true),
      ResimliScreen(grup: v.of('R').first),
      const GorselIstemleriScreen(),
      DilCalisScreen(grup: v.of('R').first, sinaBasla: true),
      const DilTaniScreen(),
      const DilHaritaScreen(),
      const DilTekrarScreen(),
    ]) {
      await tester.pumpWidget(MaterialApp(home: w));
      await tester.pump(const Duration(milliseconds: 200));
      expect(tester.takeException(), isNull);
    }
    store.dilMark(v.of('C').first.items.first.id, 2, false);
    expect(store.dueDil(), isNotEmpty);
    expect(store.toJson()['wc'], isA<Map>());
    store.dilGrade(store.dueDil().first, true);
    store.attachImage('d:x', 'a.png');
    expect(store.toJson()['att'], {'d:x': ['a.png']});
    store.replaceAllSync({'v': 1});
    expect(store.attach, isEmpty);
    expect(store.dilCards, isEmpty);
  });

  testWidgets('basılı tutunca baloncuk penceresi açılır, kayıt JSON gidiş-dönüşü çalışır', (tester) async {
    final tmp = Directory.systemTemp.createTempSync('bb');
    store.dir = tmp;
    store.imgDir = Directory('${tmp.path}/gorseller')..createSync();
    await tester.pumpWidget(MaterialApp(
      navigatorKey: navKey,
      navigatorObservers: [notRegistry],
      builder: (context, child) => NotKatman(child: child ?? const SizedBox()),
      home: const Scaffold(body: SizedBox.expand(child: Center(child: Text('merhaba')))),
    ));
    await tester.pump();
    notRegistry.setHomeTab('bugun');
    expect(notRegistry.pageKey, 'home');
    // ana sayfa sekmeleri kendi baloncuklarını taşır; Bugün eski ana sayfanınkileri ('home')
    notRegistry.setHomeTab('konular');
    expect(notRegistry.pageKey, 'home:konular');
    notRegistry.setHomeTab('bugun');
    await tester.longPressAt(const Offset(100, 300));
    await tester.pumpAndSettle();
    expect(find.text('Baloncuk not'), findsOneWidget);
    expect(notRegistry.pageKey, isNull);
    await tester.tap(find.text('Vazgeç'));
    await tester.pumpAndSettle();
    expect(store.bubbles, isEmpty);
    store.bubbles['e:x'] = [Bubble(id: '1', x: 0.5, y: 120, text: 'not', images: ['a.png'])];
    final j = store.toJson();
    expect(j['bb'], {'e:x': [{'id': '1', 'x': 0.5, 'y': 120.0, 't': 'not', 'm': ['a.png']}]});
    store.replaceAllSync(j);
    expect(store.bubbles['e:x']!.single.text, 'not');
    store.replaceAllSync({'v': 1});
    expect(store.bubbles, isEmpty);
  });

  test('beyaz tahta verisi: fıkıh ve hadis konuları, terimlerin üç açıklaması', () async {
    final v = await TahtaVeri.load();
    expect(v.map((b) => b.id), containsAll(['fikih', 'hadis', 'kuran', 'tefsir', 'siyer']));
    for (final b in v) {
      expect(b.konular.length, greaterThan(4));
      for (final k in b.konular) {
        for (final t in k.terimler) {
          expect(t.anlam.isNotEmpty && t.islev.isNotEmpty && t.ornek.isNotEmpty, isTrue, reason: t.t);
        }
      }
    }
  });

  test('beyaz tahta hikâyesi: her tahtada bölümler, her terim tahtada var', () async {
    final v = await TahtaVeri.load();
    for (final b in v) {
      final bolumler = await hikayeYukle(b.id);
      if (b.id != 'fikih' && b.id != 'hadis') continue; // diğer tahtalarda hikâye henüz yok
      expect(bolumler.length, greaterThan(6), reason: b.id);
      final terimler = {for (final k in b.konular) for (final t in k.terimler) t.t};
      for (final h in bolumler) {
        expect(h.paragraflar, isNotEmpty, reason: h.id);
        for (final p in h.paragraflar) {
          for (final m in RegExp(r'\{\{(.+?)\}\}').allMatches(p)) {
            expect(terimler.contains(m.group(1)), isTrue, reason: '${h.id}: ${m.group(1)}');
          }
        }
      }
    }
  });

  test('fıkıh terim sözlüğü: kalın terimler bulunur, örnek dolu', () async {
    await TerimSozluk.yukle();
    for (final k in ['Farz-ı ayın', 'sebep', 'Rükün', 'İfrad', 'Sıhhat – fesâd – butlân', 'Hayız (âdet)', 'Mutlak su']) {
      final t = TerimSozluk.bul(k);
      expect(t, isNotNull, reason: k);
      expect(t![2], isNotEmpty, reason: k);
    }
    expect(TerimSozluk.bul('Alakasız bir cümle'), isNull);
  });

  test('VHKİ rehberi: bölümler ve kartlar yüklenir', () async {
    final v = await VhkiVeri.yukle();
    expect(v.bolumler.length, greaterThanOrEqualTo(10));
    expect(v.kartSayisi, greaterThan(40));
    for (final b in v.bolumler) {
      expect(b.bloklar, isNotEmpty, reason: b.id);
    }
    expect(v.bolumler.any((b) => b.bloklar.any((x) => x.k == 'e' && x.l.length > 3)), isTrue);
  });

  test('VHKİ bölümleri sesle okunacak parçalara çevrilir', () async {
    final v = await VhkiVeri.yukle();
    for (final b in v.bolumler) {
      final it = vhkiOkunacak(b);
      expect(it, isNotEmpty, reason: b.id);
      expect(it.every((x) => x.text.trim().isNotEmpty), isTrue, reason: b.id);
    }
  });

  test('kaynak eserler: her eserin maddeleri içerikte var', () async {
    final c = await Content.load();
    final l = await KaynakEser.yukle();
    expect(l.length, greaterThanOrEqualTo(12));
    for (final k in l) {
      expect(k.odak, isNotEmpty, reason: k.id);
      expect(k.alanlar.every((a) => areas.any((x) => x.id == a)), isTrue, reason: k.id);
      final yok = k.maddeler.where((id) => !c.entries.containsKey(id)).toList();
      expect(yok, isEmpty, reason: '${k.id}: $yok');
    }
  });

  test('çalışma planı: haftalar ardışık, sınava kadar sürer, her sınav bir kez', () async {
    final c = await Content.load();
    final l = await PlanHafta.yukle();
    expect(l.first.no, 1);
    for (var i = 1; i < l.length; i++) {
      expect(l[i].bas.difference(l[i - 1].bas).inDays, 7, reason: 'hafta ${l[i].no}');
    }
    expect(l.last.icerir(DateTime(2027, 4, 4)), isTrue);
    final s = [for (final h in l) ...h.sinavlar];
    expect(s.toSet().length, s.length);
    expect(s.length, 100);
    for (final h in l) {
      expect(h.gorevler, isNotEmpty, reason: 'hafta ${h.no}');
      expect(h.maddeler.where((id) => !c.entries.containsKey(id)), isEmpty, reason: 'hafta ${h.no}');
    }
    expect(PlanHafta.buHafta(l, DateTime(2026, 12, 9))!.no, 1);
    expect(PlanHafta.buHafta(l, DateTime(2027, 2, 10))!.no, 10);
    expect(PlanHafta.buHafta(l, DateTime(2030))!.no, l.last.no);
  });
}

void sinavTestleri() {
  test('sınav neti: MBSTS\'de yanlış doğruyu götürmez', () {
    expect(sinavNet(40, 8), 40);
    expect(sinavNet(0, 4), 0);
  });

  test('tablolar: her satırın hücre sayısı sütunlarla aynı, bağlantılar içerikte var', () async {
    final c = await Content.load();
    final l = await Tablo.yukle();
    expect(l.where((t) => t.bizim).length, 9);
    expect(l.where((t) => !t.bizim).length, 13);
    for (final t in l) {
      expect(t.satirSayisi, greaterThan(10), reason: t.id);
      for (final b in t.bolumler) {
        for (final r in b.satir) {
          expect(r.hucre.length, b.sutun.length, reason: '${t.id} ${r.no}');
          expect(r.hucre.first.trim(), isNotEmpty, reason: '${t.id} ${r.no}');
          if (r.madde.isNotEmpty) expect(c.entries.containsKey(r.madde), isTrue, reason: '${t.id} ${r.madde}');
        }
      }
    }
  });

  testWidgets('tablolar, kaynak eserler ve çalışma planı ekranları açılır', (tester) async {
    content = (await tester.runAsync(() => Content.load()))!;
    await tester.runAsync(() => Baglanti.yukle());
    final l = (await tester.runAsync(() => Tablo.yukle()))!;
    await tester.runAsync(() => KaynakEser.yukle());
    await tester.runAsync(() => PlanHafta.yukle());
    final tmp = Directory.systemTemp.createTempSync('rehber-tablo');
    store.dir = tmp;
    store.imgDir = Directory('${tmp.path}/gorseller')..createSync();
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    for (final w in <Widget>[
      const TablolarScreen(),
      const KaynaklarScreen(),
      const PlanScreen(),
      TabloScreen(tablo: l.firstWhere((t) => t.id == 'bizim-fikih')),
      TabloScreen(tablo: l.firstWhere((t) => t.id == 'dkab-tefsir')),
      const HadisOrnekScreen(),
      AreaScreen(area: areaById('hadis')),
    ]) {
      await tester.pumpWidget(MaterialApp(home: w));
      await tester.pump(const Duration(milliseconds: 200));
      expect(tester.takeException(), isNull);
    }
    await tester.pumpWidget(const MaterialApp(home: HadisOrnekScreen()));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Mütevâtir (lafzî)'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.visibility_off));
    await tester.pump();
    expect(find.text('Ne tür?\nDokun'), findsWidgets);
    await tester.pumpWidget(MaterialApp(home: TabloScreen(tablo: l.firstWhere((t) => t.id == 'dkab-tefsir'))));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.byIcon(Icons.visibility_off));
    await tester.pump();
    expect(find.text('dokun'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  test('bağlantı haritası: her yer gerçekten var, ağdaki komşular listede', () async {
    final c = await Content.load();
    final t = {for (final x in await Tablo.yukle()) x.id: x};
    final l = await Baglanti.yukle();
    expect(l.length, greaterThan(200));
    for (final b in l) {
      expect(b.yerler.length, greaterThanOrEqualTo(2), reason: b.id);
      if (b.madde.isNotEmpty) expect(c.entries.containsKey(b.madde), isTrue, reason: b.id);
      for (final y in b.yerler) {
        final p = y.split(':');
        switch (p[0]) {
          case 'm':
            expect(c.entries.containsKey(p[1]), isTrue, reason: '${b.id} $y');
          case 't':
            expect(t[p[1]]!.bolumler[int.parse(p[2])].satir.length, greaterThan(int.parse(p[3])), reason: '${b.id} $y');
          case 'q':
            expect(int.parse(p[1]), lessThan(c.questions.length), reason: '${b.id} $y');
          case 's':
            expect(int.parse(p[1]), inInclusiveRange(1, 100), reason: '${b.id} $y');
          default:
            fail('bilinmeyen yer $y');
        }
      }
      for (final k in b.birlikte) {
        expect(Baglanti.bul(k.$1), isNotNull, reason: '${b.id} -> ${k.$1}');
      }
    }
    final mutezile = l.firstWhere((b) => b.ad == 'Mutezile');
    expect(mutezile.birlikte.map((x) => Baglanti.bul(x.$1)!.ad), contains('Vâsıl b. Atâ'));
  });

  testWidgets('bağlantı haritası ekranları açılır', (tester) async {
    content = (await tester.runAsync(() => Content.load()))!;
    await tester.runAsync(() => Baglanti.yukle());
    await tester.runAsync(() => Tablo.yukle());
    final l = (await tester.runAsync(() => Baglanti.yukle()))!;
    final secili = [l.firstWhere((b) => b.ad == 'Mutezile'), l.firstWhere((b) => b.ad == 'Gazâlî')];
    // Sınav dosyaları gerçek zamanda önceden yüklenir (ekran önbellekten okur).
    await tester.runAsync(() async {
      for (final b in secili) {
        for (final k in b.tip('s:').take(15)) {
          await sinavYukle(int.parse(k.split(':')[1]));
        }
      }
    });
    final tmp = Directory.systemTemp.createTempSync('rehber-bag');
    store.dir = tmp;
    store.imgDir = Directory('${tmp.path}/gorseller')..createSync();
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    for (final w in <Widget>[
      const BaglantilarScreen(),
      BaglantiScreen(baglanti: secili[0]),
      BaglantiScreen(baglanti: secili[1]),
      const EntryScreen(id: 'mutezile'),
    ]) {
      await tester.pumpWidget(MaterialApp(home: w));
      await tester.pump(const Duration(milliseconds: 200));
      expect(tester.takeException(), isNull);
    }
    expect(find.byIcon(Icons.hub), findsOneWidget);
    await tester.tap(find.byIcon(Icons.hub));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.textContaining('Vâsıl b. Atâ'), findsWidgets);
  });
  test('konu ağacı: 8 alan, 66 alt konu; bağlar geçerli, sıra ön koşulları önce verir, sorular konulara bağlı', () async {
    final a = await KonuAgaci.yukle();
    expect(a.alanSirasi.length, 8);
    expect(a.konular.length, 66);
    for (final k in a.konular.values) {
      expect(areas.any((ar) => ar.id == k.alan), isTrue, reason: k.id);
      for (final x in [...k.onKosul, ...k.sonra, ...k.ilgili, ...k.karsilastir]) {
        expect(a.konu(x), isNotNull, reason: '${k.id} -> $x');
        expect(x, isNot(k.id));
      }
      for (final o in k.onKosul) {
        expect(a.konu(o)!.sonra, contains(k.id), reason: '$o sonrası ${k.id}');
      }
    }
    for (final e in a.alanSirasi.entries) {
      expect(e.value.length, a.konular.values.where((k) => k.alan == e.key).length);
      for (var i = 0; i < e.value.length; i++) {
        for (final o in a.konu(e.value[i])!.onKosul) {
          if (a.konu(o)!.alan == e.key) expect(e.value.indexOf(o), lessThan(i), reason: '${e.value[i]} önce $o');
        }
      }
    }
    final toplam = a.konular.values.fold<int>(0, (s, k) => s + k.soruSayisi);
    expect(toplam, greaterThan(5800));
    expect(a.soruKonusu('s:1:0'), 'f-hac'); // "haccın farzlarından biri"
    expect(a.soruKonusu('s:999:0'), isNull);
    expect(a.konuSorulari('f-namaz').length, a.konu('f-namaz')!.soruSayisi);
    expect(a.konuSorulari('f-namaz').every((s) => a.soruKonusu(s) == 'f-namaz'), isTrue);
    expect(a.kumeler.length, greaterThan(100));
    for (final k in a.kumeler) {
      expect(k.length, greaterThan(1));
      expect(a.ayniBilgi(k.first), isNot(contains(k.first)));
    }
    expect(a.konuKarisanlari('h-kopukluk').any((g) => g.kavramlar.contains('Muallak')), isTrue);
    expect(a.konu('m-fikhi')!.maddeler, contains('hanefi'));
  });

  Future<void> haritaKur(WidgetTester tester, Size fiziksel) async {
    content = (await tester.runAsync(() => Content.load()))!;
    await tester.runAsync(() async {
      await KonuAgaci.yukle();
      await Baglanti.yukle();
      for (var n = 1; n <= 100; n++) {
        await sinavYukle(n);
      }
    });
    final tmp = Directory.systemTemp.createTempSync('rehber-konu');
    store.dir = tmp;
    store.imgDir = Directory('${tmp.path}/gorseller')..createSync();
    store.replaceAllSync({'v': 1});
    tester.view.physicalSize = fiziksel;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
  }

  testWidgets('konu haritası: 8 alanın haritası açılır, 66 düğüm ve 92 bağ çizilir; küçük telefonda ve tablette taşma yok', (tester) async {
    await haritaKur(tester, const Size(960, 1920)); // 320×640: küçük telefon
    final agac = KonuAgaci.hazir!;
    var dugum = 0;
    final tur = <String, int>{};
    for (final alan in agac.alanSirasi.keys) {
      await tester.pumpWidget(MaterialApp(key: UniqueKey(), home: KonuHaritasiScreen(alan: alan)));
      await tester.pump();
      for (final k in agac.alanKonulari(alan)) {
        expect(find.text(k.ad), findsWidgets, reason: '$alan › ${k.id}');
      }
      dugum += agac.alanKonulari(alan).length;
      for (final b in haritaBaglari(agac, alan)) {
        tur[b.tur] = (tur[b.tur] ?? 0) + 1;
        expect(agac.konu(b.a)!.alan, alan);
        expect(agac.konu(b.b)!.alan, alan);
        if (b.tur == 'on') expect(agac.konu(b.b)!.onKosul, contains(b.a)); // ok önceki konudan sonrakine
        if (b.tur == 'ilg') expect(agac.konu(b.a)!.ilgili.contains(b.b) || agac.konu(b.b)!.ilgili.contains(b.a), isTrue);
        if (b.tur == 'kars') expect(agac.konu(b.a)!.karsilastir.contains(b.b) || agac.konu(b.b)!.karsilastir.contains(b.a), isTrue);
      }
      // yakınlaştır, uzaklaştır, tümünü göster
      await tester.tap(find.byTooltip('Yakınlaştır'));
      await tester.tap(find.byTooltip('Uzaklaştır'));
      await tester.tap(find.byTooltip('Tümünü göster'));
      await tester.pump();
      expect(tester.takeException(), isNull, reason: alan);
    }
    expect(dugum, 66);
    expect(tur, {'on': 60, 'ilg': 26, 'kars': 6});
    // tablet
    tester.view.physicalSize = const Size(2400, 3600);
    await tester.pumpWidget(MaterialApp(key: UniqueKey(), home: const KonuHaritasiScreen(alan: 'fikih')));
    await tester.pump();
    expect(find.text('Namaz'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('konu haritası: düğüme dokununca bağlar ve ön koşul önerisi; konu sayfası bağlı konuları ve testi açar', (tester) async {
    await haritaKur(tester, const Size(1170, 2532));
    await tester.pumpWidget(const MaterialApp(home: KonuHaritasiScreen(alan: 'hadis')));
    await tester.pump();
    await tester.tap(find.text('Sened kopukluğu'));
    await tester.pump();
    expect(find.text('önce öğren'), findsOneWidget); // Sıhhatine göre hadisler
    expect(find.text('karşılaştır'), findsOneWidget); // Râvide kusur
    expect(find.text('Önce şu konuyu çalışman yararlı olur:'), findsOneWidget);
    await tester.tap(find.text('Yine de konuyu aç')); // engel yok
    await tester.pumpAndSettle();
    expect(find.text('Önce şu konuyu çalışman yararlı olur'), findsOneWidget);
    expect(find.text('Sıhhatine göre hadisler'), findsWidgets);
    // Ön koşul bağlantısı artık çalışma rotasının içinde, "Bu konudan önce" başlığıyla gösterilir.
    await tester.scrollUntilVisible(find.text('Bu konudan önce'), 300, scrollable: find.byType(Scrollable).first);
    expect(find.text('Bu konudan önce'), findsOneWidget);
    // İlişkili kavramlar bölümünde karşılaştırma bağlantıları da görünür.
    await tester.scrollUntilVisible(find.text('İlgili kavramlar'), 300, scrollable: find.byType(Scrollable).first);
    expect(find.text('Karşılaştırılacak konular'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Sınavda karıştırılan kavramlar'), 300, scrollable: find.byType(Scrollable).first);
    expect(find.text('Muallak'), findsWidgets);
    // Ön koşul çipine geri dön ve ilgili konuyu aç.
    await tester.scrollUntilVisible(find.text('Bu konudan önce'), -300, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.widgetWithText(ActionChip, 'Sıhhatine göre hadisler').last);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Sıhhatine göre hadisler'), findsOneWidget);
    // görünür alanın dışındaki çipler bulunmaz: çipin kendisine kaydır
    await tester.scrollUntilVisible(find.widgetWithText(ActionChip, 'Sened kopukluğu'), 200, scrollable: find.byType(Scrollable).first);
    expect(find.text('Bundan sonra öğrenebileceklerin'), findsOneWidget);
    expect(find.widgetWithText(ActionChip, 'Sened kopukluğu'), findsOneWidget);
    // konu testi
    await tester.pumpWidget(MaterialApp(key: UniqueKey(), home: const KonuScreen(id: 'h-kopukluk')));
    await tester.pump();
    await tester.scrollUntilVisible(find.text('10 soruluk konu testi'), 200, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('10 soruluk konu testi'));
    await tester.pumpAndSettle();
    expect(find.textContaining('· 1/10'), findsOneWidget);
    // soruları listele
    await tester.pumpWidget(MaterialApp(key: UniqueKey(), home: const KonuSorulariScreen(konuId: 'h-kopukluk')));
    await tester.pump();
    expect(find.textContaining('Hazır sınav'), findsWidgets);
    expect(tester.takeException(), isNull);
    // konu çipi: sınav açıklamasında
    await tester.pumpWidget(MaterialApp(key: UniqueKey(), home: const Scaffold(body: KonuCipi(soruId: 's:1:0'))));
    await tester.pump();
    expect(find.text('Konu: Hac ve umre'), findsOneWidget);
    store.replaceAllSync({'v': 1});
  });

  testWidgets('konu haritası: konu ve kavram araması, durum filtreleri, bağ türü seçimi', (tester) async {
    await haritaKur(tester, const Size(1170, 2532));
    await tester.pumpWidget(const MaterialApp(home: KonuHaritasiScreen(alan: 'fikih')));
    await tester.pump();
    // konu adıyla
    await tester.enterText(find.byType(TextField), 'namaz');
    await tester.pump();
    expect(find.text('Konu · Fıkıh ve İlmihal › Namaz'), findsOneWidget);
    // kavram adıyla (bağlantı haritası varlığı)
    await tester.enterText(find.byType(TextField), 'Ebû Hanîfe');
    await tester.pump();
    expect(find.textContaining('Kavram · '), findsWidgets);
    // madde/kavram → konu: haritada seçilir
    await tester.enterText(find.byType(TextField), 'muallak');
    await tester.pump();
    expect(find.textContaining('Hadis › Sened kopukluğu'), findsWidgets);
    await tester.tap(find.textContaining('Hadis › Sened kopukluğu').first);
    await tester.pump();
    await tester.pump();
    expect(find.text('Yine de konuyu aç'), findsOneWidget); // Sened kopukluğu seçili, paneli açık
    // filtreler
    store.konuDurumKaydet('h-sihhat', 'o');
    store.konuDurumKaydet('h-kusur', 't');
    await tester.tap(find.byTooltip('Kapat'));
    await tester.pump();
    expect(find.text('10/10 konu'), findsOneWidget);
    // süzgeç çipleri yatay kayan satırda: önce görünür yap
    final suzgec = find.descendant(of: find.byKey(const ValueKey('konu-suzgec')), matching: find.byType(Scrollable)).first;
    Future<void> dokun(String t) async {
      await tester.scrollUntilVisible(find.text(t), 120, scrollable: suzgec);
      await tester.ensureVisible(find.text(t)); // yarım görünen çipe dokunulamaz
      await tester.pump();
      await tester.tap(find.text(t));
    }

    // sayaç satırın başında: çipler kaydırılınca kurulmamış olabilir, başa dönüp bak
    Future<void> sayac(String beklenen) async {
      await tester.pump();
      await tester.drag(suzgec, const Offset(3000, 0));
      await tester.pumpAndSettle();
      expect(find.text(beklenen), findsOneWidget);
    }
    await dokun('Öğrenilen');
    await sayac('1/10 konu');
    await dokun('Tekrar gereken');
    await sayac('1/10 konu');
    await tester.scrollUntilVisible(find.text('Çalışılmadı'), -120, scrollable: suzgec);
    await tester.ensureVisible(find.text('Çalışılmadı'));
    await tester.pump();
    await tester.tap(find.text('Çalışılmadı'));
    await sayac('8/10 konu');
    // bağ türleri
    await dokun('İlişkili');
    await dokun('Karşılaştırma');
    await tester.pump();
    await tester.tap(find.byTooltip('Sıra görünümü'));
    await tester.pump();
    expect(find.textContaining('Öğrenildi · '), findsOneWidget);
    expect(tester.takeException(), isNull);
    store.replaceAllSync({'v': 1});
  });

  testWidgets('konu durumu: elle işaret kaydedilir ve dosyadan geri okunur; otomatik durum cevap ve kartlardan gelir', (tester) async {
    await haritaKur(tester, const Size(1170, 2532));
    final agac = KonuAgaci.hazir!;
    var d = konuDurumlari(agac, store, content.questions);
    expect(d.length, 66);
    expect(d.values.every((b) => b.durum == KonuDurum.calisilmadi), isTrue);
    // hazır sınavda yanlış → tekrar gerekiyor; "öğrendim" denince çalışılıyor
    final dogru = agac.sinavDogru(1, 0)!;
    store.sinav[1] = List.filled(60, -1)..[0] = (dogru + 1) % 5;
    d = konuDurumlari(agac, store, content.questions);
    expect(d['f-hac']!.durum, KonuDurum.tekrar);
    expect([d['f-hac']!.cozulen, d['f-hac']!.yanlis], [1, 1]);
    store.sinavOgrendim(1, 0);
    expect(konuDurumlari(agac, store, content.questions)['f-hac']!.durum, KonuDurum.calisiliyor);
    // zamanı gelen tekrar kartı → tekrar gerekiyor (elle "öğrendim" olsa da)
    final m = agac.konu('f-oruc')!.maddeler.first;
    store.cards[m] = CardState(1, today());
    store.konuDurumKaydet('f-oruc', 'o');
    expect(konuDurumlari(agac, store, content.questions)['f-oruc']!.durum, KonuDurum.tekrar);
    // ekrandan işaretle
    await tester.pumpWidget(const MaterialApp(home: KonuScreen(id: 'h-sihhat')));
    await tester.pump();
    await tester.tap(find.widgetWithText(ChoiceChip, 'Öğrendim'));
    await tester.pump();
    expect(store.konuDurumKaydi('h-sihhat'), 'o');
    expect(find.text('Öğrenildi'), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Tekrar gerekiyor'));
    await tester.pump();
    expect(store.konuDurumKaydi('h-sihhat'), 't');
    // kalıcılık: dosya biçimine yazılıp yeniden okunur
    final j = jsonDecode(jsonEncode(store.toJson())) as Map<String, dynamic>;
    store.replaceAllSync({'v': 1});
    expect(store.konuDurumKaydi('h-sihhat'), isNull);
    store.replaceAllSync(j);
    expect(store.konuDurumKaydi('h-sihhat'), 't');
    expect(store.konuDurumKaydi('f-oruc'), 'o');
    expect(store.sinavOgrenildi(1, 0), isTrue);
    // otomatik'e dön
    await tester.pumpWidget(MaterialApp(key: UniqueKey(), home: const KonuScreen(id: 'h-sihhat')));
    await tester.pump();
    await tester.tap(find.widgetWithText(ChoiceChip, 'Otomatik'));
    await tester.pump();
    expect(store.konuDurumKaydi('h-sihhat'), isNull);
    expect(tester.takeException(), isNull);
    store.replaceAllSync({'v': 1});
  });

  test('alan görselleri: 8 alanın her biri için şeffaf (RGBA) PNG paketlenmiş', () async {
    expect(alanGorselleri.keys.toSet(), {for (final a in areas) a.id});
    expect(alanGorselleri['mezhep'], 'assets/categories/mezhepler.png');
    for (final y in alanGorselleri.values) {
      final b = await rootBundle.load(y);
      final bytes = b.buffer.asUint8List(b.offsetInBytes, b.lengthInBytes);
      expect(String.fromCharCodes(bytes.sublist(1, 4)), 'PNG', reason: y);
      expect(bytes[25], 6, reason: '$y şeffaf (RGBA) olmalı'); // IHDR renk tipi
      final w = (bytes[16] << 24) | (bytes[17] << 16) | (bytes[18] << 8) | bytes[19];
      final h = (bytes[20] << 24) | (bytes[21] << 16) | (bytes[22] << 8) | bytes[23];
      expect([w, h], [1024, 1024], reason: y);
    }
  });

  testWidgets('alan görseli: kare kutuda oranı korunur, ekran boyutunda çözülür; görsel yoksa eski simge görünür', (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final a = areaById('mezhep');
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: Center(child: AlanGorseli(area: a, size: 64)))));
    final img = tester.widget<Image>(find.byType(Image));
    expect(img.fit, BoxFit.contain);
    final p = img.image as ResizeImage;
    expect(p.width, 192); // 64 × 3
    expect((p.imageProvider as AssetImage).assetName, 'assets/categories/mezhepler.png');
    expect(tester.getSize(find.byType(AlanGorseli)), const Size(64, 64));
    // dosya eksikse: hata yok, alanın eski simgesi
    await tester.runAsync(() async {
      await tester.pumpWidget(MaterialApp(home: Scaffold(body: Center(child: AlanGorseli(area: a, size: 64, yol: 'assets/categories/yok.png')))));
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pump();
    expect(find.byIcon(a.icon), findsOneWidget);
    expect(tester.takeException(), isNull);
    // haritada olmayan alan: doğrudan yedek
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: AlanGorseli(area: Area('x', 'X', 0, Colors.grey, Icons.help), size: 40))));
    expect(find.byIcon(Icons.help), findsOneWidget);
    // alan listesi, alan sayfası, alana göre test ve kapalı şema ekranları görsellerle hatasız açılır
    content = (await tester.runAsync(() => Content.load()))!;
    await tester.runAsync(() => Baglanti.yukle());
    await tester.runAsync(() => Hafiza.load());
    final tmp = Directory.systemTemp.createTempSync('rehber-alan');
    store.dir = tmp;
    store.imgDir = Directory('${tmp.path}/gorseller')..createSync();
    store.replaceAllSync({'v': 1});
    for (final w in <Widget>[AreaScreen(area: areaById('fikih')), const QuizMenuScreen(), const KapaliSemaListScreen()]) {
      await tester.pumpWidget(MaterialApp(key: UniqueKey(), home: w));
      await tester.pump(const Duration(milliseconds: 100));
      // Alana göre test listesi sayfanın altında: tembel liste, kaydırınca kurulur
      if (w is QuizMenuScreen) {
        await tester.scrollUntilVisible(find.text('Alana göre test'), 300, scrollable: find.byType(Scrollable).first);
        await tester.drag(find.byType(Scrollable).first, const Offset(0, -300));
        await tester.pump();
      }
      expect(find.byType(AlanGorseli), findsWidgets);
      expect(tester.takeException(), isNull);
    }
    expect(find.text('Sınavda 20 soru'), findsNothing); // kapalı şema ekranında başlık yok
    await tester.pumpWidget(MaterialApp(key: UniqueKey(), home: AreaScreen(area: areaById('fikih'))));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Sınavda 20 soru'), findsOneWidget);
    store.replaceAllSync({'v': 1});
  });
}

// ---------------------------------------------------------------- akıllı günlük çalışma (A aşaması)

void gunlukTestleri() {
  Future<(GunlukPlan, Content)> kur() async {
    final c = await Content.load();
    final plan = await PlanHafta.yukle();
    final agac = await KonuAgaci.yukle();
    return (GunlukPlan(plan, agac, (m) => maddeDakikasi(c.entries[m])), c);
  }

  Store yeniStore() {
    final s = Store();
    s.dir = Directory.systemTemp.createTempSync('rehber-gunluk');
    s.imgDir = Directory('${s.dir.path}/gorseller')..createSync();
    return s;
  }

  // 3. hafta (21–27 Aralık 2026): pazartesi sınavı 13
  final pzt = gunNo(DateTime(2026, 12, 21));

  // eski sürümün yazdığı biçimde, bütün eski alanları dolu bir veri dosyası
  Map<String, dynamic> eskiDosya() => jsonDecode(jsonEncode({
        'v': 1,
        'notes': [
          {'id': 'n1', 'e': 'abdest-gusul-farzlari', 't': 'not', 'i': [], 'c': 5}
        ],
        'custom': [],
        'overrides': {'teyemmum': 'düzenlenmiş metin'},
        'cards': {
          'abdest-gusul-farzlari': {'b': 2, 'd': 1000}
        },
        'fav': ['teyemmum'],
        'read': ['abdest-gusul-farzlari'],
        'qw': {'Soru metni': 2},
        'hist': ['abdest-gusul-farzlari'],
        'tts': 0.6,
        'ttsv': '',
        'rem': {'on': true, 'h': 21, 'm': 0},
        'dnm': [
          {
            't': 1,
            's': 3000,
            'a': {
              'fikih': [15, 3, 2]
            }
          }
        ],
        'snv': {'13': List.filled(60, 1)},
        'vk': {'pl:3:0': true, 'sy:13:4': true, 'kd:f-namaz:o': true},
        'att': {},
        'bb': {},
        'wc': {
          'x|0': {'b': 1, 'd': 1}
        },
      })) as Map<String, dynamic>;

  test('günlük çalışma 1: tarih → hafta ve gün; plandan önce/sonra rota yok, 4 Nisan sınav günü', () async {
    final (gp, c) = await kur();
    expect(gp.konum(gunNo(DateTime(2026, 12, 6))), isNull);
    final k1 = gp.konum(gunNo(DateTime(2026, 12, 7)))!;
    expect([k1.hafta.no, k1.gun], [1, 0]);
    final k2 = gp.konum(gunNo(DateTime(2026, 12, 20)))!;
    expect([k2.hafta.no, k2.gun], [2, 6]);
    final k3 = gp.konum(pzt)!;
    expect([k3.hafta.no, k3.gun, k3.haftaBasi], [3, 0, pzt]);
    final k4 = gp.konum(gunNo(DateTime(2027, 3, 29)))!;
    expect([k4.hafta.no, k4.gun, k4.sinavGunu], [17, 0, false]);
    final k5 = gp.konum(gunNo(DateTime(2027, 4, 4)))!;
    expect([k5.hafta.no, k5.gun, k5.sinavGunu], [17, 6, true]);
    expect(gp.konum(gunNo(DateTime(2027, 4, 5))), isNull);
    expect(gunTarihi(gunNo(DateTime(2027, 2, 28))), DateTime(2027, 2, 28));
    expect(gunNo(DateTime(2026, 12, 20, 23, 59)), gunNo(DateTime(2026, 12, 20)));
    expect(gunNo(DateTime.now()), today(), reason: 'tekrar kartlarıyla aynı gün sayımı');
    final s = yeniStore();
    expect(gunlukRota(gp, s, gunNo(DateTime(2026, 12, 6)), testSorulari: c.questions), isNull);
    expect(gunlukRota(gp, s, gunNo(DateTime(2027, 4, 5)), testSorulari: c.questions), isNull);
    final r = gunlukRota(gp, s, gunNo(DateTime(2027, 4, 4)), testSorulari: c.questions)!;
    expect(r.sinavGunu, isTrue);
    expect(r.hepsi, isEmpty);
  });

  test('günlük çalışma 2: her haftanın maddeleri günlere tam bir kez dağılır, ön koşul önce gelir, 9 ek konu onaylanan haftada', () async {
    final (gp, c) = await kur();
    final agac = gp.agac;
    final plandaki = {for (final h in gp.plan) ...h.maddeler};
    final ekTum = <String>[];
    final tumKonular = <String>{};
    for (final h in gp.plan) {
      final b = gp.hafta(h);
      expect(b.gunler.length, 7);
      final gunMaddeleri = [for (final g in b.gunler) ...g.maddeler];
      final ekBuHafta = [for (final e in ekKonular) if (e.hafta == h.no) ...gp.ekMaddeler[e.konu]!];
      expect(gunMaddeleri.length, gunMaddeleri.toSet().length, reason: 'hafta ${h.no}: bir madde iki kez');
      expect(gunMaddeleri.toSet(), {...h.maddeler, ...ekBuHafta}, reason: 'hafta ${h.no}: eksik ya da fazla madde');
      expect(b.maddeler.toSet(), gunMaddeleri.toSet());
      expect(b.gunler[5].maddeler, isEmpty);
      expect(b.gunler[6].maddeler, isEmpty);
      expect(b.gunler[5].soruKonulari, b.konular, reason: 'cumartesi haftanın konularından soru');
      expect(b.gunler[6].konular, isEmpty);
      expect(b.gunler[6].soruKonulari, isEmpty);
      if (h.no >= 16) expect(gunMaddeleri, isEmpty);
      if (h.maddeler.length >= 5) {
        expect(b.gunler.take(5).every((g) => g.maddeler.isNotEmpty), isTrue, reason: 'hafta ${h.no}: boş iş günü');
      }
      for (final m in gunMaddeleri) {
        expect(c.entries.containsKey(m), isTrue, reason: m);
      }
      ekTum.addAll(ekBuHafta);
      tumKonular.addAll(b.konular);
      int? ilkGun(String k) {
        for (final g in b.gunler.take(5)) {
          if (g.konular.contains(k)) return g.gun;
        }
        return null;
      }

      for (final k in b.konular) {
        for (final o in agac.konu(k)!.onKosul) {
          final go = ilkGun(o), gk = ilkGun(k);
          if (go != null && gk != null) expect(go, lessThanOrEqualTo(gk), reason: 'hafta ${h.no}: ön koşul $o, $k konusundan sonra');
        }
      }
      for (final e in ekKonular.where((e) => e.hafta == h.no)) {
        expect(b.konular, contains(e.konu), reason: 'hafta ${h.no}: ek konu ${e.konu}');
        if (e.sonra == null) {
          expect(ilkGun(e.konu), 0, reason: e.konu);
        } else {
          expect(ilkGun(e.sonra!), isNotNull, reason: '${e.konu} bağlı konusu ${e.sonra} bu hafta yok');
          expect(ilkGun(e.konu)!, greaterThanOrEqualTo(ilkGun(e.sonra!)!), reason: e.konu);
        }
      }
    }
    // ek maddeler: hiçbiri planda değil, her biri bir kez, 9 ek konunun plan dışı bütün maddeleri
    expect(ekTum.where(plandaki.contains), isEmpty);
    expect(ekTum.length, ekTum.toSet().length);
    expect(ekTum.toSet(), {
      for (final e in ekKonular)
        for (final m in agac.konu(e.konu)!.maddeler)
          if (!plandaki.contains(m)) m
    });
    // 57 plan konusu + 9 ek konu = 66 alt konunun hepsi bir haftada
    expect(ekKonular.length, 9);
    expect(tumKonular, agac.konular.keys.toSet());
  });

  test('günlük çalışma 3: 1–16. haftada pazartesi–cumartesi günde bir sınav, 17. haftada 97–100 ilk dört gün; 100 sınav bir kez', () async {
    final (gp, _) = await kur();
    final hepsi = <int>[];
    for (final h in gp.plan) {
      final b = gp.hafta(h);
      for (var g = 0; g < 7; g++) {
        expect(b.gunler[g].sinav, g < 6 && g < h.sinavlar.length ? h.sinavlar[g] : null, reason: 'hafta ${h.no} gün $g');
      }
      final l = [for (final g in b.gunler) if (g.sinav != null) g.sinav!];
      expect(l, h.sinavlar);
      hepsi.addAll(l);
    }
    expect(hepsi.length, 100);
    expect(hepsi.toSet().length, 100);
    expect([for (final g in gp.hafta(gp.plan[15]).gunler) g.sinav], [91, 92, 93, 94, 95, 96, null]);
    expect([for (final g in gp.hafta(gp.plan.last).gunler) g.sinav], [97, 98, 99, 100, null, null, null]);
  });

  test('günlük çalışma 4: bitti bilgisi var olan kayıtlardan; konu sayfası maddeyi okunmuş saymaz, kart kendiliğinden eklenmez', () async {
    final (gp, c) = await kur();
    final s = yeniStore();
    s.gunlukBaslangic = pzt;
    GunlukRota rota() => gunlukRota(gp, s, pzt, testSorulari: c.questions)!;
    var r = rota();
    final g0 = gp.hafta(r.konum.hafta).gunler[0];
    expect(r.konum.hafta.no, 3);
    expect(g0.sinav, 13);
    expect(r.adimIsleri(RotaAdim.yeniKonu).map((i) => i.id), [for (final k in g0.konular) 'konu:$k']);
    expect(r.adimIsleri(RotaAdim.konuOgrenme).map((i) => i.id), [for (final m in g0.maddeler) 'madde:$m']);
    expect(r.isler.map((i) => i.id), containsAll(['konusoru', 'sinav:13:1', 'sinav:13:2', 'gunsonu']));
    expect(r.isler.firstWhere((i) => i.id == 'konusoru').adet, konuSoruAdedi);
    expect(r.yuzde, 0);
    expect(r.hafifletildi, isFalse);
    // adımlar sırasıyla
    final sira = [for (final i in r.isler) i.adim.index];
    expect(sira, [...sira]..sort());
    // konu sayfasını açmak maddeyi okunmuş saymaz
    s.gunKaydi(pzt).konular.addAll(g0.konular);
    r = rota();
    expect(r.adimIsleri(RotaAdim.yeniKonu).every((i) => i.bitti), isTrue);
    expect(r.adimIsleri(RotaAdim.konuOgrenme).any((i) => i.bitti), isFalse);
    // madde okununca (var olan read alanı) biter
    s.read.addAll(g0.maddeler);
    r = rota();
    expect(r.adimIsleri(RotaAdim.konuOgrenme).every((i) => i.bitti), isTrue);
    // özellikten önce çözülmüş sınav bitmiş sayılır; yarım sınav yarım
    s.sinav[13] = List.filled(60, 0);
    r = rota();
    expect(r.isler.where((i) => i.id.startsWith('sinav:13:')).every((i) => i.bitti), isTrue);
    s.sinav[13] = [...List.filled(45, 1), ...List.filled(15, -1)];
    r = rota();
    expect(r.isler.firstWhere((i) => i.id == 'sinav:13:1').bitti, isTrue);
    expect(r.isler.firstWhere((i) => i.id == 'sinav:13:2').tamam, closeTo(0.5, 1e-9));
    // tekrar kartı: zamanı gelen yoksa adım yok; varsa bekler, değerlendirilince biter
    expect(r.isler.any((i) => i.id == 'kartlar'), isFalse);
    s.cards['teyemmum'] = CardState(1, pzt);
    r = rota();
    expect([r.isler.firstWhere((i) => i.id == 'kartlar').adet, r.isler.firstWhere((i) => i.id == 'kartlar').tamam], [1, 0]);
    s.cards['teyemmum']!.due = pzt + 3;
    s.gunKaydi(pzt).kart = 1;
    r = rota();
    expect(r.isler.firstWhere((i) => i.id == 'kartlar').bitti, isTrue);
    // maddeler tekrar kartlarına kendiliğinden eklenmedi
    expect(s.cards.keys, ['teyemmum']);
    // konu soruları: bugünün konularından cevaplananlar sayılır, başka konudan sayılmaz
    final konuSorusu = gp.agac.konuSorulari(g0.konular.last).first;
    final baskaKonu = gp.agac.konuSorulari('s-hicret').isNotEmpty ? gp.agac.konuSorulari('s-hicret').first : gp.agac.konuSorulari('s-medine').first;
    s.gunKaydi(pzt).soruCevap[konuSorusu] = true;
    s.gunKaydi(pzt).soruCevap[baskaKonu] = true;
    r = rota();
    expect(r.isler.firstWhere((i) => i.id == 'konusoru').tamam, closeTo(1 / konuSoruAdedi, 1e-9));
    // sınav ekranındaki cevap konu sorusu sayılmaz
    s.gunKaydi(pzt).sinavCevap['s:13:0'] = true;
    r = rota();
    expect(r.isler.firstWhere((i) => i.id == 'konusoru').tamam, closeTo(1 / konuSoruAdedi, 1e-9));
    // gün sonu
    s.gunKaydi(pzt).kapandi = true;
    r = rota();
    expect(r.isler.firstWhere((i) => i.id == 'gunsonu').bitti, isTrue);
    // yüzde dakikaya göre
    expect(r.yuzde, closeTo(r.biten / r.toplam, 1e-9));
    expect(r.yuzde, inExclusiveRange(0, 1));
  });

  test('günlük çalışma 5: takvim kaymaz; geciken iş telafi payına (hedefin %30\'u), sığmayan pazara; geçen hafta ve başlangıç öncesi geciken sayılmaz', () async {
    final (gp, c) = await kur();
    final s = yeniStore();
    s.gunlukBaslangic = pzt;
    final sal = pzt + 1;
    var r = gunlukRota(gp, s, sal, testSorulari: c.questions)!;
    final b = gp.hafta(r.konum.hafta);
    // bugünün kendi işleri yerinde
    expect(r.isler.where((i) => i.adim == RotaAdim.konuOgrenme).map((i) => i.id), [for (final m in b.gunler[1].maddeler) 'madde:$m']);
    expect(r.isler.map((i) => i.id), containsAll(['sinav:14:1', 'sinav:14:2']));
    // dünün işleri ya telafide ya ertelenende: hiçbiri kaybolmaz
    final dun = [for (final k in b.gunler[0].konular) 'konu:$k', for (final m in b.gunler[0].maddeler) 'madde:$m', 'sinav:13:1', 'sinav:13:2'];
    final telafi = r.telafi.map((i) => i.id).toSet(), ert = r.ertelenen.map((e) => e.isi.id).toSet();
    for (final id in dun) {
      expect(telafi.contains(id) || ert.contains(id), isTrue, reason: id);
    }
    expect(telafi.length + ert.length, dun.length);
    expect(r.telafi.fold(0.0, (a, i) => a + i.kalan), lessThanOrEqualTo(180 * telafiPayi + 1e-9));
    expect(r.telafi.every((i) => i.gelinenGun == 0), isTrue);
    // maddeler sınavdan önce gelir; 45 dakikalık sınav yarısı payı aşar, pazara kalır
    expect(telafi, containsAll([for (final m in b.gunler[0].maddeler) 'madde:$m']));
    expect(r.ertelenen.map((e) => (e.isi.id, e.neden)), containsAll([('sinav:13:1', ErtelemeNedeni.telafiPayi), ('sinav:13:2', ErtelemeNedeni.telafiPayi)]));
    // bugün bitirilen geciken iş bugünün emeği: rotada bitti görünür
    final ilk = b.gunler[0].maddeler.first;
    s.read.add(ilk);
    s.gunKaydi(sal).maddeler.add(ilk);
    r = gunlukRota(gp, s, sal, testSorulari: c.questions)!;
    expect(r.telafi.firstWhere((i) => i.id == 'madde:$ilk').bitti, isTrue);
    // daha önce (bugün değil) bitirilen geciken sayılmaz
    final ikinci = b.gunler[0].maddeler[1];
    s.read.add(ikinci);
    r = gunlukRota(gp, s, sal, testSorulari: c.questions)!;
    expect(r.hepsi.any((i) => i.id == 'madde:$ikinci'), isFalse);
    // başlangıç bugünse ya da hiç başlamadıysa geciken yok
    s.gunlukBaslangic = sal;
    r = gunlukRota(gp, s, sal, testSorulari: c.questions)!;
    expect([r.telafi, r.ertelenen], [isEmpty, isEmpty]);
    s.gunlukBaslangic = null;
    r = gunlukRota(gp, s, sal, testSorulari: c.questions)!;
    expect([r.telafi, r.ertelenen], [isEmpty, isEmpty]);
    // geçen haftadan başlansa da geçen haftanın işleri rotaya girmez
    s.gunlukBaslangic = pzt - 7;
    r = gunlukRota(gp, s, sal, testSorulari: c.questions)!;
    expect({...r.telafi.map((i) => i.id), ...r.ertelenen.map((e) => e.isi.id)}.difference(dun.toSet()), isEmpty);
    final kalan = oncekiHaftalardanKalan(gp, s, sal);
    expect(kalan.sinavlar, [for (var n = 1; n <= 12; n++) n]);
    expect(kalan.maddeler.toSet(), {...gp.plan[0].maddeler, ...gp.plan[1].maddeler});
    // pazar: haftanın geciken işleri bir günlük hedefe kadar; fazlası listede (pazarSiniri)
    s.gunlukBaslangic = pzt;
    r = gunlukRota(gp, s, pzt + 6, testSorulari: c.questions)!;
    expect(r.telafi.fold(0.0, (a, i) => a + i.kalan), lessThanOrEqualTo(180 + 1e-9));
    expect(r.ertelenen, isNotEmpty);
    expect(r.ertelenen.every((e) => e.neden == ErtelemeNedeni.pazarSiniri), isTrue);
    final hafta = <String>{
      for (var g = 0; g < 6; g++) ...[
        for (final k in b.gunler[g].konular) 'konu:$k',
        for (final m in b.gunler[g].maddeler) if (m != ilk && m != ikinci) 'madde:$m',
        if (b.gunler[g].sinav != null) ...['sinav:${b.gunler[g].sinav}:1', 'sinav:${b.gunler[g].sinav}:2'],
      ]
    };
    expect({...r.telafi.map((i) => i.id), ...r.ertelenen.map((e) => e.isi.id)}, hafta);
    expect(r.isler.where((i) => i.adim == RotaAdim.konuOgrenme || i.id.startsWith('sinav:')), isEmpty, reason: 'pazar yeni iş yok');
  });

  test('günlük çalışma 6: hedef aşılınca önce konu soruları 5\'e iner, sonra başlanmamış sınav yarıları ertelenir; yeni konu, madde, kart ve yanlış düşmez', () async {
    final (gp, c) = await kur();
    final s = yeniStore();
    s.gunlukBaslangic = pzt;
    s.cards['teyemmum'] = CardState(1, pzt);
    s.gunKaydi(pzt).sinavCevap['s:5:5'] = false; // bugünün bir yanlışı
    final tam = gunlukRota(gp, s, pzt, testSorulari: c.questions)!;
    expect(tam.hafifletildi, isFalse);
    expect(tam.toplam, lessThanOrEqualTo(180));
    s.gunlukHedefKaydet(60);
    expect(s.gunlukHedef, 60);
    var r = gunlukRota(gp, s, pzt, testSorulari: c.questions)!;
    expect(r.hafifletildi, isTrue);
    expect(r.isler.firstWhere((i) => i.id == 'konusoru').adet, hafifKonuSoruAdedi);
    expect(r.ertelenen.map((e) => (e.isi.id, e.neden)).toSet(), {('sinav:13:2', ErtelemeNedeni.hedef), ('sinav:13:1', ErtelemeNedeni.hedef)});
    // hiçbir iş silinmedi: bugünün işleri + ertelenenler = hafifletilmemiş rota
    expect({...r.isler.map((i) => i.id), ...r.ertelenen.map((e) => e.isi.id)}, tam.isler.map((i) => i.id).toSet());
    for (final a in [RotaAdim.yeniKonu, RotaAdim.konuOgrenme, RotaAdim.yanlisAnalizi, RotaAdim.tekrar, RotaAdim.gunSonu]) {
      expect(r.adimIsleri(a).map((i) => i.id), tam.adimIsleri(a).map((i) => i.id), reason: '$a');
    }
    expect(r.adimIsleri(RotaAdim.yanlisAnalizi).map((i) => i.id), ['yanlis:s:5:5']);
    // başlanmış yarı ertelenmez
    s.sinav[13] = List.filled(60, -1)..[0] = 2;
    r = gunlukRota(gp, s, pzt, testSorulari: c.questions)!;
    expect(r.isler.map((i) => i.id), contains('sinav:13:1'));
    expect(r.ertelenen.map((e) => e.isi.id), ['sinav:13:2']);
    // yüzde dakikaya göre: 60 soruluk sınav (90 dk) bir maddeden ağır basar
    s.gunlukHedefKaydet(180);
    s.sinav.remove(13);
    r = gunlukRota(gp, s, pzt, testSorulari: c.questions)!;
    expect(r.isler.where((i) => i.id.startsWith('sinav:13:')).fold(0.0, (a, i) => a + i.dakika), 90);
    s.read.addAll(gp.hafta(r.konum.hafta).gunler[0].maddeler);
    r = gunlukRota(gp, s, pzt, testSorulari: c.questions)!;
    final maddeDk = r.adimIsleri(RotaAdim.konuOgrenme).fold(0.0, (a, i) => a + i.dakika);
    expect(r.yuzde, closeTo(maddeDk / r.toplam, 1e-9));
  });

  test('günlük çalışma 7: yanlış soru 1 gün sonra gelir; tekrarda yanlışsa 3, sonra 7 gün; doğru döngüyü bitirir; ikiz soru; eski yanlışlar günde 15', () async {
    // C aşaması kuralı (kullanıcı, 20 Aralık 2026): ilk yanlış → 1 gün; tekrarda yanlış → 3 gün; yine yanlış → 7 gün (sonra 7'şer);
    // zamanında doğru → döngü tamam. Zamanı gelmemiş plan cevaptan etkilenmez.
    var t = yanlisTekrarSonraki(null, false, 1000)!;
    expect([t.basamak, t.vade, t.tamam], [0, 1001, false]);
    expect(identical(yanlisTekrarSonraki(t, true, 1000), t), isTrue, reason: 'zamanından önce doğru: plan değişmez');
    expect(identical(yanlisTekrarSonraki(t, false, 1000), t), isTrue, reason: 'zamanından önce yanlış: ikinci plan açılmaz');
    t = yanlisTekrarSonraki(t, false, 1001)!;
    expect([t.basamak, t.vade], [1, 1004]);
    t = yanlisTekrarSonraki(t, false, 1004)!;
    expect([t.basamak, t.vade], [2, 1011]);
    t = yanlisTekrarSonraki(t, false, 1011)!;
    expect([t.basamak, t.vade], [2, 1018], reason: '7 günden sonra 7 günde bir');
    t = yanlisTekrarSonraki(t, true, 1018)!;
    expect(t.tamam, isTrue);
    expect(identical(yanlisTekrarSonraki(t, true, 1030), t), isTrue);
    final u = yanlisTekrarSonraki(t, false, 1030)!;
    expect([u.basamak, u.vade], [0, 1031], reason: 'tamamlanmış soru yeniden yanlış: aynı kayıtta yeni döngü');
    expect(yanlisTekrarSonraki(null, true, 5), isNull);
    // Store üzerinden: zamanı gelen tekrar çözülünce günün kaydına geçer
    final s = yeniStore();
    s.yanlisTekrarIsle('s:5:3', false, 1000);
    expect(s.yanlisTekrar['s:5:3']!.vade, 1001);
    s.yanlisTekrarIsle('s:5:3', true, 1001);
    expect(s.gunKaydi(1001).tekrarEdilen, {'s:5:3'});
    expect(s.yanlisTekrar['s:5:3']!.tamam, isTrue);
    s.yanlisTekrarIsle('s:5:3', false, 1002);
    expect([s.yanlisTekrar['s:5:3']!.basamak, s.yanlisTekrar['s:5:3']!.vade], [0, 1003]);
    // rota: zamanı gelen yanlış tekrarları 5. adımda
    final (gp, c) = await kur();
    final s2 = yeniStore();
    s2.yanlisTekrar['s:5:4'] = YanlisTekrar(0, pzt);
    s2.yanlisTekrar['s:5:6'] = YanlisTekrar(1, pzt + 2);
    var r = gunlukRota(gp, s2, pzt, testSorulari: c.questions)!;
    final yt = r.isler.firstWhere((i) => i.id == 'ytekrar');
    expect([yt.adet, yt.tamam], [1, 0]);
    s2.yanlisTekrarIsle('s:5:4', true, pzt);
    r = gunlukRota(gp, s2, pzt, testSorulari: c.questions)!;
    expect(r.isler.firstWhere((i) => i.id == 'ytekrar').bitti, isTrue);
    // ikiz soru: aynı bilgiyi soran, cevaplanmamış ve saklı olmayan soru önce
    final agac = gp.agac;
    bool sakli(String x) => x.startsWith('s:') && int.parse(x.split(':')[1]) >= sakliSinavIlk;
    final kume = agac.kumeler.firstWhere((k) => k.length >= 2 && !k.any(sakli));
    expect(tekrarSorusu(kume[0], agac, {}), kume[1]);
    expect(tekrarSorusu(kume[0], agac, {...kume.skip(1)}), kume[0], reason: 'ikizleri cevaplanmış');
    final sakliKume = agac.kumeler.where((k) => k.length == 2 && sakli(k[1]) && !sakli(k[0]));
    if (sakliKume.isNotEmpty) expect(tekrarSorusu(sakliKume.first[0], agac, {}), sakliKume.first[0], reason: '91–100 saklı');
  });

  test('günlük çalışma 7b: konu soruları cevaplanmamış, 1–90. sınavlardan (bu hafta ve yarım sınav hariç), sınav başına en fazla 8; aynı gün aynı sonuç', () async {
    final (gp, c) = await kur();
    final s = yeniStore();
    final konular = gp.hafta(gp.plan[2]).gunler[0].soruKonulari;
    final l = gununKonuSorulari(gp, s, pzt, c.questions);
    expect(l.length, konuSoruAdedi);
    expect(gununKonuSorulari(gp, s, pzt, c.questions), l, reason: 'aynı gün aynı sonuç');
    expect(l.toSet().length, l.length);
    for (final id in l) {
      expect(konular, contains(gp.agac.soruKonusu(id)), reason: id);
      if (id.startsWith('s:')) {
        final n = int.parse(id.split(':')[1]);
        expect(n, lessThan(sakliSinavIlk));
        expect(gp.plan[2].sinavlar, isNot(contains(n)), reason: 'bu haftanın sınavı');
      }
    }
    // cevaplanan sorular yeniden verilmez (konu testi, madde testi ve sınav ekranı)
    for (final id in l) {
      if (id.startsWith('s:')) {
        s.konuCevapKaydet(id, 0, false);
      } else {
        s.markQuiz(c.questions[int.parse(id.split(':')[1])], true);
      }
    }
    final l2 = gununKonuSorulari(gp, s, pzt, c.questions);
    expect(l2.toSet().intersection(l.toSet()), isEmpty);
    expect(cevaplananSorular(s, c.questions), containsAll(l));
    final sinavdan = l2.firstWhere((x) => x.startsWith('s:'), orElse: () => '');
    if (sinavdan.isNotEmpty) {
      final p = sinavdan.split(':');
      final n = int.parse(p[1]);
      s.sinav[n] = List.filled(60, -1)..[int.parse(p[2])] = 1; // yarım sınav
      final l3 = gununKonuSorulari(gp, s, pzt, c.questions);
      expect(l3.where((x) => x.startsWith('s:$n:')), isEmpty, reason: 'yarım bırakılan sınavdan konu sorusu verilmez');
    }
    // sınav başına sınır ve saklı sınavlar
    final cok = konuSorulariSec(agac: gp.agac, konular: gp.agac.konular.keys.toList(), adet: 3000, cevaplanan: const {});
    final say = <int, int>{};
    for (final id in cok.where((x) => x.startsWith('s:'))) {
      final n = int.parse(id.split(':')[1]);
      say[n] = (say[n] ?? 0) + 1;
    }
    expect(say.keys.where((n) => n >= sakliSinavIlk), isEmpty);
    expect(say.values.every((v) => v <= sinavBasinaKonuSorusu), isTrue);
    expect(cok.where((x) => x.startsWith('q:')).length, greaterThan(200), reason: 'madde testi soruları da kullanılır');
    // önce madde testi soruları
    final tek = konuSorulariSec(agac: gp.agac, konular: ['f-namaz'], adet: 3, cevaplanan: const {});
    if (gp.agac.konuSorulari('f-namaz').any((x) => x.startsWith('q:'))) expect(tek.first, startsWith('q:'));
  });

  test('günlük çalışma 8: eski veri dosyası okunur, eski alanlar aynen kalır, yeni alan yazılmaz; bozuk yeni alan eski veriyi bozmaz', () {
    final eski = eskiDosya();
    final s = Store()..replaceAllSync(eskiDosya());
    expect([s.gunluk, s.konuCevap, s.yanlisTekrar], [isEmpty, isEmpty, isEmpty]);
    expect([s.gunlukHedef, s.gunlukBaslangic], [180, null]);
    final j1 = jsonEncode(s.toJson());
    final out = jsonDecode(j1) as Map<String, dynamic>;
    for (final k in eski.keys) {
      expect(out[k], eski[k], reason: k);
    }
    expect(out.keys.toSet().difference(eski.keys.toSet()), isEmpty, reason: 'boşken yeni anahtar yazılmaz');
    final t = Store()..replaceAllSync(out);
    expect(jsonEncode(t.toJson()), j1, reason: 'gidiş-dönüş birebir');
    // bozuk yeni alanlar: eski veriler yine yüklenir
    final bozuk = eskiDosya()
      ..['gl'] = {'x': 5}
      ..['yt'] = 'bozuk'
      ..['ks'] = {'s:1:1': 'a'}
      ..['ga'] = 'b';
    final u = Store()..replaceAllSync(bozuk);
    expect(u.read, {'abdest-gusul-farzlari'});
    expect(u.sinav[13]!.length, 60);
    expect(u.cards['abdest-gusul-farzlari']!.box, 2);
    expect([u.gunluk, u.konuCevap, u.yanlisTekrar], [isEmpty, isEmpty, isEmpty]);
    expect(u.gunlukHedef, 180);
  });

  test('günlük çalışma 9: yeni alanlar kaydedilip geri okunur; eski yedek geri yüklenince yeni alanlar boş gelir', () {
    final s = yeniStore();
    s.gunKaydi(1000)
      ..maddeler.add('abdest-gusul-farzlari')
      ..konular.add('f-namaz')
      ..kart = 3
      ..sinavCevap['s:1:2'] = false
      ..soruCevap['t:abc'] = true
      ..bakilan.add('s:1:2')
      ..tekrarEdilen.add('s:1:9')
      ..secilen.addAll(['q:1', 's:2:3'])
      ..saniye = 120
      ..kapandi = true
      ..not = 'iyi gün';
    s.konuCevap['s:4:5'] = const KonuCevap(2, 1000);
    s.yanlisTekrar['s:1:2'] = const YanlisTekrar(1, 1004);
    s.gunlukHedef = 150;
    s.gunlukBaslangic = 990;
    final j = jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>;
    expect(j.keys, containsAll(['gl', 'ks', 'yt', 'ga']));
    final t = Store()..replaceAllSync(j);
    expect(jsonEncode(t.toJson()), jsonEncode(s.toJson()));
    final g = t.gunluk[1000]!;
    expect(g.maddeler, {'abdest-gusul-farzlari'});
    expect(g.konular, {'f-namaz'});
    expect(g.kart, 3);
    expect(g.sinavCevap, {'s:1:2': false});
    expect(g.soruCevap, {'t:abc': true});
    expect([g.bakilan, g.tekrarEdilen], [
      {'s:1:2'},
      {'s:1:9'}
    ]);
    expect(g.secilen, ['q:1', 's:2:3']);
    expect([g.saniye, g.kapandi, g.not], [120, true, 'iyi gün']);
    expect([t.konuCevap['s:4:5']!.cevap, t.konuCevap['s:4:5']!.gun], [2, 1000]);
    expect([t.yanlisTekrar['s:1:2']!.basamak, t.yanlisTekrar['s:1:2']!.vade], [1, 1004]);
    expect([t.gunlukHedef, t.gunlukBaslangic], [150, 990]);
    // eski yedek
    t.replaceAllSync(eskiDosya());
    expect([t.gunluk, t.konuCevap, t.yanlisTekrar], [isEmpty, isEmpty, isEmpty]);
    expect([t.gunlukHedef, t.gunlukBaslangic], [180, null]);
    expect(t.read, {'abdest-gusul-farzlari'});
  });

  test('günlük çalışma 10: rota hesabı ve günlük kayıt eski kayıtlara dokunmaz; konu sorusu cevabı sınav cevaplarına yazılmaz', () async {
    final (gp, c) = await kur();
    String planIzi() => jsonEncode([
          for (final h in gp.plan) [h.no, h.bas.toIso8601String(), h.baslik, h.gorevler, h.maddeler, h.sinavlar]
        ]);
    final planOnce = planIzi();
    final s = yeniStore();
    s.replaceAllSync(eskiDosya());
    Map<String, dynamic> eskiAlanlar() =>
        (jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>)..removeWhere((k, _) => const {'gl', 'ks', 'yt', 'ga'}.contains(k));
    Set<String> degisen(Map<String, dynamic> a, Map<String, dynamic> b) => {
          for (final k in {...a.keys, ...b.keys})
            if (jsonEncode(a[k]) != jsonEncode(b[k])) k
        };
    final once = eskiAlanlar();
    // planın her günü için hesap: yalnızca okur, kayıt açmaz
    for (var g = gunNo(DateTime(2026, 12, 6)); g <= gunNo(DateTime(2027, 4, 5)); g++) {
      gunlukRota(gp, s, g, testSorulari: c.questions);
      gununKonuSorulari(gp, s, g, c.questions);
    }
    for (final h in gp.plan) {
      for (var g = 0; g < 7; g++) {
        gunIlerlemesi(gp, s, h, g);
      }
    }
    oncekiHaftalardanKalan(gp, s, gunNo(DateTime(2027, 3, 1)));
    expect(degisen(once, eskiAlanlar()), isEmpty);
    expect(s.gunluk, isEmpty);
    expect(planIzi(), planOnce, reason: 'plan değişmedi');
    // yalnızca günlük alanlara yazan işlemler
    s.gunlukKonuAcildi('f-namaz');
    s.gunlukBakildi('s:13:4');
    s.konuCevapKaydet('s:20:5', 1, false);
    s.yanlisTekrarIsle('s:20:6', false);
    s.gunlukHedefKaydet(150);
    s.gunlukBaslat();
    s.gunlukSinavCevap(13, 7, true);
    s.gunuKapat('not');
    expect(degisen(once, eskiAlanlar()), isEmpty);
    expect(s.sinav.containsKey(20), isFalse, reason: 'konu sorusu sınav cevaplarına yazılmaz');
    expect(s.konuCevap['s:20:5']!.cevap, 1);
    expect(s.yanlisTekrar.keys, containsAll(['s:20:5', 's:20:6']));
    expect(s.gunlukBaslangic, today());
    final bugun = s.gunKaydi();
    expect(bugun.konular, {'f-namaz'});
    expect(bugun.soruCevap, {'s:20:5': false});
    expect(bugun.sinavCevap, {'s:13:7': true});
    expect(bugun.kapandi, isTrue);
    // var olan işlemler yalnızca kendi alanlarını değiştirir, günü de kaydeder
    var a = eskiAlanlar();
    s.visit('teyemmum');
    expect(degisen(a, eskiAlanlar()), {'read', 'hist'});
    expect(s.gunKaydi().maddeler, contains('teyemmum'));
    a = eskiAlanlar();
    s.grade('abdest-gusul-farzlari', true);
    expect(degisen(a, eskiAlanlar()), {'cards'});
    expect(s.gunKaydi().kart, 1);
    a = eskiAlanlar();
    final q = c.questions.firstWhere((x) => !s.quizWrong.containsKey(qKey(x)));
    s.markQuiz(q, true);
    expect(degisen(a, eskiAlanlar()), isEmpty);
    expect(s.gunKaydi().soruCevap[testSoruKimligi(q)], isTrue);
    a = eskiAlanlar();
    s.sinavOgrendim(13, 5);
    expect(degisen(a, eskiAlanlar()), {'vk'});
    expect(s.gunKaydi().bakilan, containsAll(['s:13:4', 's:13:5']));
    expect(planIzi(), planOnce);
  });

  testWidgets('günlük çalışma 11: plan görevi rotada ve plan ekranında aynı kutu; hazır sınav cevabı günlük kayda geçer', (tester) async {
    tester.view.physicalSize = const Size(1200, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    content = (await tester.runAsync(() => Content.load()))!;
    final plan = (await tester.runAsync(() => PlanHafta.yukle()))!;
    await tester.runAsync(() async {
      await Baglanti.yukle();
      await sinavYukle(1);
    });
    final tmp = Directory.systemTemp.createTempSync('rehber-gunluk-ekran');
    store.dir = tmp;
    store.imgDir = Directory('${tmp.path}/gorseller')..createSync();
    store.replaceAllSync({'v': 1});
    final h = plan[2];
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: SingleChildScrollView(child: HaftaKart(h: h, acik: true, vurgu: false)))));
    await tester.pump();
    expect(planGorevleri(h, store).any((g) => g.yapildi), isFalse);
    await tester.tap(find.byType(CheckboxListTile).first);
    await tester.pump();
    expect(planGorevleri(h, store).first.yapildi, isTrue, reason: 'plan ekranında işaretlenen rotada görünür');
    planGoreviIsaretle(store, h, 1, true);
    await tester.pumpWidget(MaterialApp(key: UniqueKey(), home: Scaffold(body: SingleChildScrollView(child: HaftaKart(h: h, acik: true, vurgu: false)))));
    await tester.pump();
    expect(tester.widget<CheckboxListTile>(find.byType(CheckboxListTile).at(1)).value, isTrue, reason: 'rotada işaretlenen plan ekranında görünür');
    planGoreviIsaretle(store, h, 1, false);
    expect(store.visual.containsKey('pl:${h.no}:1'), isFalse);
    final sinavGorevi = planGorevleri(h, store).firstWhere((g) => g.metin.startsWith('Sınav'));
    expect(sinavGorevi.ipucu, 'Biten sınav: 0 / 6');
    store.sinav[13] = List.filled(60, 0);
    expect(planGorevleri(h, store).firstWhere((g) => g.metin.startsWith('Sınav')).ipucu, 'Biten sınav: 1 / 6');
    // hazır sınav ekranında cevap → günlük kayıt ('s:<sınav>:<sıra>')
    await tester.pumpWidget(MaterialApp(key: UniqueKey(), home: const SinavTestScreen(n: 1)));
    await tester.pump();
    await tester.pump();
    await tester.tap(find.text('Boş bırak, cevabı göster'));
    await tester.pump();
    expect(store.sinav[1]![0], 9);
    expect(store.gunKaydi().sinavCevap, {'s:1:0': false});
    expect(tester.takeException(), isNull);
    store.replaceAllSync({'v': 1});
  });
}

// ---------------------------------------------------------------- akıllı günlük çalışma: ekranlar (B aşaması)

void gunlukEkranTestleri() {
  final pzt = gunNo(DateTime(2026, 12, 21)); // 3. hafta pazartesi, sınav 13

  Future<GunlukPlan> kur(WidgetTester tester, {Size boyut = const Size(1000, 6000)}) async {
    content = (await tester.runAsync(() => Content.load()))!;
    final gp = (await tester.runAsync(() async {
      await Baglanti.yukle();
      for (final n in [13, 14, 15]) {
        await sinavYukle(n);
      }
      return GunlukVeri.yukle();
    }))!;
    tester.view.physicalSize = boyut;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final tmp = Directory.systemTemp.createTempSync('rehber-gunluk-ekran');
    store.dir = tmp;
    store.imgDir = Directory('${tmp.path}/gorseller')..createSync();
    store.replaceAllSync({'v': 1});
    store.gunlukBaslangic = pzt;
    return gp;
  }

  Widget uyg(Widget w, {double yazi = 1}) => MaterialApp(
        key: UniqueKey(),
        builder: (c, child) => MediaQuery(data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(yazi)), child: child!),
        home: w,
      );

  Finder adimda(int no, Finder f) => find.descendant(of: find.byKey(ValueKey('adim-$no')), matching: f);

  Future<void> bekle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  testWidgets('günlük ezber listesi: onay elle verilir, kaydedilir ve hafta sonu eksikler tekrar gösterilir', (tester) async {
    final gp = await kur(tester);
    final h = gp.plan[2];
    final hedef = gp.hafta(h).gunler[0].maddeler.first;
    await tester.pumpWidget(uyg(GunlukScreen(gun: pzt)));
    await tester.pump();
    final kutu = find.byKey(ValueKey('ezber-$hedef'));
    expect(find.byKey(const ValueKey('gunluk-ezber-karti')), findsOneWidget);
    expect(kutu, findsOneWidget);
    expect(store.read.contains(hedef), isFalse, reason: 'ezber onayı okuma kaydından bağımsız olmalı');
    await tester.tap(kutu);
    await tester.pump();
    expect(store.visual['ez:$pzt:$hedef'], isTrue);
    expect(tester.widget<CheckboxListTile>(kutu).value, isTrue);
    // Checkbox callback'i Store.save() işlemini zaten başlatır. Fake-async widget
    // testinde aynı yazma zincirini runAsync ile ikinci kez beklemek deadlock
    // oluşturabilir; burada kalıcı veri şemasına girdiğini ve geri okunabildiğini doğrula.
    final kayit = Store()..replaceAllSync(store.toJson());
    expect(kayit.visual['ez:$pzt:$hedef'], isTrue);

    final cumartesi = gunlukRotaHesapla(gp, pzt + 5)!;
    expect(gununEzberHedefleri(gp, cumartesi, store), gp.hafta(h).maddeler);
    final pazar = gunlukRotaHesapla(gp, pzt + 6)!;
    expect(gununEzberHedefleri(gp, pazar, store), isNot(contains(hedef)));
    expect(tester.takeException(), isNull);
  });

  testWidgets('günlük rota ekranı: 6 adım kartı; madde okununca ve sınav başlayınca kart kendiliğinden güncellenir', (tester) async {
    final gp = await kur(tester);
    final g0 = gp.hafta(gp.plan[2]).gunler[0];
    await tester.pumpWidget(uyg(GunlukScreen(gun: pzt)));
    await tester.pump();
    for (final a in ['Yeni konu', 'Konu öğrenme', 'Soru çözümü', 'Yanlış analizi', 'Akıllı tekrar', 'Gün sonu değerlendirmesi']) {
      expect(find.text(a), findsOneWidget, reason: a);
    }
    for (var no = 1; no <= 6; no++) {
      expect(find.byKey(ValueKey('adim-$no')), findsOneWidget);
    }
    expect(find.text('%0'), findsOneWidget);
    expect(adimda(2, find.text('Bekliyor')), findsOneWidget);
    expect(adimda(2, find.textContaining('dk')), findsWidgets, reason: 'tahmini süre');
    // bir maddeye dokun: madde ekranı açılır, dönünce adım "Sürüyor"
    final ilk = store.resolve(content, g0.maddeler.first)!.title;
    await tester.tap(adimda(2, find.text(ilk)));
    await bekle(tester);
    expect(find.byType(EntryScreen), findsOneWidget);
    expect(store.read, contains(g0.maddeler.first));
    await tester.pageBack();
    await bekle(tester);
    expect(adimda(2, find.text('Sürüyor')), findsOneWidget);
    // hepsi okununca "Tamamlandı" (kullanıcı ayrıca işaretlemez)
    store.read.addAll(g0.maddeler);
    store.gunlukHedefKaydet(180);
    await tester.pump();
    expect(adimda(2, find.text('Tamamlandı')), findsOneWidget);
    // sınav başlayınca soru çözümü sürer; yüzde artar
    expect(adimda(3, find.text('Bekliyor')), findsOneWidget);
    store.sinav[13] = List.filled(60, -1)..[0] = 1;
    store.gunlukHedefKaydet(180);
    await tester.pump();
    expect(adimda(3, find.text('Sürüyor')), findsOneWidget);
    expect(find.text('%0'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Bugün kartı: yüzde, sıradaki adım; Devam et sırayla konuya, maddeye, konu sorularına ve sınava götürür; telafi süresi görünür', (tester) async {
    // var olan madde/konu/sınav ekranlarına da geçildiği için geniş ekran (dar ekran ayrı testte)
    final gp = await kur(tester, boyut: const Size(1000, 2400));
    final g0 = gp.hafta(gp.plan[2]).gunler[0];
    Future<void> kart(int gun) async {
      await tester.pumpWidget(uyg(Scaffold(body: ListView(padding: const EdgeInsets.all(16), children: [GunlukRotaKarti(gun: gun)]))));
      await tester.pump();
    }

    await kart(pzt);
    expect(find.byKey(const ValueKey('gunluk-rota-karti')), findsOneWidget);
    expect(find.text('%0'), findsOneWidget);
    expect(find.textContaining('Sıradaki'), findsOneWidget);
    expect(find.textContaining('kaldı'), findsOneWidget);
    // 1) yeni konu sayfası
    await tester.tap(find.text('Devam et'));
    await bekle(tester);
    expect(tester.widget<KonuScreen>(find.byType(KonuScreen)).id, g0.konular.first);
    await tester.pageBack();
    await bekle(tester);
    // 2) konular açıldıktan sonra madde
    store.gunKaydi(pzt).konular.addAll(g0.konular);
    await kart(pzt);
    await tester.tap(find.text('Devam et'));
    await bekle(tester);
    expect(tester.widget<EntryScreen>(find.byType(EntryScreen)).id, g0.maddeler.first);
    await tester.pageBack();
    await bekle(tester);
    // 3) maddeler okununca günün konu soruları (seçim günlük kayıtta saklanır)
    store.read.addAll(g0.maddeler);
    await kart(pzt);
    await tester.tap(find.text('Devam et'));
    await bekle(tester);
    final test = tester.widget<KonuTestScreen>(find.byType(KonuTestScreen));
    expect(test.soruIdleri.length, konuSoruAdedi);
    expect(store.gunluk[pzt]!.secilen, test.soruIdleri);
    await tester.pageBack();
    await bekle(tester);
    // 4) konu soruları çözülünce günün sınavı
    for (final id in store.gunluk[pzt]!.secilen) {
      store.gunKaydi(pzt).soruCevap[id] = true;
    }
    await kart(pzt);
    await tester.tap(find.text('Devam et'));
    await bekle(tester);
    expect(tester.widget<SinavTestScreen>(find.byType(SinavTestScreen)).n, 13);
    await tester.pageBack();
    await bekle(tester);
    // salı: pazartesinin sınavı geciken iş; telafi süresi kartta
    await kart(pzt + 1);
    expect(find.textContaining('geciken iş'), findsOneWidget);
    expect(find.textContaining('telafi'), findsOneWidget);
    final r = gunlukRotaHesapla(gp, pzt + 1)!;
    expect(r.telafi.map((i) => i.id), contains('sinav:13:1'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('haftalık görünüm: yedi gün, konular, yüzdeler, sınavlar, plan görevleri, geciken ve önceki haftalardan kalanlar', (tester) async {
    final gp = await kur(tester);
    final h = gp.plan[2];
    await tester.pumpWidget(uyg(GunlukScreen(gun: pzt + 1)));
    await tester.pump();
    await tester.tap(find.text('Hafta'));
    await tester.pump();
    for (var g = 0; g < 7; g++) {
      expect(find.byKey(ValueKey('hafta-gun-$g')), findsOneWidget);
      expect(find.descendant(of: find.byKey(ValueKey('hafta-gun-$g')), matching: find.textContaining(gunAdlari[g])), findsOneWidget);
    }
    expect(find.descendant(of: find.byKey(const ValueKey('hafta-gun-1')), matching: find.textContaining('bugün')), findsOneWidget);
    final konu0 = gp.agac.konu(gp.hafta(h).gunler[0].konular.last)!.ad;
    expect(find.descendant(of: find.byKey(const ValueKey('hafta-gun-0')), matching: find.textContaining(konu0)), findsOneWidget);
    for (final n in h.sinavlar) {
      expect(find.text('Sınav $n'), findsWidgets, reason: 'sınav $n');
    }
    for (final g in h.gorevler) {
      expect(find.text(g), findsOneWidget, reason: g);
    }
    expect(find.textContaining('Pazartesi gününden'), findsWidgets, reason: 'geciken işler');
    final kalan = oncekiHaftalardanKalan(gp, store, pzt + 1);
    expect(find.text('${kalan.maddeler.length} madde okunmadı · ${kalan.sinavlar.length} sınav bitmedi'), findsOneWidget);
    // pazartesi bitince yüzdesi %100
    expect(find.descendant(of: find.byKey(const ValueKey('hafta-gun-0')), matching: find.text('%0')), findsOneWidget);
    final g0 = gp.hafta(h).gunler[0];
    store.read.addAll(g0.maddeler);
    store.gunKaydi(pzt).konular.addAll(g0.konular);
    store.sinav[13] = List.filled(60, 0);
    store.gunlukHedefKaydet(180);
    await tester.pump();
    expect(find.descendant(of: find.byKey(const ValueKey('hafta-gun-0')), matching: find.text('%100')), findsOneWidget);
    // plan görevi kutusu plan ekranındakiyle aynı
    await tester.tap(find.byType(CheckboxListTile).first);
    await tester.pump();
    expect(store.visual['pl:${h.no}:0'], isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('yanlış analizi ve gün sonu: doğru cevap ve açıklama görünür, bakılınca adım biter; gün kapatılır', (tester) async {
    await kur(tester);
    store.sinav[13] = List.filled(60, -1)..[0] = 9;
    store.gunKaydi(pzt).sinavCevap['s:13:0'] = false;
    final q = (await tester.runAsync(() => sinavYukle(13)))![0];
    await tester.pumpWidget(uyg(GunlukScreen(gun: pzt)));
    await tester.pump();
    expect(adimda(4, find.text('Bekliyor')), findsOneWidget);
    await tester.tap(adimda(4, find.text('Başla')));
    await bekle(tester);
    expect(find.byType(BugununYanlislariScreen), findsOneWidget);
    await bekle(tester);
    expect(find.text(q.text), findsOneWidget);
    await tester.tap(find.text(q.text));
    await bekle(tester);
    expect(store.gunluk.values.any((g) => g.bakilan.contains('s:13:0')), isTrue);
    expect(find.textContaining('Doğru cevap:'), findsOneWidget);
    expect(find.text(q.explanation.isEmpty ? 'Bu sorunun açıklaması yok.' : 'Açıklama: ${q.explanation}'), findsOneWidget);
    expect(find.text('Bu soruyu boş bıraktın.'), findsOneWidget);
    await tester.pageBack();
    await bekle(tester);
    expect(adimda(4, find.text('Tamamlandı')), findsOneWidget);
    // gün sonu
    await tester.tap(adimda(6, find.text('Başla')));
    await bekle(tester);
    expect(find.byType(GunSonuScreen), findsOneWidget);
    expect(find.text('Yarına kalanlar'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Cenaze namazını yarın tekrar et');
    await tester.ensureVisible(find.text('Günü kapat'));
    await tester.tap(find.text('Günü kapat'));
    await bekle(tester);
    expect(store.gunluk[pzt]!.kapandi, isTrue);
    expect(store.gunluk[pzt]!.not, 'Cenaze namazını yarın tekrar et');
    expect(adimda(6, find.text('Tamamlandı')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('günlük rota: 320×640, 2 kat yazı ve tablette taşma yok (Gün, Hafta, Bugün kartı, yanlışlar, gün sonu)', (tester) async {
    await kur(tester, boyut: const Size(320, 640));
    store.sinav[14] = List.filled(60, -1)..[0] = 9;
    store.gunKaydi(pzt + 1).sinavCevap['s:14:0'] = false;
    store.cards['teyemmum'] = CardState(1, pzt);
    for (final boyut in const [Size(320, 640), Size(320, 7000), Size(1280, 800)]) {
      tester.view.physicalSize = boyut;
      for (final yazi in const [1.0, 2.0]) {
        for (final gun in [pzt + 1, pzt + 5, pzt + 6]) {
          await tester.pumpWidget(uyg(GunlukScreen(gun: gun), yazi: yazi));
          await tester.pump();
          expect(tester.takeException(), isNull, reason: 'Gün $boyut × $yazi, gün ${gun - pzt}');
          await tester.tap(find.text('Hafta'));
          await tester.pump();
          expect(tester.takeException(), isNull, reason: 'Hafta $boyut × $yazi, gün ${gun - pzt}');
        }
        await tester.pumpWidget(uyg(Scaffold(body: ListView(padding: const EdgeInsets.all(16), children: [GunlukRotaKarti(gun: pzt + 1)])), yazi: yazi));
        await tester.pump();
        expect(tester.takeException(), isNull, reason: 'kart $boyut × $yazi');
        await tester.pumpWidget(uyg(BugununYanlislariScreen(gun: pzt + 1), yazi: yazi));
        await bekle(tester);
        if (find.byType(ExpansionTile).evaluate().isNotEmpty) {
          await tester.tap(find.byType(ExpansionTile).first);
          await bekle(tester);
        }
        expect(tester.takeException(), isNull, reason: 'yanlışlar $boyut × $yazi');
        await tester.pumpWidget(uyg(GunSonuScreen(gun: pzt + 6), yazi: yazi));
        await bekle(tester);
        expect(tester.takeException(), isNull, reason: 'gün sonu $boyut × $yazi');
      }
    }
  });

  test('günlük rota: uygulamadan çıkıp dönünce ilerleme ve günlük kayıt korunur (dosyaya yazılıp yeniden okunur)', () async {
    final c = await Content.load();
    final plan = await PlanHafta.yukle();
    final agac = await KonuAgaci.yukle();
    final gp = GunlukPlan(plan, agac, (m) => maddeDakikasi(c.entries[m]));
    final tmp = Directory.systemTemp.createTempSync('rehber-gunluk-kalici');
    final s = Store();
    s.dir = tmp;
    s.imgDir = Directory('${tmp.path}/gorseller')..createSync();
    s.gunlukBaslangic = pzt;
    final g0 = gp.hafta(plan[2]).gunler[0];
    for (final m in g0.maddeler.take(2)) {
      s.read.add(m);
      s.gunKaydi(pzt).maddeler.add(m);
    }
    s.gunKaydi(pzt).konular.add(g0.konular.first);
    s.sinav[13] = List.filled(60, -1)
      ..[0] = 1
      ..[1] = 2;
    s.gunKaydi(pzt).sinavCevap
      ..['s:13:0'] = true
      ..['s:13:1'] = false;
    s.cards['teyemmum'] = CardState(1, pzt);
    s.gunKaydi(pzt)
      ..kart = 2
      ..secilen.add('q:1');
    s.gunlukHedef = 150;
    await s.save();
    final once = gunlukRota(gp, s, pzt, testSorulari: c.questions)!;
    expect(once.yuzde, greaterThan(0));
    // uygulama kapandı: veri dosyasından yeniden okunur
    final t = Store()..replaceAllSync(jsonDecode(File('${tmp.path}/rehber_veri.json').readAsStringSync()) as Map<String, dynamic>);
    final sonra = gunlukRota(gp, t, pzt, testSorulari: c.questions)!;
    expect(sonra.yuzde, closeTo(once.yuzde, 1e-12));
    expect([for (final i in sonra.hepsi) '${i.id}=${i.tamam}'], [for (final i in once.hepsi) '${i.id}=${i.tamam}']);
    expect(jsonEncode(t.toJson()), jsonEncode(s.toJson()));
    expect([t.gunlukBaslangic, t.gunlukHedef, t.gunluk[pzt]!.secilen], [pzt, 150, ['q:1']]);
  });
}

// ---------------------------------------------------------------- akıllı günlük çalışma: konu soruları ve yanlış tekrarı (C aşaması)

void konuSorusuVeTekrarTestleri() {
  final pzt = gunNo(DateTime(2026, 12, 21)); // 3. hafta pazartesi
  const harf = ['A', 'B', 'C', 'D', 'E'];

  Future<KonuAgaci> ekran(WidgetTester tester) async {
    content = (await tester.runAsync(() => Content.load()))!;
    final agac = (await tester.runAsync(() async {
      await Baglanti.yukle();
      for (final n in [20, 21]) {
        await sinavYukle(n);
      }
      await GunlukVeri.yukle();
      return KonuAgaci.yukle();
    }))!;
    tester.view.physicalSize = const Size(1000, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final tmp = Directory.systemTemp.createTempSync('rehber-konu-sorusu');
    store.dir = tmp;
    store.imgDir = Directory('${tmp.path}/gorseller')..createSync();
    store.replaceAllSync({'v': 1});
    return agac;
  }

  // sınavda konusu eşlenmiş [bas]'tan sonraki ilk soru
  int eslenmis(KonuAgaci agac, int n, [int bas = 0]) {
    for (var i = bas; i < 60; i++) {
      if (agac.sinavKonusu(n, i) != null) return i;
    }
    throw StateError('eşlenmiş soru yok');
  }

  Future<void> bekle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  testWidgets('C1 konu sorusu: soru, verilen şık, doğru/yanlış ve gün kaydedilir; sınav cevaplarına yazılmaz; eşleşen konu görünür; kayıt geri okunur', (tester) async {
    final agac = await ekran(tester);
    final qs20 = (await tester.runAsync(() => sinavYukle(20)))!;
    final i = eslenmis(agac, 20);
    final sId = 's:20:$i', sq = qs20[i];
    final j = [for (var x = 0; x < content.questions.length; x++) if (agac.testKonusu(x) != null) x].first;
    final qId = 'q:$j', tq = content.questions[j];
    await tester.pumpWidget(MaterialApp(home: KonuTestScreen(baslik: 'Deneme', soruIdleri: [sId, qId])));
    await bekle(tester);
    expect(find.text('Eşleşen konu: ${agac.konu(agac.soruKonusu(sId)!)!.ad}'), findsOneWidget);
    expect(find.text('Konu uyuşmuyor, atla'), findsOneWidget);
    final yanlis = (sq.answer + 1) % sq.options.length;
    await tester.tap(find.text(sq.options[yanlis]).first);
    await tester.pump();
    final kc = store.konuCevap[sId]!;
    expect([kc.cevap, kc.dogru, kc.gun, kc.atlandi], [yanlis, false, today(), false]);
    expect(store.sinav.containsKey(20), isFalse, reason: 'sınav yarım başlanmış görünmesin');
    expect(store.gunKaydi().soruCevap[sId], isFalse);
    expect([store.yanlisTekrar[sId]!.basamak, store.yanlisTekrar[sId]!.vade], [0, today() + 1]);
    expect(find.text('Doğru cevap: ${harf[sq.answer]}) ${sq.options[sq.answer]}'), findsOneWidget);
    await tester.tap(find.text('Sonraki soru'));
    await tester.pump();
    await tester.tap(find.text(tq.options[tq.answer]).first);
    await tester.pump();
    expect(store.konuCevap[qId]!.dogru, isTrue);
    expect(store.gunKaydi().soruCevap[testSoruKimligi(tq)], isTrue);
    expect(store.yanlisTekrar.containsKey(qId), isFalse, reason: 'madde testi sorusunun tekrar kaydı t: kimliğiyle tutulur');
    // uygulama kapatılıp açılınca (dosya biçimi) kayıtlar aynı
    final t = Store()..replaceAllSync(jsonDecode(jsonEncode(store.toJson())) as Map<String, dynamic>);
    expect([t.konuCevap[sId]!.cevap, t.konuCevap[sId]!.dogru, t.konuCevap[sId]!.gun], [yanlis, false, today()]);
    expect(t.konuCevap[qId]!.dogru, isTrue);
    expect(t.yanlisTekrar[sId]!.vade, today() + 1);
    expect(tester.takeException(), isNull);
    store.replaceAllSync({'v': 1});
  });

  test('C2 cevaplanan ve atlanan soru yeniden konu sorusu olarak gelmez; 91–100 hiçbir konu seçimine girmez; 1–90 kullanılır', () async {
    final c = await Content.load();
    final agac = await KonuAgaci.yukle();
    final s = Store();
    s.dir = Directory.systemTemp.createTempSync('rehber-c2');
    s.imgDir = Directory('${s.dir.path}/gorseller')..createSync();
    List<String> sec() => konuSorulariSec(agac: agac, konular: const ['f-namaz', 'h-sihhat'], adet: 40, cevaplanan: cevaplananSorular(s, c.questions));
    final l = sec();
    final sinavdan = l.where((x) => x.startsWith('s:')).toList();
    expect(sinavdan.length, greaterThanOrEqualTo(2));
    final dogru = sinavdan.first, atla = sinavdan.last;
    final p = dogru.split(':');
    s.konuCevapKaydet(dogru, agac.sinavDogru(int.parse(p[1]), int.parse(p[2]))!, true);
    s.konuSorusuAtla(atla);
    final l2 = sec();
    expect(l2, isNot(contains(dogru)));
    expect(l2, isNot(contains(atla)));
    expect(cevaplananSorular(s, c.questions), containsAll([dogru, atla]));
    // atlanan soru cevaplanmışın üstüne yazılmaz
    s.konuSorusuAtla(dogru);
    expect(s.konuCevap[dogru]!.atlandi, isFalse);
    // 91–100: bütün konulardan, sınırsız seçimde bile yok; 1–90'dan sorular var
    final hepsi = konuSorulariSec(agac: agac, konular: agac.konular.keys.toList(), adet: 100000, cevaplanan: const {});
    final nolar = {for (final x in hepsi) if (x.startsWith('s:')) int.parse(x.split(':')[1])};
    expect(nolar.where((n) => n >= 91), isEmpty);
    expect(nolar.length, greaterThan(80), reason: '1–90. sınavların soruları kullanılabiliyor');
    // aynı seçimde aynı soru ya da aynı bilgiyi soran iki soru yok
    expect(hepsi.length, hepsi.toSet().length);
    for (final x in hepsi.take(400)) {
      expect(agac.ayniBilgi(x).where(hepsi.contains), isEmpty, reason: x);
    }
  });

  testWidgets('C3 yanlış konu sorusu Yanlışlarım\'da "Konu testi" kaynağıyla; doğru cevap ve açıklama görünür; mükerrer yok; konu durumu turuncu', (tester) async {
    final agac = await ekran(tester);
    final qs20 = (await tester.runAsync(() => sinavYukle(20)))!;
    final i = eslenmis(agac, 20);
    final id = 's:20:$i', q = qs20[i];
    final yanlis = (q.answer + 1) % q.options.length;
    store.konuCevapKaydet(id, yanlis, false);
    final plan1 = store.yanlisTekrar[id];
    store.konuCevapKaydet(id, yanlis, false); // aynı gün ikinci kez yanlış
    expect(identical(store.yanlisTekrar[id], plan1), isTrue, reason: 'ikinci tekrar planı açılmaz');
    var l = (await tester.runAsync(() => tumYanlislar()))!;
    expect(l.where((y) => y.kimlik == id).length, 1);
    final y = l.firstWhere((y) => y.kimlik == id);
    expect(y.konuTesti, isTrue);
    expect(y.kaynak, 'Konu testi · Sınav 20, ${i + 1}. soru');
    expect(y.s!.cevap, yanlis);
    final konu = agac.soruKonusu(id)!;
    expect(konuDurumlari(agac, store, content.questions)[konu]!.yanlisSorular, contains(id));
    // aynı soru hazır sınavda da yanlış: tek kayıt, iki kaynak birlikte
    store.sinav[20] = List.filled(60, -1)..[i] = yanlis;
    l = (await tester.runAsync(() => tumYanlislar()))!;
    expect(l.where((y) => y.kimlik == id).length, 1);
    expect(l.firstWhere((y) => y.kimlik == id).kaynak, endsWith('konu testinde de yanlış'));
    store.sinav.remove(20);
    // ekran: kaynak, filtre, doğru cevap, açıklama, tekrar tarihi
    await tester.pumpWidget(const MaterialApp(home: YanlislarScreen()));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump();
    expect(find.text('Konu testi · 1'), findsOneWidget);
    expect(find.textContaining('Konu testi · Sınav 20'), findsOneWidget);
    expect(find.text('Doğru: ${harf[q.answer]}) ${q.options[q.answer]}'), findsOneWidget);
    if (q.explanation.isNotEmpty) expect(find.text(q.explanation), findsOneWidget);
    expect(tekrarDurumu(id), 'Sonraki tekrar 1 gün sonra · 1 günlük aralık');
    // konu testinde doğru çözülünce listeden çıkar
    store.konuCevapKaydet(id, q.answer, true);
    l = (await tester.runAsync(() => tumYanlislar()))!;
    expect(l.where((y) => y.kimlik == id), isEmpty);
    expect(tester.takeException(), isNull);
    store.replaceAllSync({'v': 1});
  });

  test('C4 yanlış tekrarı: 1 gün → (yanlış) 3 gün → (yanlış) 7 gün; doğru döngüyü bitirir; tarih ve durum dosyaya yazılıp geri okunur', () async {
    final tmp = Directory.systemTemp.createTempSync('rehber-c4');
    Store ac() {
      final t = Store()..replaceAllSync(jsonDecode(File('${tmp.path}/rehber_veri.json').readAsStringSync()) as Map<String, dynamic>);
      t.dir = tmp;
      t.imgDir = Directory('${tmp.path}/gorseller')..createSync(recursive: true);
      return t;
    }

    final s = Store();
    s.dir = tmp;
    s.imgDir = Directory('${tmp.path}/gorseller')..createSync();
    const id = 's:7:1';
    s.yanlisTekrarIsle(id, false, 2000);
    await s.save();
    var t = ac();
    expect([t.yanlisTekrar[id]!.basamak, t.yanlisTekrar[id]!.vade], [0, 2001], reason: 'ilk yanlış: 1 gün sonra');
    t.yanlisTekrarIsle(id, false, 2000);
    expect(t.yanlisTekrar[id]!.vade, 2001, reason: 'zamanı gelmeden plan değişmez, ikinci plan açılmaz');
    t.yanlisTekrarIsle(id, false, 2001);
    expect([t.yanlisTekrar[id]!.basamak, t.yanlisTekrar[id]!.vade], [1, 2004], reason: 'ilk tekrar yanlış: 3 gün sonra');
    t.yanlisTekrarIsle(id, false, 2004);
    expect([t.yanlisTekrar[id]!.basamak, t.yanlisTekrar[id]!.vade], [2, 2011], reason: 'ikinci tekrar yanlış: 7 gün sonra');
    await t.save();
    t = ac();
    expect([t.yanlisTekrar[id]!.basamak, t.yanlisTekrar[id]!.vade], [2, 2011]);
    expect(t.gunluk[2004]!.tekrarEdilen, {id});
    t.yanlisTekrarIsle(id, true, 2012); // gecikmeli de olsa zamanı geçmiş tekrar
    expect(t.yanlisTekrar[id]!.tamam, isTrue);
    await t.save();
    t = ac();
    expect(t.yanlisTekrar[id]!.tamam, isTrue, reason: 'tamamlanma kalıcı; kayıt silinmez');
    expect(bugunTekrarSorulari(t, 2020), isEmpty);
  });

  testWidgets('C5 konu uyuşmuyor: atlanan soru yanlış sayılmaz, tekrar planına ve Yanlışlarım\'a girmez, sonuçta ayrı yazılır', (tester) async {
    final agac = await ekran(tester);
    final qs20 = (await tester.runAsync(() => sinavYukle(20)))!;
    final i1 = eslenmis(agac, 20), i2 = eslenmis(agac, 20, i1 + 1);
    final a = 's:20:$i1', b = 's:20:$i2';
    await tester.pumpWidget(MaterialApp(home: KonuTestScreen(baslik: 'Deneme', soruIdleri: [a, b])));
    await bekle(tester);
    await tester.tap(find.text('Konu uyuşmuyor, atla'));
    await tester.pump();
    expect(store.konuCevap[a]!.atlandi, isTrue);
    expect(store.konuCevap[a]!.dogru, isNull);
    expect(store.yanlisTekrar.containsKey(a), isFalse);
    expect(store.gunKaydi().soruCevap.containsKey(a), isFalse, reason: 'konu soruları adımında sayılmaz');
    await tester.tap(find.text(qs20[i2].options[qs20[i2].answer]).first);
    await tester.pump();
    await tester.tap(find.text('Sonucu gör'));
    await tester.pump();
    expect(find.text('1 / 1'), findsOneWidget);
    expect(find.textContaining('atlandı; yanlış sayılmadı'), findsOneWidget);
    final l = (await tester.runAsync(() => tumYanlislar()))!;
    expect(l.where((y) => y.kimlik == a), isEmpty);
    expect(konuDurumlari(agac, store, content.questions)[agac.soruKonusu(a)!]!.yanlisSorular, isNot(contains(a)));
    expect(store.sinav.containsKey(20), isFalse);
    expect(tester.takeException(), isNull);
    store.replaceAllSync({'v': 1});
  });

  testWidgets('C6 günlük rota: bugünün yanlış tekrarları akıllı tekrar adımında; sayı ve süre; çözüldükçe ilerler; hedef düşse de kalır; tekrar ekranı açılır', (tester) async {
    final agac = await ekran(tester);
    final i = eslenmis(agac, 20);
    final sId = 's:20:$i';
    final j = [for (var x = 0; x < content.questions.length; x++) if (agac.testKonusu(x) != null) x].first;
    final tKey = testSoruKimligi(content.questions[j]);
    store.eskiYanlislarPlanlandi = true;
    store.gunlukBaslangic = pzt;
    store.yanlisTekrar[sId] = YanlisTekrar(0, pzt);
    store.yanlisTekrar[tKey] = YanlisTekrar(1, pzt - 1);
    store.yanlisTekrar['s:21:${eslenmis(agac, 21)}'] = YanlisTekrar(0, pzt + 3); // zamanı gelmemiş
    final gp = GunlukVeri.hazir!;
    var r = gunlukRotaHesapla(gp, pzt)!;
    var yt = r.isler.firstWhere((x) => x.id == 'ytekrar');
    expect([yt.adet, yt.dakika, yt.tamam], [2, 2 * soruDakika, 0]);
    expect(bugunTekrarSorulari(store, pzt), [tKey, sId], reason: 'en eski önce');
    await tester.pumpWidget(MaterialApp(home: GunlukScreen(gun: pzt)));
    await tester.pump();
    debugPrint('C6 route after first frame: ${gunlukRotaHesapla(gp, pzt)!.isler.map((x) => x.id).toList()}');
    debugPrint('C6 due repeats after first frame: ${bugunTekrarSorulari(store, pzt, testSorulari: content.questions)}');
    final adim5 = find.byKey(const ValueKey('adim-5'));
    debugPrint('C6 adim5 text widgets: ${find.descendant(of: adim5, matching: find.byType(Text)).evaluate().map((e) => (e.widget as Text).data).toList()}');
    expect(find.descendant(of: adim5, matching: find.textContaining('2 yanlış sorusunun tekrarı')), findsOneWidget);
    expect(find.descendant(of: adim5, matching: find.textContaining('1 gün sonra, yine yanlışsa 3 ve 7 gün')), findsOneWidget);
    await tester.tap(find.descendant(of: adim5, matching: find.text('2 yanlış sorusunun tekrarı')));
    await bekle(tester);
    final test = tester.widget<KonuTestScreen>(find.byType(KonuTestScreen));
    expect(test.soruIdleri, ['q:$j', sId]);
    expect(test.konuAtlama, isFalse);
    await tester.pageBack();
    await bekle(tester);
    // çözüldükçe ilerler (konu testi ekranındaki cevapla aynı yol)
    store.yanlisTekrarIsle(sId, true, pzt);
    store.gunlukHedefKaydet(180);
    await tester.pump();
    r = gunlukRotaHesapla(gp, pzt)!;
    yt = r.isler.firstWhere((x) => x.id == 'ytekrar');
    expect([yt.adet, yt.tamam], [2, 0.5]);
    expect(find.descendant(of: adim5, matching: find.text('Sürüyor')), findsOneWidget);
    expect(store.yanlisTekrar[sId]!.tamam, isTrue);
    store.yanlisTekrarIsle(tKey, false, pzt);
    expect([store.yanlisTekrar[tKey]!.basamak, store.yanlisTekrar[tKey]!.vade], [2, pzt + 7]);
    r = gunlukRotaHesapla(gp, pzt)!;
    expect(r.isler.firstWhere((x) => x.id == 'ytekrar').bitti, isTrue);
    // konu soruları adımı tekrar cevaplarını saymaz; yüzdeye girer
    expect(r.isler.firstWhere((x) => x.id == 'konusoru').tamam, 0);
    expect(r.toplam, greaterThanOrEqualTo(2 * soruDakika));
    // hedef düşse de yanlış tekrarı ertelenmez
    store.yanlisTekrar['s:21:${eslenmis(agac, 21)}'] = YanlisTekrar(0, pzt);
    store.gunlukHedefKaydet(30);
    r = gunlukRotaHesapla(gp, pzt)!;
    expect(r.isler.map((x) => x.id), contains('ytekrar'));
    expect(r.ertelenen.map((e) => e.isi.id), isNot(contains('ytekrar')));
    expect(tester.takeException(), isNull);
    store.replaceAllSync({'v': 1});
  });

  // 2 sınavda 45'er yanlış (90) + 10 madde testi yanlışı = 100; metni sonradan değişmiş eski bir test sorusu da var
  Map<String, dynamic> yuzEskiYanlis(KonuAgaci agac, Content c) {
    List<int> sinavCevap(int n) => [for (var i = 0; i < 60; i++) i < 45 ? (agac.sinavDogru(n, i)! + 1) % 5 : -1];
    return jsonDecode(jsonEncode({
      'v': 1,
      'snv': {'3': sinavCevap(3), '4': sinavCevap(4)},
      'qw': {for (final q in c.questions.take(10)) qKey(q): 1, 'Metni sonradan değişen eski bir soru': 1},
    })) as Map<String, dynamic>;
  }

  test('C8 100 eski yanlış: her çalışma gününde en fazla 15; açılmayan günler birikmez, çözülmeyenler yenisini durdurur; hepsi eksiksiz tamamlanır', () async {
    final c = await Content.load();
    final agac = await KonuAgaci.yukle();
    final gp = GunlukPlan(await PlanHafta.yukle(), agac, (m) => maddeDakikasi(c.entries[m]));
    var tmp = Directory.systemTemp.createTempSync('rehber-c8');
    Store ac(Map<String, dynamic> j) {
      final t = Store()..replaceAllSync(j);
      t.dir = tmp;
      t.imgDir = Directory('${tmp.path}/gorseller')..createSync(recursive: true);
      return t;
    }

    Store dosyadan() => ac(jsonDecode(File('${tmp.path}/rehber_veri.json').readAsStringSync()) as Map<String, dynamic>);
    bool eski(Store s, String id) => s.yanlisTekrar[id]?.eski ?? false;

    // Uygulamanın açıldığı her gün: eski yanlışların payı alınır, zamanı gelen her tekrar sorulur (çözülmeyen günler
    // hariç). İlk sorulduğunda üçte biri yine yanlış, sonra doğru.
    Future<Store> calis(Store s, int d0, {Set<int> acilmayan = const {}, Set<int> cozulmeyen = const {}}) async {
      var t = s;
      final sorulan = <String>{};
      for (var d = d0; d <= d0 + 40; d++) {
        if (acilmayan.contains(d)) continue;
        eskiYanlislariPlanla(t, agac, d, testSorulari: c.questions);
        final bugun = bugunTekrarSorulari(t, d, testSorulari: c.questions);
        final eskiBugun = bugun.where((id) => eski(t, id)).length;
        expect(eskiBugun, lessThanOrEqualTo(eskiYanlisGunluk), reason: 'gün ${d - d0}: eski yanlış en fazla 15');
        expect(eskiTekrarBekleyen(t), eskiBugun, reason: 'bekleyen eski yanlışların hepsi bugün görünür');
        final yt = gunlukRota(gp, t, d, testSorulari: c.questions)!.isler.where((x) => x.id == 'ytekrar');
        expect(yt.isEmpty ? 0 : yt.single.adet, bugun.length, reason: 'rota sayısı = sorulacak soru');
        if (cozulmeyen.contains(d)) continue;
        for (final id in bugun) {
          t.yanlisTekrarIsle(id, !(sorulan.add(id) && id.hashCode % 3 == 0), d);
        }
        expect(bugunTekrarSorulari(t, d, testSorulari: c.questions), isEmpty);
        if (d == d0 + 2) {
          await t.save();
          t = dosyadan(); // uygulama kapanıp açılınca kaldığı yerden
        }
      }
      return t;
    }

    Map<int, int> alinan(Store s, int d0) => {
          for (final e in s.gunluk.entries)
            if (e.value.eskiAlinan.isNotEmpty) e.key - d0: e.value.eskiAlinan.length,
        };

    final d0 = pzt;
    var s = ac(yuzEskiYanlis(agac, c));
    final ids = eskiYanlisKimlikleri(s, agac, testSorulari: c.questions);
    expect(ids.length, 100);
    expect(ids, isNot(contains('t:Metni sonradan değişen eski bir soru')), reason: 'bankada olmayan soru sıraya girmez');
    expect(eskiYanlislariPlanla(s, agac, d0, testSorulari: c.questions), 15);
    expect(eskiSiradaBekleyen(s), 85, reason: 'biriken sayı');
    expect(s.yanlisTekrar.keys.toList(), ids.take(15).toList(), reason: 'sırayla');
    expect(bugunTekrarSorulari(s, d0, testSorulari: c.questions).length, 15, reason: 'açıldığı gün başlar');
    expect(eskiYanlislariPlanla(s, agac, d0, testSorulari: c.questions), 0, reason: 'aynı gün yeniden açılınca ek pay yok');

    // 1) her gün açılırsa: 15, 15, 15, 15, 15, 15, 10
    s = await calis(s, d0);
    expect(alinan(s, d0), {0: 15, 1: 15, 2: 15, 3: 15, 4: 15, 5: 15, 6: 10});
    expect(s.yanlisTekrar.keys.toSet(), ids.toSet(), reason: 'hiçbiri kaybolmadı');
    expect(s.yanlisTekrar.values.every((v) => v.tamam && !v.eski), isTrue, reason: 'hepsi doğru cevapla tamamlandı');
    expect(s.eskiKuyruk, isEmpty);
    expect(s.quizWrong.length, 11, reason: 'eski kayıtlar silinmez');
    for (final id in ids.where((id) => id.hashCode % 3 == 0)) {
      final ilk = s.gunluk.entries.firstWhere((e) => e.value.eskiAlinan.contains(id)).key;
      expect(s.gunluk[ilk + 3]!.tekrarEdilen, contains(id), reason: 'ilk tekrarda yine yanlış: 3 gün sonra (1–3–7)');
    }

    // 2) 3., 4. ve 5. gün açılmaz, 7. gün açılır ama çözülmez: tek günde 60 değil, her gün en fazla 15
    await s.save();
    tmp = Directory.systemTemp.createTempSync('rehber-c8b');
    s = ac(yuzEskiYanlis(agac, c));
    s = await calis(s, d0, acilmayan: {d0 + 3, d0 + 4, d0 + 5}, cozulmeyen: {d0 + 7});
    expect(alinan(s, d0), {0: 15, 1: 15, 2: 15, 6: 15, 7: 15, 9: 15, 10: 10},
        reason: '6. gün yalnız 15; 7. günün çözülmeyen 15\'i 8. gün yeniden gösterilir, 8. gün yeni eski yanlış alınmaz');
    expect(s.yanlisTekrar.keys.toSet(), ids.toSet());
    expect(s.yanlisTekrar.values.every((v) => v.tamam && !v.eski), isTrue);
    expect(s.eskiKuyruk, isEmpty);
  });

  test('C9 eski ve yeni yanlışlar karışmaz: yeni yanlışlar sınıra girmez ve ertelenmez, 1–3–7 düzeni aynen; sıradaki soru yeni yanlış olunca bir kez sayılır', () async {
    final c = await Content.load();
    final agac = await KonuAgaci.yukle();
    final s = Store()..replaceAllSync(yuzEskiYanlis(agac, c));
    s.dir = Directory.systemTemp.createTempSync('rehber-c9');
    s.imgDir = Directory('${s.dir.path}/gorseller')..createSync();
    final d0 = pzt;
    final ids = eskiYanlisKimlikleri(s, agac, testSorulari: c.questions);
    expect(eskiYanlislariPlanla(s, agac, d0, testSorulari: c.questions), 15);
    for (final id in bugunTekrarSorulari(s, d0)) {
      s.yanlisTekrarIsle(id, true, d0);
    }
    // aynı gün 20 yeni yanlış (madde testi) ve sırada bekleyen bir eski yanlış yeniden çözülüp yine yanlış
    final yeniler = <String>[];
    for (final q in c.questions.skip(20)) {
      final id = testSoruKimligi(q);
      if (!ids.contains(id) && !yeniler.contains(id)) yeniler.add(id);
      if (yeniler.length == 20) break;
    }
    for (final id in yeniler) {
      s.quizWrong[id.substring(2)] = 1;
      s.yanlisTekrarIsle(id, false, d0);
    }
    final siradaki = s.eskiKuyruk.first;
    s.yanlisTekrarIsle(siradaki, false, d0);
    expect(s.yanlisTekrar[siradaki]!.eski, isFalse);
    expect([for (final id in yeniler) s.yanlisTekrar[id]!.eski], everyElement(isFalse));
    expect(s.eskiKuyruk, contains(siradaki), reason: 'kuyruk kaydı silinmez; sırası gelince atlanır');

    // ertesi gün: 20 yeni + 1 olağan + 15 eski; yeni yanlışlar sınırlanmaz
    expect(eskiYanlislariPlanla(s, agac, d0 + 1, testSorulari: c.questions), 15);
    expect(s.eskiKuyruk, isNot(contains(siradaki)));
    expect(s.gunluk[d0 + 1]!.eskiAlinan, isNot(contains(siradaki)), reason: 'bir kez: olağan planıyla');
    final bugun = bugunTekrarSorulari(s, d0 + 1);
    expect(bugun.toSet(), {...yeniler, siradaki, ...s.gunluk[d0 + 1]!.eskiAlinan});
    expect(bugun.length, 36);
    expect(bugun.where((id) => s.yanlisTekrar[id]!.eski).length, 15);
    // yeni yanlışlar: 1 → 3 → 7 → (7) → doğru: tamam
    for (final id in bugun) {
      s.yanlisTekrarIsle(id, !yeniler.contains(id), d0 + 1);
    }
    for (final (gun, beklenen) in [(d0 + 4, (2, d0 + 11)), (d0 + 11, (2, d0 + 18))]) {
      eskiYanlislariPlanla(s, agac, gun, testSorulari: c.questions);
      final b = bugunTekrarSorulari(s, gun);
      expect(b.toSet().containsAll(yeniler), isTrue, reason: 'gün ${gun - d0}: planlı tekrar ertelenmedi');
      for (final id in b) {
        s.yanlisTekrarIsle(id, !yeniler.contains(id), gun);
      }
      expect({for (final id in yeniler) (s.yanlisTekrar[id]!.basamak, s.yanlisTekrar[id]!.vade)}, {beklenen});
    }
    eskiYanlislariPlanla(s, agac, d0 + 18, testSorulari: c.questions);
    for (final id in bugunTekrarSorulari(s, d0 + 18)) {
      s.yanlisTekrarIsle(id, true, d0 + 18);
    }
    expect([for (final id in yeniler) s.yanlisTekrar[id]!.tamam], everyElement(isTrue));
    // eski yanlışların hepsi tek kayıtla planda ya da sırada; hiçbiri iki kez yok
    final hepsi = [...s.yanlisTekrar.keys.where(ids.contains), ...s.eskiKuyruk];
    expect(hepsi.toSet(), ids.toSet());
    expect(hepsi.length, ids.length);
  });

  test('C7 eski yedekler: yeni alanlar boş açılır, eski konu cevabı biçimi okunur; eski yanlışlar bir kez sıraya girer; v0.1.137–138 planı sıraya geri alınır', () async {
    final agac = await KonuAgaci.yukle();
    final eskiVeri = {
      'v': 1,
      'read': ['abdest-gusul-farzlari'],
      'qw': {'Birinci soru metni': 1, 'İkinci soru metni': 2},
      'snv': {
        '1': List.filled(60, 0),
        '2': [for (var i = 0; i < 60; i++) i < 10 ? 1 : -1],
      },
      'vk': {'sy:1:5': true},
      'ks': {
        's:30:1': [2, 1000]
      },
    };
    final s = Store()..replaceAllSync(jsonDecode(jsonEncode(eskiVeri)) as Map<String, dynamic>);
    s.dir = Directory.systemTemp.createTempSync('rehber-c7');
    s.imgDir = Directory('${s.dir.path}/gorseller')..createSync();
    expect([s.konuCevap['s:30:1']!.cevap, s.konuCevap['s:30:1']!.gun, s.konuCevap['s:30:1']!.dogru], [2, 1000, null]);
    expect([s.yanlisTekrar, s.gunluk, s.eskiKuyruk], [isEmpty, isEmpty, isEmpty]);
    expect(s.eskiYanlisDuzeni, 0);
    final ids = eskiYanlisKimlikleri(s, agac);
    expect(ids, contains('t:Birinci soru metni'));
    expect(ids, isNot(contains('s:1:5')), reason: '"öğrendim" denen');
    for (final x in ids.where((x) => x.startsWith('s:'))) {
      final p = x.split(':');
      final n = int.parse(p[1]), i = int.parse(p[2]);
      expect(s.sinav[n]![i], isNot(agac.sinavDogru(n, i)), reason: x);
    }
    expect(ids.length, greaterThan(30));
    expect(eskiYanlislariPlanla(s, agac, 3000), 15);
    expect(s.eskiYanlisDuzeni, 2);
    expect(s.yanlisTekrar.keys.toList(), ids.take(15).toList());
    expect(s.yanlisTekrar.values.every((t) => t.eski && t.basamak == 0 && t.vade == 3000), isTrue);
    expect(s.eskiKuyruk, ids.skip(15).toList());
    expect(eskiYanlislariPlanla(s, agac, 3001), 0, reason: 'dünküler sorulmadan yenisi gelmez');
    final t = Store()..replaceAllSync(jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>);
    expect(jsonEncode(t.toJson()), jsonEncode(s.toJson()), reason: 'yazılıp okununca birebir aynı');
    expect([t.eskiYanlisDuzeni, t.eskiKuyruk.length, t.yanlisTekrar.values.where((x) => x.eski).length], [2, ids.length - 15, 15]);

    // v0.1.137–138 ile açılmış veri: eski yanlışlar ileri tarihlere yazılmış ('e': 1). Sorulmuş planlar ve yeni yanlış
    // aynen kalır, hiç sorulmamışlar sıraya geri döner.
    final yeni = ids[5];
    final v138 = Store()
      ..replaceAllSync(jsonDecode(jsonEncode({
        ...eskiVeri,
        'yt': {
          ids[0]: [1, 3004],
          ids[1]: [3, 3001],
          for (var i = 2; i < ids.length; i++) ids[i]: [0, i == 5 ? 3003 : 3001 + (i - 2) ~/ 15],
        },
        'gl': {
          '3002': {
            's': {yeni: 0}
          }
        },
        'ga': {'h': 180, 'e': 1},
      })) as Map<String, dynamic>);
    v138.dir = Directory.systemTemp.createTempSync('rehber-c7b');
    v138.imgDir = Directory('${v138.dir.path}/gorseller')..createSync();
    expect(v138.eskiYanlisDuzeni, 1);
    expect(eskiYanlislariPlanla(v138, agac, 3003), 15);
    expect([v138.yanlisTekrar[ids[0]]!.basamak, v138.yanlisTekrar[ids[0]]!.vade], [1, 3004], reason: 'sorulmuş plan aynen');
    expect(v138.yanlisTekrar[ids[1]]!.tamam, isTrue);
    expect([v138.yanlisTekrar[yeni]!.basamak, v138.yanlisTekrar[yeni]!.vade, v138.yanlisTekrar[yeni]!.eski], [0, 3003, false],
        reason: 'yeni yanlışın planı ertelenmez');
    final donen = [for (var i = 2; i < ids.length; i++) if (i != 5) ids[i]];
    expect(v138.gunluk[3003]!.eskiAlinan.toList(), donen.take(15).toList(), reason: 'sıra korunur');
    expect(v138.eskiKuyruk, donen.skip(15).toList());
    final hepsi = [...v138.yanlisTekrar.keys, ...v138.eskiKuyruk];
    expect([hepsi.toSet(), hepsi.length], [ids.toSet(), ids.length], reason: 'hiçbiri kaybolmadı, hiçbiri iki kez değil');
  });

  testWidgets('C14 rota ve Yanlışlarım: bugünün eski yanlışları ayrı yazılır, sırada bekleyen sayı görünür', (tester) async {
    await ekran(tester);
    store.gunlukBaslangic = pzt; // testin tarihi sabit; cihazın bugünkü tarihi kullanılmasın
    store.eskiYanlisDuzeni = 2;
    for (var i = 0; i < 15; i++) {
      store.yanlisTekrar['s:20:$i'] = YanlisTekrar(0, pzt, eski: true);
    }
    store.yanlisTekrar['s:21:0'] = YanlisTekrar(1, pzt); // olağan tekrar
    expect(bugunTekrarSorulari(store, pzt, testSorulari: content.questions), hasLength(16), reason: 'rota ekranından önce sabit tarihte 15 eski + 1 olağan tekrar hazır olmalı');
    store.eskiKuyruk.addAll([for (var i = 0; i < 20; i++) 's:22:$i']);
    await tester.pumpWidget(MaterialApp(home: GunlukScreen(gun: pzt)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    debugPrint('C14 route after first frame: ${gunlukRotaHesapla(GunlukVeri.hazir!, pzt)!.isler.map((x) => x.id).toList()}');
    debugPrint('C14 due repeats after first frame: ${bugunTekrarSorulari(store, pzt, testSorulari: content.questions)}');
    final adim5 = find.byKey(const ValueKey('adim-5'));
    debugPrint('C14 adim5 text widgets: ${find.descendant(of: adim5, matching: find.byType(Text)).evaluate().map((e) => (e.widget as Text).data).toList()}');
    expect(find.descendant(of: adim5, matching: find.textContaining('yanlış sorusunun tekrarı')), findsOneWidget,
        reason: 'tekrar adımı, zamanı gelen yanlış soru çalışmasını göstermeli');
    expect(find.descendant(of: adim5, matching: find.textContaining('Bunların 15 tanesi eski yanlış.')), findsOneWidget);
    expect(find.descendant(of: adim5, matching: find.textContaining('Sırada 20 eski yanlış bekliyor')), findsOneWidget);
    expect(store.eskiKuyruk.length, 20, reason: 'bugünün 15 eski yanlışı çözülmeden yenisi alınmaz');
    expect(tekrarDurumu('s:22:0'), startsWith('Eski yanlış: tekrar sırasında 1.'));
    expect(tester.takeException(), isNull);
    store.replaceAllSync({'v': 1});
  });

  group('veri dosyası koruması', () {
    late Directory tmp;
    setUp(() => tmp = Directory.systemTemp.createTempSync('rehber-koruma'));
    Store yeni() => Store()
      ..dir = tmp
      ..imgDir = Directory('${tmp.path}/gorseller');
    File ana() => File('${tmp.path}/rehber_veri.json');
    const bozuk = '{"v":1,"read":["abdest-gus';
    Future<String> iyiDosya() async {
      final s = yeni()
        ..replaceAllSync(jsonDecode(jsonEncode({
          'v': 1,
          'read': ['abdest-gusul-farzlari', 'teyemmum'],
          'snv': {
            '3': [1, 2, 3]
          },
          'yt': {
            's:3:0': [1, 3004],
            's:3:1': [0, 3003, 1]
          },
          'ga': {'h': 120, 'e': 2},
          'ek': ['s:3:2'],
        })) as Map<String, dynamic>);
      await s.save();
      return ana().readAsStringSync();
    }

    test('C10 bozuk dosya: aynen kenara alınır, üstüne yazılmaz; otomatik yedek bulunur ve geri yüklenir', () async {
      final iyi = await iyiDosya();
      final a = yeni()..dosyadanYukle(DateTime(2026, 12, 19, 9));
      expect([a.veriSorunu, a.read.length, a.gunlukHedef], [null, 2, 120]);
      final yedek = File('${tmp.path}/otomatik_yedek/rehber_veri-20261219.json');
      expect(yedek.readAsStringSync(), iyi, reason: 'açılışta günlük otomatik yedek');
      File('${tmp.path}/rehber_veri.json.tmp').writeAsStringSync(iyi); // yarım kalmış son yazım

      ana().writeAsStringSync(bozuk);
      final b = yeni()..dosyadanYukle(DateTime(2026, 12, 20, 14, 5, 9));
      final kopya = File('${tmp.path}/rehber_veri.bozuk-20261220-140509.json');
      expect(kopya.readAsStringSync(), bozuk, reason: 'bozuk dosya aynen saklandı');
      expect(b.veriSorunu!.bozukKopya, kopya.path);
      expect([b.read, b.sinav, b.yanlisTekrar, b.eskiKuyruk], [isEmpty, isEmpty, isEmpty, isEmpty], reason: 'yarım veriyle devam edilmez');
      expect(b.kayitKapali, isFalse);
      expect(yedek.existsSync(), isFalse, reason: 'otomatik yedekler bozulma klasörüne taşındı (kendiliğinden silinmez)');
      expect(b.veriSorunu!.adaylar.length, 2, reason: 'günlük yedek + yarım kalmış son yazım');
      for (final x in b.veriSorunu!.adaylar) {
        expect(x.dosya.readAsStringSync(), iyi);
        expect(x.ozet, '2 madde okundu · 1 sınav · 0 kart · 0 not');
      }
      // seçim yapılmadan bir şey kaydedilir: bozuk kopyaya ve yedeklere dokunulmaz
      b.read.add('namaz-vakitleri');
      await b.save();
      expect(kopya.readAsStringSync(), bozuk);
      expect(b.veriSorunu!.adaylar.map((x) => x.dosya.readAsStringSync()), everyElement(iyi));
      // kapanıp açılırsa yeniden sorulur
      final c = yeni()..dosyadanYukle(DateTime(2026, 12, 20, 15));
      expect(c.veriSorunu, isNotNull);
      expect(c.veriSorunu!.bozukKopya, kopya.path);
      expect(c.read, {'namaz-vakitleri'});
      // yedekten kurtarma
      expect(await c.yedektenKurtar(c.veriSorunu!.adaylar.first.dosya, DateTime(2026, 12, 20, 15, 1)), isTrue);
      expect(c.veriSorunu, isNull);
      expect(File('${tmp.path}/rehber_veri.geri-yukleme-oncesi-20261220-150100.json').readAsStringSync(), contains('namaz-vakitleri'),
          reason: 'geri yüklemeden önceki veri de saklandı');
      final d = yeni()..dosyadanYukle(DateTime(2026, 12, 21, 8));
      expect(d.veriSorunu, isNull, reason: 'seçim yapıldı, bir daha sorulmaz');
      final beklenen = Store()..replaceAllSync(jsonDecode(iyi) as Map<String, dynamic>);
      expect(jsonEncode(d.toJson()), jsonEncode(beklenen.toJson()), reason: 'eski yanlış sırası ve tekrar planları dahil birebir');
      expect([d.yanlisTekrar['s:3:1']!.eski, d.eskiKuyruk], [true, ['s:3:2']]);
      expect(kopya.existsSync(), isTrue, reason: 'bozuk dosya hiç silinmez');
      expect(d.otomatikYedekler().length, greaterThanOrEqualTo(2));
    });

    test('C11 kurtarma yoksa ya da başarısızsa: veri ve dosyalar korunur, okunamayan yedek bir şey değiştirmez; kenara alınamayan dosyanın üstüne yazılmaz', () async {
      // yedek yok
      ana().writeAsStringSync(bozuk);
      final a = yeni()..dosyadanYukle(DateTime(2026, 12, 20, 10));
      expect(a.veriSorunu!.adaylar, isEmpty);
      expect(File('${tmp.path}/rehber_veri.bozuk-20261220-100000.json').readAsStringSync(), bozuk);
      a.bosVerilerleDevam();
      expect([a.veriSorunu, a.kayitKapali], [null, false]);
      a.read.add('teyemmum');
      await a.save();
      expect(yeni()..dosyadanYukle(DateTime(2026, 12, 20, 11)), predicate<Store>((s) => s.veriSorunu == null && s.read.contains('teyemmum')));

      // otomatik yedek de bozuk: aday sayılmaz, silinmez
      final bozukYedek = File('${tmp.path}/otomatik_yedek/rehber_veri-20261221.json')..writeAsStringSync('{"read": [');
      ana().writeAsStringSync(bozuk);
      final b = yeni()..dosyadanYukle(DateTime(2026, 12, 21, 10));
      expect(b.veriSorunu!.adaylar.where((x) => x.dosya.readAsStringSync() == '{"read": ['), isEmpty);
      expect(Directory('${tmp.path}/otomatik_yedek/bozulma-20261221-100000').listSync().whereType<File>().map((f) => f.readAsStringSync()),
          contains('{"read": ['));
      expect(bozukYedek.existsSync(), isFalse);
      // okunamayan dosyadan geri yükleme: hiçbir şey değişmez
      b.read.add('x');
      await b.save();
      final once = ana().readAsStringSync();
      final bad = File('${tmp.path}/bad.json')..writeAsStringSync('[1, 2');
      expect(await b.yedektenKurtar(bad), isFalse);
      expect([b.read, ana().readAsStringSync()], [{'x'}, once]);
      expect(File('${tmp.path}/rehber_veri.bozuk-20261221-100000.json').readAsStringSync(), bozuk);

      // bozuk dosya kenara alınamıyor (aynı adlı klasör var): kayıt kapanır, dosyanın üstüne hiçbir şey yazılmaz
      Directory('${tmp.path}/rehber_veri.bozuk-20261222-100000.json/engel').createSync(recursive: true);
      ana().writeAsStringSync(bozuk);
      final c = yeni()..dosyadanYukle(DateTime(2026, 12, 22, 10));
      expect([c.kayitKapali, c.veriSorunu!.bozukKopya], [true, null]);
      c.read.add('y');
      await c.save();
      expect(ana().readAsStringSync(), bozuk);
      c.bosVerilerleDevam();
      expect(c.kayitKapali, isTrue, reason: 'kopyası yokken üstüne yazılmaz');
      await c.save();
      expect(ana().readAsStringSync(), bozuk);
    });

    test('C12 otomatik yedek: günde bir, son 7 gün', () async {
      await iyiDosya();
      for (var g = 1; g <= 10; g++) {
        yeni().dosyadanYukle(DateTime(2027, 1, g, 9));
        yeni().dosyadanYukle(DateTime(2027, 1, g, 18)); // aynı gün ikinci açılış yeni kopya almaz
      }
      final adlar = Directory('${tmp.path}/otomatik_yedek').listSync().map((f) => f.uri.pathSegments.last).toList()..sort();
      expect(adlar, [for (var g = 4; g <= 10; g++) 'rehber_veri-202701${g.toString().padLeft(2, '0')}.json']);
    });
  });

  testWidgets('C13 kurtarma penceresi: ne yapıldığını söyler, yedekten geri yükler; yedek yoksa boş verilerle devam (360×640)', (tester) async {
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final tmp = Directory.systemTemp.createTempSync('rehber-c13');
    addTearDown(() {
      store.replaceAllSync({'v': 1});
      store.veriSorunu = null;
      store.kayitKapali = false;
    });
    store.dir = tmp;
    store.imgDir = Directory('${tmp.path}/gorseller')..createSync();
    final ana = File('${tmp.path}/rehber_veri.json');
    store.kayitSirasiniSifirla(); // önceki ekran testlerinden yarım kalmış yazım zinciri beklenmesin
    store.replaceAllSync({
      'v': 1,
      'read': ['abdest-gusul-farzlari']
    });
    ana.writeAsStringSync(jsonEncode(store.toJson()));
    store.dosyadanYukle(DateTime(2026, 12, 19, 9));
    ana.writeAsStringSync('{bozuk');
    store.dosyadanYukle(DateTime(2026, 12, 20, 9, 30));
    expect(store.read, isEmpty);
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: Builder(builder: (c) => TextButton(onPressed: () => veriSorunuGoster(c), child: const Text('aç'))))));
    await tester.tap(find.text('aç'));
    await tester.pumpAndSettle();
    expect(find.text('Kayıtlı veriler açılamadı'), findsOneWidget);
    expect(find.textContaining('“rehber_veri.bozuk-20261220-093000.json” adıyla saklandı'), findsOneWidget);
    expect(find.text('1 madde okundu · 0 sınav · 0 kart · 0 not'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.text('Bu yedekten geri yükle')); // küçük ekranda pencere içinde kaydırılır
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bu yedekten geri yükle'));
    // dosya yazımı gerçek giriş/çıkışla biter: araya gerçek bekleme koyarak ilerlet
    for (var k = 0; k < 40 && find.textContaining('yedeğinden geri yüklendi').evaluate().isEmpty; k++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pumpAndSettle();
    expect(find.text('Kayıtlı veriler açılamadı'), findsNothing);
    expect(find.textContaining('yedeğinden geri yüklendi'), findsOneWidget);
    expect([store.read, store.veriSorunu], [{'abdest-gusul-farzlari'}, null]);

    // yedek yok
    Directory('${tmp.path}/otomatik_yedek').deleteSync(recursive: true);
    ana.writeAsStringSync('{bozuk');
    store.dosyadanYukle(DateTime(2026, 12, 21, 9));
    await tester.tap(find.text('aç'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Okunabilen bir otomatik yedek bulunamadı'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Tamam'));
    await tester.pumpAndSettle();
    expect([store.veriSorunu, store.kayitKapali], [null, false]);
    expect(File('${tmp.path}/rehber_veri.bozuk-20261221-090000.json').readAsStringSync(), '{bozuk');
  });
}
