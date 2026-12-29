import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rehber_mbsts/main.dart' show RehberApp;
import 'package:rehber_mbsts/app_state.dart';
import 'package:rehber_mbsts/baglanti.dart';
import 'package:rehber_mbsts/content.dart';
import 'package:rehber_mbsts/konu.dart';
import 'package:rehber_mbsts/plan.dart';
import 'package:rehber_mbsts/screens/backup_screen.dart' show BackupScreen;
import 'package:rehber_mbsts/screens/cards_screen.dart' show CardsScreen;
import 'package:rehber_mbsts/screens/gunluk_screen.dart' show GunlukScreen;
import 'package:rehber_mbsts/screens/konu_haritasi_screen.dart' show KonuHaritasiScreen;
import 'package:rehber_mbsts/screens/settings_screen.dart' show SettingsScreen;
import 'package:rehber_mbsts/screens/yanlislar_screen.dart' show YanlislarScreen;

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

void _expectVisibleSurfaceTextContrast(WidgetTester tester, ThemeData theme, Finder surface, ModalRoute<dynamic> route) {
  // Only inspect the active screen. Previous routes remain mounted beneath
  // Navigator.push and must not leak their text into this screen's audit.
  final scopedTexts = find.descendant(of: surface, matching: find.byType(Text));
  for (final element in scopedTexts.evaluate()) {
    if (ModalRoute.of(element) != route) continue;
    final text = element.widget as Text;
    var backgrounds = <Color>[];
    var faded = false;
    element.visitAncestorElements((ancestor) {
      final widget = ancestor.widget;
      if (widget is Opacity && widget.opacity < 0.99) faded = true;
      if (widget is Card) {
        backgrounds = [widget.color ?? theme.cardTheme.color ?? theme.colorScheme.surfaceContainerLow];
        return false;
      }
      if (widget is Material && widget.color != null && widget.color!.alpha == 255) {
        backgrounds = [widget.color!];
        return false;
      }
      if (widget is Container) {
        final decoration = widget.decoration is BoxDecoration ? widget.decoration as BoxDecoration : null;
        final color = widget.color ?? decoration?.color;
        if (color != null && color.alpha == 255) {
          backgrounds = [color];
          return false;
        }
        final gradient = decoration?.gradient;
        if (gradient != null && gradient.colors.isNotEmpty && gradient.colors.every((c) => c.alpha == 255)) {
          backgrounds = gradient.colors;
          return false;
        }
      }
      if (widget is DecoratedBox && widget.decoration is BoxDecoration) {
        final decoration = widget.decoration as BoxDecoration;
        final color = decoration.color;
        if (color != null && color.alpha == 255) {
          backgrounds = [color];
          return false;
        }
        final gradient = decoration.gradient;
        if (gradient != null && gradient.colors.isNotEmpty && gradient.colors.every((c) => c.alpha == 255)) {
          backgrounds = gradient.colors;
          return false;
        }
      }
      return true;
    });
    if (backgrounds.isEmpty || faded) continue;
    final inherited = DefaultTextStyle.of(element).style.color ??
        theme.textTheme.bodyMedium?.color ??
        theme.colorScheme.onSurface;
    final foreground = text.style?.color ?? inherited;
    for (final background in backgrounds) {
      final effectiveForeground = foreground.alpha == 255
          ? foreground
          : Color.alphaBlend(foreground, background);
      expect(
        _contrast(effectiveForeground, background),
        greaterThanOrEqualTo(4.5),
        reason: 'Görünen yüzeyde metin/zemin kontrastı 4.5:1 altında: ${text.data}',
      );
    }
  }

  final scopedFields = find.descendant(of: surface, matching: find.byType(TextField));
  for (final element in scopedFields.evaluate()) {
    if (ModalRoute.of(element) != route) continue;
    final field = element.widget as TextField;
    final decoration = field.decoration ?? const InputDecoration();
    final background = decoration.filled == true ? decoration.fillColor : null;
    final hint = decoration.hintText;
    if (background == null || background.alpha != 255 || hint == null) continue;
    final foreground = decoration.hintStyle?.color ??
        theme.inputDecorationTheme.hintStyle?.color ??
        theme.textTheme.bodyMedium?.color ??
        theme.colorScheme.onSurface;
    final effectiveForeground = foreground.alpha == 255
        ? foreground
        : Color.alphaBlend(foreground, background);
    expect(
      _contrast(effectiveForeground, background),
      greaterThanOrEqualTo(4.5),
      reason: 'Metin alanı ipucu kontrastı 4.5:1 altında: $hint',
    );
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

    // Konular ve Hafıza sekmelerindeki kartlar da aynı kontrast kuralına uymalı.
    await tester.tap(find.text('Konular').last);
    await tester.pumpAndSettle();
    _expectCardTextContrast(tester, theme);

    await tester.tap(find.text('Hafıza').last);
    await tester.pumpAndSettle();
    _expectCardTextContrast(tester, theme);
  });

  testWidgets('günlük, konu haritası, yanlışlar, kartlar, ayarlar ve yedek ekranlarında yüzey kontrastı korunur', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

    final tmp = Directory.systemTemp.createTempSync('rehber-all-screen-contrast');
    store.dir = tmp;
    store.imgDir = Directory('${tmp.path}/gorseller')..createSync();
    store.kayitKapali = true;
    store.replaceAllSync({'v': 1});

    await tester.pumpWidget(const RehberApp());
    await tester.pumpAndSettle();
    final navigator = tester.state<NavigatorState>(find.byType(Navigator).first);

    Future<void> checkScreen(Widget screen) async {
      navigator.push(MaterialPageRoute<void>(builder: (_) => screen));
      await tester.pumpAndSettle();
      final page = find.byWidget(screen);
      expect(page, findsOneWidget);
      final route = ModalRoute.of(tester.element(page));
      expect(route?.isCurrent, isTrue);
      final scaffold = find.descendant(of: page, matching: find.byType(Scaffold));
      expect(scaffold, findsOneWidget);
      _expectVisibleSurfaceTextContrast(tester, Theme.of(tester.element(scaffold)), scaffold, route!);
      navigator.pop();
      await tester.pumpAndSettle();
    }

    await checkScreen(const GunlukScreen());
    await checkScreen(const KonuHaritasiScreen());
    await checkScreen(const YanlislarScreen());
    await checkScreen(const CardsScreen());
    await checkScreen(const SettingsScreen());
    await checkScreen(const BackupScreen());
  });

}
