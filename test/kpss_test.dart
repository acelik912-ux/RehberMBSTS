import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rehber_mbsts/app_state.dart';
import 'package:rehber_mbsts/kpss.dart';
import 'package:rehber_mbsts/kpss_sorular.dart';
import 'package:rehber_mbsts/screens/kpss_screen.dart';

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
    await store.save();
    tester.view.physicalSize = const Size(1080, 5000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const MaterialApp(home: KpssScreen()));
    await tester.pumpAndSettle();

    expect(find.text('KPSS P3 + Kaymakamlık'), findsOneWidget);
    expect(find.text('Çalışma günleri'), findsOneWidget);
    expect(find.text('Gün 1 · Pazartesi'), findsOneWidget);
    expect(find.text('Bugünün dersleri'), findsOneWidget);
    expect(find.text('KONU ANLATIMI'), findsWidgets);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('2. Gün').first);
    await tester.pumpAndSettle();
    expect(find.text('Gün 2 · Salı'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
