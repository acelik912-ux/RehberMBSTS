import 'package:flutter/material.dart';

import '../content.dart';

/// 8 ana alanın 3B görselleri (assets/categories/, 1024×1024 şeffaf PNG).
/// Alan kimliği → dosya. Mezhepler alanının kimliği 'mezhep', dosyası 'mezhepler.png'.
const alanGorselleri = <String, String>{
  'fikih': 'assets/categories/fikih.png',
  'hadis': 'assets/categories/hadis.png',
  'kelam': 'assets/categories/kelam.png',
  'kuran': 'assets/categories/kuran.png',
  'tefsir': 'assets/categories/tefsir.png',
  'siyer': 'assets/categories/siyer.png',
  'mezhep': 'assets/categories/mezhepler.png',
  'dinler': 'assets/categories/dinler.png',
};

/// Alanın 3B görseli; kare kutuya oranı bozulmadan sığar (kırpma yok, şeffaflık korunur).
/// Görsel bulunamaz ya da açılamazsa alanın eski simgesi gösterilir; uygulama çökmez.
/// Bellek için görsel ekranda kapladığı boyutta çözülür (1024 px'lik dosyanın tamamı değil).
class AlanGorseli extends StatelessWidget {
  final Area area;
  final double size;

  /// Yalnız testler için: dosya yolunu değiştirir (eksik görselde yedeğin çalıştığını sınamak).
  @visibleForTesting
  final String? yol;

  const AlanGorseli({super.key, required this.area, required this.size, this.yol});

  Widget _yedek() => SizedBox(
        width: size,
        height: size,
        child: Center(
          child: CircleAvatar(
            radius: size * 0.36,
            backgroundColor: area.color.withValues(alpha: 0.15),
            child: Icon(area.icon, color: area.color, size: size * 0.4),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final dosya = yol ?? alanGorselleri[area.id];
    if (dosya == null) return _yedek();
    final px = (size * MediaQuery.devicePixelRatioOf(context)).round().clamp(48, 1024).toInt();
    return SizedBox(
      width: size,
      height: size,
      child: Image.asset(
        dosya,
        width: size,
        height: size,
        fit: BoxFit.contain,
        cacheWidth: px,
        filterQuality: FilterQuality.medium,
        gaplessPlayback: true,
        semanticLabel: area.name,
        errorBuilder: (context, error, stackTrace) => _yedek(),
      ),
    );
  }
}
