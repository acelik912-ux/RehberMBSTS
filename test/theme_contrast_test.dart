import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rehber_mbsts/main.dart' show RehberApp;
import 'package:rehber_mbsts/app_state.dart';
import 'package:rehber_mbsts/baglanti.dart';
import 'package:rehber_mbsts/content.dart';
import 'package:rehber_mbsts/konu.dart';
import 'package:rehber_mbsts/plan.dart';

double _contrast(Color a, Color b) {
  final x = a.computeLuminance();
  final y = b.computeLuminance();
  final hi = x > y ? x : y;
  final lo = x > y ? y : x;
  return (hi + 0.05) / (lo + 0.05);
}

void _expectCardTextContrast(WidgetTester tester, ThemeData theme) {
  final cards = find.byType(Card);
  expect(cards, findsWidgets);
  for (final element in cards.evaluate()) {
    final card = element.widget as Card;
    final background = card.color ?? theme.cardTheme.color ?? theme.colorScheme.surfaceContainerLow;
    final texts = find.descendant(of: find.byWidget(card), matching: find.byType(Text));
    for (final textElement in texts.evaluate()) {
      final text = textElement.widget as Text;
      final inherited = DefaultTextStyle.of(textElement).style.color ??
          theme.textTheme.bodyMedium?.color ??
          theme.colorScheme.onSurface;
      final foreground = text.style?.color ?? inherited;
      expect(
        _contrast(foreground, background),
        greaterThanOrEqualTo(4.5),
        reason: 'Ana ekran kartında metin/zemin kontrastı 4.5:1 altında: ${text.data}',
      );
    }
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    content = await Content.load();
    await Baglanti.yukle();
    await PlanHafta.yukle();
    await KonuAgaci.yukle();
  });

  testWidgets('koyu cihaz modunda ana ekran kartlari en az 4.5:1 kontrast korur', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

    final tmp = Directory.systemTemp.createTempSync('rehber-theme-contrast');
    store.dir = tmp;
    store.imgDir = Directory('${tmp.path}/gorseller')..createSync();
    store.kayitKapali = true;
    store.replaceAllSync({'v': 1});

    await tester.pumpWidget(const RehberApp());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    final countdown = find.byWidgetPredicate((w) =>
        w is Container &&
        w.decoration is BoxDecoration &&
        (w.decoration as BoxDecoration).color == const Color(0xFF2E5A93).withValues(alpha: 0.12));
    expect(countdown, findsOneWidget);

    final theme = Theme.of(tester.element(countdown));
    expect(theme.brightness, Brightness.light, reason: 'Koyu cihazda mevcut uygulama açık temada kalmalı');

    final bg = (tester.widget<Container>(countdown).decoration as BoxDecoration).color!;
    final effectiveBg = Color.alphaBlend(bg, theme.scaffoldBackgroundColor);
    final texts = find.descendant(of: countdown, matching: find.byType(Text));
    expect(texts, findsWidgets);
    for (final element in texts.evaluate()) {
      final text = element.widget as Text;
      final foreground = text.style?.color;
      expect(foreground, isNotNull, reason: 'Açık zeminli sayaç kartı tema rengini miras almamalı');
      expect(_contrast(foreground!, effectiveBg), greaterThanOrEqualTo(4.5));
    }

    final rota = find.byKey(const ValueKey('gunluk-rota-karti'));
    expect(rota, findsOneWidget);
    final rotaMaterial = tester.widget<Material>(rota);
    expect(_contrast(Colors.white, rotaMaterial.color!), greaterThanOrEqualTo(4.5));

    _expectCardTextContrast(tester, theme);

    // Konular ve Hafıza sekmelerindeki kartlar da aynı kontrast kuralına uymalı.
    await tester.tap(find.text('Konular').last);
    await tester.pumpAndSettle();
    _expectCardTextContrast(tester, theme);

    await tester.tap(find.text('Hafıza').last);
    await tester.pumpAndSettle();
    _expectCardTextContrast(tester, theme);
  });
}
