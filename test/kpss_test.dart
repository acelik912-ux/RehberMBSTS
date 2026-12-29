import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rehber_mbsts/app_state.dart';
import 'package:rehber_mbsts/kpss.dart';
import 'package:rehber_mbsts/kpss_sorular.dart';
import 'package:rehber_mbsts/screens/kpss_screen.dart';
import 'package:rehber_mbsts/screens/kpss_mulakat_screen.dart';

void main() {
  group('KPSS günlük programı', () {
    test('120 günün her biri ders ve görev içerir; hafta ve gün sırası tutarlıdır', () {
      expect(kpssGunProgrami, hasLength(120));
      for (var i = 0; i < kpssGunProgrami.length; i++) {
        final g = kpssGunProgrami[i];
        expect(g.no, i + 1);
        expect(g.hafta, i ~/ 6 + 1);
        expect(g.haftaninGunu, i % 6);
        expect(g.dersler, isNotEmpty);
        expect(g.gorevler, isNotEmpty);
        expect(g.dersler.map((d) => d.id).toSet().length, g.dersler.length);
      }
    });

    test('ders içerikleri boş değil ve her dersin kendini yoklama soruları var', () {
      expect(kpssDersleri.length, greaterThanOrEqualTo(30));
      for (final d in kpssDersleri) {
        expect(d.baslik.trim(), isNotEmpty, reason: d.id);
        expect(d.hedef.trim(), isNotEmpty, reason: d.id);
        expect(d.anlatim.trim().length, greaterThan(80), reason: d.id);
        expect(d.ornek.trim(), isNotEmpty, reason: d.id);
        expect(d.kontrol, isNotEmpty, reason: d.id);
      }
    });

    test('soru bankasındaki bütün sorular geçerli derslere ve dört seçeneğe bağlıdır', () {
      final dersIdleri=kpssDersleri.map((d)=>d.id).toSet();
      expect(kpssSorulari.map((s)=>s.id).toSet().length,kpssSorulari.length);
      for(final s in kpssSorulari){
        expect(dersIdleri.contains(s.dersId),isTrue,reason:s.id);
        expect(s.secenekler,hasLength(4),reason:s.id);
        expect(s.dogru,inInclusiveRange(0,3),reason:s.id);
        expect(s.aciklama,isNotEmpty,reason:s.id);
      }
    });

    test('normal günler P3, Kaymakamlık ve P32 havuzlarını dengeli kullanır', () {
      expect(kpssGenelDersleri,isNotEmpty);expect(kpssKaymakamDersleri,isNotEmpty);expect(kpssP32Dersleri,isNotEmpty);
      for(final g in kpssGunProgrami.where((g)=>!g.tekrarGunu)){
        expect(g.dersler,hasLength(3));
        expect(g.dersler.where((d)=>kpssGenelDersleri.any((x)=>x.id==d.id)).length,1);
        expect(g.dersler.where((d)=>kpssKaymakamDersleri.any((x)=>x.id==d.id)).length,1);
        expect(g.dersler.where((d)=>kpssP32Dersleri.any((x)=>x.id==d.id)).length,1);
      }
    });
    test('her dersin en az bir açıklamalı uygulama sorusu vardır', () {
      final soruDersleri=kpssSorulari.map((s)=>s.dersId).toSet();
      expect(soruDersleri,containsAll(kpssDersleri.map((d)=>d.id)));
    });

    test('iki haftada bir tekrar gününde deneme hedefi işaretlenir', () {
      final tekrarlar = kpssGunProgrami.where((g) => g.tekrarGunu).toList();
      expect(tekrarlar, hasLength(20));
      expect(tekrarlar.every((g) => g.haftaninGunu == 5), isTrue);
      expect(tekrarlar.where((g) => g.denemeGunu).length, 10);
    });
  });

  testWidgets('KPSS ekranı gün seçimini ve ders anlatımını aynı alanda gösterir', (tester) async {
    final temp = Directory.systemTemp.createTempSync('kpss-ekran-test');
    store.dir = temp;
    store.visual.removeWhere((k, _) => k.startsWith('kpss:v1:'));
    tester.view.physicalSize = const Size(1080, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const MaterialApp(home: KpssScreen()));
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('KPSS P3 / P32 + Kaymakamlık'), findsOneWidget);
    expect(find.text('Çalışma günleri'), findsOneWidget);

    // Ekranı gerçek telefon yüksekliğinde tut; yalnızca hedef bölüme kaydır.
    final ilkHafta = find.text('1. Hafta').first;
    await tester.ensureVisible(ilkHafta);
    await tester.pump(const Duration(milliseconds: 350));
    final ilkGun = find.text('1. Gün').first;
    expect(ilkGun, findsOneWidget);

    final anaKaydirma = find.descendant(
      of: find.byKey(const PageStorageKey('kpss-calisma-merkezi')),
      matching: find.byType(Scrollable),
    ).first;
    await tester.scrollUntilVisible(find.text('Bugünün dersleri'), 400, scrollable: anaKaydirma);
    await tester.pump(const Duration(milliseconds: 350));
    final dersler = find.text('Bugünün dersleri');
    expect(find.text('Gün 1 · Pazartesi'), findsOneWidget);
    expect(dersler, findsOneWidget);
    expect(find.text('KONU ANLATIMI'), findsWidgets);
    expect(tester.takeException(), isNull);

    // Ders anlatımı haftalık gün listesinin altında olduğundan, ikinci günü seçmeden
    // önce ana listeyi yukarı kaydırıp gün ızgarasını yeniden görünür yap.
    final ikinciGunFinder = find.text('2. Gün');
    await tester.dragUntilVisible(ikinciGunFinder, anaKaydirma, const Offset(0, 450));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.tap(ikinciGunFinder.first);
    await tester.pump(const Duration(milliseconds: 350));
    await tester.scrollUntilVisible(find.text('Gün 2 · Salı'), 400, scrollable: anaKaydirma);
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Gün 2 · Salı'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Kaymakamlık sözlü mülakat bölümü soru ve cevap çerçevesi sunar', (tester) async {
    final temp = Directory.systemTemp.createTempSync('kpss-mulakat-test');
    store.dir = temp;
    store.visual.removeWhere((k, _) => k.startsWith('kpss:v1:mulakat:'));
    // Tüm soru listesini tek seferde ekrana sığdırmak yerine gerçek telefon alanını kullan.
    tester.view.physicalSize = const Size(1080, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const MaterialApp(home: KpssMulakatScreen()));
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Cevap verirken kullanacağın yöntem'), findsOneWidget);
    expect(find.text('Kendini değerlendirme ölçütleri'), findsOneWidget);
    final ilkSoru = find.text('Neden kaymakam olmak istiyorsunuz?');
    await tester.ensureVisible(ilkSoru);
    await tester.pump(const Duration(milliseconds: 350));
    expect(ilkSoru, findsOneWidget);
    expect(tester.takeException(), isNull);
  });

}

