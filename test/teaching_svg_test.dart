import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_svg/flutter_svg.dart';

void main() {
  testWidgets('Öğretici SVG şemaları uygulamada yüklenir', (tester) async {
    const paths = [
      'assets/sema/fikhi_mezhepler.svg',
      'assets/sema/dinler_tarihi_siniflama.svg',
      'assets/sema/tefsir_yontemleri.svg',
    ];

    for (final path in paths) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 360,
                child: SvgPicture.asset(path, fit: BoxFit.contain),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: '$path yüklenemedi');
      expect(find.byType(SvgPicture), findsOneWidget);
    }
  });
}
