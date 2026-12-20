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

void main() {
  sinavTestleri();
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
    expect(find.text('Bu haftanın planı'), findsOneWidget);
    expect(find.text('Tekrar kartları'), findsOneWidget);
    expect(find.text('Yanlışlar'), findsOneWidget);
    expect(notRegistry.homeTab, 'bugun');
    // Konular sekmesi: alanlar ve toplu bakış
    await tester.tap(find.text('Konular'));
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
    final setteki = {for (final s in v.gorselSetleri) ...s.anahtarlar};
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
    await tester.scrollUntilVisible(find.text('İlgili kavramlar'), 300, scrollable: find.byType(Scrollable).first);
    expect(find.text('Ön koşul konuları'), findsOneWidget);
    expect(find.text('Karşılaştırılacak konular'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Sınavda karıştırılan kavramlar'), 300, scrollable: find.byType(Scrollable).first);
    expect(find.text('Muallak'), findsWidgets);
    // ön koşul çipi o konuyu açar
    await tester.scrollUntilVisible(find.text('Ön koşul konuları'), -300, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.widgetWithText(ActionChip, 'Sıhhatine göre hadisler').last);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Sıhhatine göre hadisler'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Bu konudan sonra'), 300, scrollable: find.byType(Scrollable).first);
    expect(find.widgetWithText(ActionChip, 'Sened kopukluğu'), findsOneWidget);
    // konu testi
    await tester.pumpWidget(MaterialApp(key: UniqueKey(), home: const KonuScreen(id: 'h-kopukluk')));
    await tester.pump();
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
    final suzgec = find.ancestor(of: find.text('Tümü'), matching: find.byType(Scrollable));
    Future<void> dokun(String t) async {
      await tester.scrollUntilVisible(find.text(t), 120, scrollable: suzgec);
      await tester.tap(find.text(t));
    }
    await dokun('Öğrenilen');
    await tester.pump();
    expect(find.text('1/10 konu'), findsOneWidget);
    await dokun('Tekrar gereken');
    await tester.pump();
    expect(find.text('1/10 konu'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Çalışılmadı'), -120, scrollable: suzgec);
    await tester.tap(find.text('Çalışılmadı'));
    await tester.pump();
    expect(find.text('8/10 konu'), findsOneWidget);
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
    final tmp = Directory.systemTemp.createTempSync('rehber-konu');
    store.dir = tmp;
    store.imgDir = Directory('${tmp.path}/gorseller')..createSync();
    store.replaceAllSync({'v': 1});
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: KonuHaritasiScreen()));
    await tester.pump();
    expect(find.text('Basamak 1'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Namaz'), 200, scrollable: find.byType(Scrollable).last);
    await tester.tap(find.text('Namaz'));
    await tester.pump();
    expect(find.text('önce'), findsWidgets); // Taharet
    expect(find.text('sonra'), findsWidgets); // Cenaze, Hac
    expect(find.text('Konuyu aç'), findsOneWidget);
    // sıra görünümü
    await tester.tap(find.byTooltip('Sıra görünümü'));
    await tester.pump();
    expect(find.textContaining('Önce: Fıkıh usulü: hükümler'), findsWidgets);
    await tester.tap(find.byTooltip('Harita görünümü'));
    await tester.pump();
    // başka alan (çipler yatay kayar; doğrudan o alanla aç)
    await tester.pumpWidget(const MaterialApp(home: KonuHaritasiScreen(key: ValueKey('hadis'), alan: 'hadis')));
    await tester.pump();
    expect(find.text('Sened kopukluğu'), findsOneWidget);
    await tester.pumpWidget(const MaterialApp(home: KonuScreen(id: 'h-kopukluk')));
    await tester.pump();
    expect(find.text('Önce bunlar'), findsOneWidget);
    expect(find.text('Sınavda karıştırılan kavramlar'), findsOneWidget);
    expect(find.text('Muallak'), findsWidgets);
    await tester.tap(find.text('10 soruluk konu testi'));
    await tester.pumpAndSettle();
    expect(find.textContaining('· 1/10'), findsOneWidget);
    expect(tester.takeException(), isNull);
    // konu çipi: sınav açıklamasında
    // yeni MaterialApp: önceki Navigator yığınındaki test ekranı üstte kalmasın
    await tester.pumpWidget(MaterialApp(key: UniqueKey(), home: const Scaffold(body: KonuCipi(soruId: 's:1:0'))));
    await tester.pump();
    expect(find.text('Konu: Hac ve umre'), findsOneWidget);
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
