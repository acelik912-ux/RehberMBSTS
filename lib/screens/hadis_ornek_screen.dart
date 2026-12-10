import 'package:flutter/material.dart';

import '../tablolar.dart';
import 'tablolar_screen.dart';

const hadisOrnekId = 'hadis-ornekleri';
const _renkler = [Color(0xFF2B4C7E), Color(0xFF2E7D32), Color(0xFFB35C00), Color(0xFFA8402F), Color(0xFF00796B), Color(0xFF6A1B9A)];

void hadisOrnekAc(BuildContext context) =>
    Navigator.push(context, MaterialPageRoute(settings: const RouteSettings(name: 'hadis-ornekleri'), builder: (_) => const HadisOrnekScreen()));

/// Solda örnek hadis, sağda türü (hasen, garîb, munkatı', mu'dal…) ve nedeni.
class HadisOrnekScreen extends StatefulWidget {
  const HadisOrnekScreen({super.key});
  @override
  State<HadisOrnekScreen> createState() => _HadisOrnekScreenState();
}

class _HadisOrnekScreenState extends State<HadisOrnekScreen> {
  bool _gizli = false;
  final _acik = <String>{};

  @override
  Widget build(BuildContext context) => FutureBuilder<List<Tablo>>(
        future: Tablo.yukle(),
        builder: (context, snap) {
          final t = snap.data?.where((x) => x.id == hadisOrnekId).firstOrNull;
          return Scaffold(
            appBar: AppBar(
              title: const Text('Örnek hadislerle çeşitler'),
              actions: [
                IconButton(
                  tooltip: _gizli ? 'Türleri göster' : 'Türleri gizle (kendini dene)',
                  icon: Icon(_gizli ? Icons.visibility : Icons.visibility_off),
                  onPressed: () => setState(() {
                    _gizli = !_gizli;
                    _acik.clear();
                  }),
                ),
                if (t != null)
                  IconButton(
                    tooltip: 'Tablo olarak (yakınlaştırılabilir)',
                    icon: const Icon(Icons.table_chart),
                    onPressed: () => Navigator.push(context, MaterialPageRoute(settings: RouteSettings(name: 'tablo:${t.id}'), builder: (_) => TabloScreen(tablo: t))),
                  ),
              ],
            ),
            body: t == null
                ? const Center(child: CircularProgressIndicator())
                : ListView(padding: const EdgeInsets.fromLTRB(10, 10, 10, 30), children: [
                    Text(
                      _gizli
                          ? 'Türler gizli: hadisi oku, türünü tahmin et, sonra sağdaki kutuya dokun.'
                          : 'Solda örnek hadis, sağda türü ve nedeni. Kendini denemek için sağ üstteki göz düğmesiyle türleri gizle.',
                      style: const TextStyle(fontSize: 13.5, height: 1.4),
                    ),
                    for (var bi = 0; bi < t.bolumler.length; bi++) ...[
                      Container(
                        margin: const EdgeInsets.only(top: 16, bottom: 6),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                        decoration: BoxDecoration(color: _renkler[bi % _renkler.length], borderRadius: BorderRadius.circular(8)),
                        child: Text(t.bolumler[bi].baslik, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15)),
                      ),
                      for (final r in t.bolumler[bi].satir) _satir('${t.id}:${r.no}', r, _renkler[bi % _renkler.length]),
                    ],
                    const SizedBox(height: 12),
                    for (final n in t.notlar) Text(n, style: const TextStyle(fontSize: 12, color: Colors.grey)),
                  ]),
          );
        },
      );

  Widget _satir(String anahtar, TabloSatir r, Color renk) {
    final kapali = _gizli && !_acik.contains(anahtar);
    final kaynak = r.hucre.length > 3 ? r.hucre[3] : '';
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          // Sol: örnek hadis
          Expanded(
            flex: 11,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 9, 8, 9),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${r.no}. ${r.ikon}', style: TextStyle(fontWeight: FontWeight.w900, color: renk, fontSize: 13)),
                const SizedBox(height: 3),
                Text(r.hucre[0], style: const TextStyle(fontSize: 14.5, height: 1.4, fontStyle: FontStyle.italic)),
                if (kaynak.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(kaynak, style: const TextStyle(fontSize: 11.5, color: Colors.grey)),
                ],
              ]),
            ),
          ),
          // Sağ: türü ve nedeni
          Expanded(
            flex: 8,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _gizli ? () => setState(() => _acik.contains(anahtar) ? _acik.remove(anahtar) : _acik.add(anahtar)) : null,
              child: Container(
                color: renk.withValues(alpha: 0.10),
                padding: const EdgeInsets.fromLTRB(9, 9, 9, 9),
                child: kapali
                    ? Center(
                        child: Column(mainAxisSize: MainAxisSize.min, children: [
                          Icon(Icons.help_outline, color: renk),
                          Text('Ne tür?\nDokun', textAlign: TextAlign.center, style: TextStyle(color: renk, fontWeight: FontWeight.w700, fontSize: 12.5)),
                        ]),
                      )
                    : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(r.hucre[1], style: TextStyle(fontWeight: FontWeight.w900, color: renk, fontSize: 14.5, height: 1.25)),
                        const SizedBox(height: 5),
                        Text(r.hucre[2], style: const TextStyle(fontSize: 12.5, height: 1.35)),
                      ]),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}
