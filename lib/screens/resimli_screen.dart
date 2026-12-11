import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_state.dart';
import '../dil.dart';
import 'dil_screen.dart';

const _krem = Color(0xFFF7F1E3);
const _kirmizi = Color(0xFFB3402F);
const _kahve = Color(0xFF8D6E63);

/// "çekiyor · çekmek" → ("çekiyor", "çekmek")
(String, String) _ayir(String s) {
  final i = s.indexOf(' · ');
  return i < 0 ? (s, '') : (s.substring(0, i), s.substring(i + 3));
}

String _buyukIlk(String s) => s.isEmpty ? s : (s[0] == 'i' ? 'İ' : s[0] == 'ı' ? 'I' : s[0].toUpperCase()) + s.substring(1);

/// Kartın görseli; görsel yoksa emoji ile yer tutucu.
class KartResmi extends StatelessWidget {
  final Cumle c;
  final double emojiBoy;
  const KartResmi({super.key, required this.c, this.emojiBoy = 54});

  @override
  Widget build(BuildContext context) => AspectRatio(
        aspectRatio: 1,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _kahve, width: 1.6),
            color: c.resim.isEmpty ? const Color(0xFFFFF8E8) : null,
          ),
          clipBehavior: Clip.antiAlias,
          child: c.resim.isNotEmpty
              ? Container(color: const Color(0xFFFFF8E8), padding: const EdgeInsets.all(6), child: Image.asset(c.resim, fit: BoxFit.contain))
              : Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text(c.emoji, style: TextStyle(fontSize: emojiBoy)),
                  const SizedBox(height: 4),
                  const Text('görsel bekleniyor', style: TextStyle(fontSize: 10.5, color: Colors.grey)),
                ]),
        ),
      );
}

/// Resimli kelime seti: kartlar ızgarada, örnekteki gibi resim + Türkçe + üç dil.
class ResimliScreen extends StatelessWidget {
  final DilGrup grup;
  const ResimliScreen({super.key, required this.grup});

  @override
  Widget build(BuildContext context) {
    final eksik = grup.items.where((c) => c.resim.isEmpty).length;
    return Scaffold(
      backgroundColor: _krem,
      appBar: AppBar(title: Text('${grup.icon} ${grup.title}', style: const TextStyle(fontSize: 16))),
      body: AnimatedBuilder(
        animation: store,
        builder: (context, _) => ListView(padding: const EdgeInsets.all(10), children: [
          Text(grup.story, style: const TextStyle(fontSize: 13.5, height: 1.4)),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: () => Navigator.push(context, MaterialPageRoute(settings: RouteSettings(name: 'dilgrup:${grup.id}'), builder: (_) => DilCalisScreen(grup: grup, sinaBasla: true))),
            icon: const Icon(Icons.psychology),
            label: const Text('Sına: resmi gör, üç dilde söyle'),
          ),
          if (eksik > 0 && grup.istem.isNotEmpty) _IstemKutusu(grup: grup, eksik: eksik),
          const SizedBox(height: 8),
          for (var i = 0; i < grup.items.length; i += 2)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: IntrinsicHeight(
                child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Expanded(child: _Kart(c: grup.items[i])),
                  const SizedBox(width: 8),
                  Expanded(child: i + 1 < grup.items.length ? _Kart(c: grup.items[i + 1]) : const SizedBox()),
                ]),
              ),
            ),
        ]),
      ),
    );
  }
}

class _IstemKutusu extends StatelessWidget {
  final DilGrup grup;
  final int eksik;
  const _IstemKutusu({required this.grup, required this.eksik});

  @override
  Widget build(BuildContext context) => Card(
        margin: const EdgeInsets.only(top: 8),
        child: ExpansionTile(
          leading: const Icon(Icons.auto_awesome),
          title: Text('$eksik kartın görseli yok', style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: const Text('İstemi kopyala, Gemini\'ye yapıştır; çıkan 9 çıkartmalı görseli bana gönder, arka planını silip kartlara yerleştiririm.'),
          childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: FilledButton.tonalIcon(
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: grup.istem));
                  if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Gemini istemi kopyalandı.')));
                },
                icon: const Icon(Icons.copy),
                label: const Text('Gemini istemini kopyala'),
              ),
            ),
            const SizedBox(height: 6),
            SelectableText(grup.istem, style: const TextStyle(fontSize: 12, height: 1.35)),
          ],
        ),
      );
}

class _Kart extends StatelessWidget {
  final Cumle c;
  const _Kart({required this.c});

  @override
  Widget build(BuildContext context) {
    final (tr, trSozluk) = _ayir(c.turkish);
    final (ar, _) = _ayir(c.texts[2]);
    final (arOku, _) = _ayir(c.readings[2]);
    final (bs, _) = _ayir(c.texts[0]);
    final (en, _) = _ayir(c.texts[1]);
    final bildim = store.visual['dil:${c.id}'] == true;
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      elevation: 1,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _ayrinti(context, c),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(children: [
            Stack(children: [
              KartResmi(c: c),
              if (bildim) const Positioned(right: 4, top: 4, child: Icon(Icons.check_circle, color: Color(0xFF3F7A3A), size: 22)),
            ]),
            const SizedBox(height: 6),
            Text(_buyukIlk(tr), textAlign: TextAlign.center, style: const TextStyle(color: _kirmizi, fontWeight: FontWeight.w900, fontSize: 19, height: 1.15)),
            if (trSozluk.isNotEmpty) Text('($trSozluk)', style: const TextStyle(fontSize: 11.5, color: Colors.grey)),
            Text(ar, textDirection: TextDirection.rtl, textAlign: TextAlign.center, style: arapcaYazi.copyWith(fontSize: 25, height: 1.7, color: Colors.black87)),
            Text(arOku, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
            const Divider(height: 10),
            Text('🇧🇦 $bs', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5, color: Colors.black87)),
            Text('🇬🇧 $en', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5, color: Colors.black87)),
          ]),
        ),
      ),
    );
  }
}

/// Kart ayrıntısı: büyük resim, üç dil (dinleme düğmeleriyle), sözlük biçimleri ve sahne.
void _ayrinti(BuildContext context, Cumle c) {
  final (tr, trSozluk) = _ayir(c.turkish);
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.9),
    builder: (_) => SafeArea(
      child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(16, 0, 16, 20), children: [
        Center(child: SizedBox(width: 240, child: KartResmi(c: c, emojiBoy: 90))),
        const SizedBox(height: 8),
        Text(_buyukIlk(tr), textAlign: TextAlign.center, style: const TextStyle(color: _kirmizi, fontWeight: FontWeight.w900, fontSize: 24)),
        if (trSozluk.isNotEmpty) Text('sözlük biçimi: $trSozluk', textAlign: TextAlign.center, style: const TextStyle(color: Colors.grey)),
        LangBlocks(c: c),
        const SizedBox(height: 8),
        if (c.hook.isNotEmpty) Text('🎬 ${c.hook}', style: const TextStyle(fontSize: 13.5, height: 1.35)),
        if (c.texts.any((t) => t.contains(' · ')))
          const Padding(
            padding: EdgeInsets.only(top: 6),
            child: Text('"·" işaretinden sonraki biçim sözlükte aranan biçimdir (mastar / to … / mâzî).', style: TextStyle(fontSize: 12, color: Colors.grey)),
          ),
      ]),
    ),
  );
}
