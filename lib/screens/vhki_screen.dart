import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../tts.dart';
import '../vhki.dart';
import '../widgets/read_bar.dart';

/// **kalın** işaretli metni çizer.
List<InlineSpan> _zengin(String s, {Color? renk}) {
  final out = <InlineSpan>[];
  final re = RegExp(r'\*\*(.+?)\*\*');
  var i = 0;
  for (final m in re.allMatches(s)) {
    if (m.start > i) out.add(TextSpan(text: s.substring(i, m.start)));
    out.add(TextSpan(text: m.group(1), style: TextStyle(fontWeight: FontWeight.w800, color: renk)));
    i = m.end;
  }
  if (i < s.length) out.add(TextSpan(text: s.substring(i)));
  return out;
}

/// VHKİ rehberi: bölüm listesi.
class VhkiScreen extends StatelessWidget {
  const VhkiScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('VHKİ rehberi')),
        body: FutureBuilder<VhkiVeri>(
          future: VhkiVeri.yukle(),
          builder: (context, snap) {
            if (!snap.hasData) return const Center(child: CircularProgressIndicator());
            final v = snap.data!;
            return ListView(padding: const EdgeInsets.all(16), children: [
              const Text(
                'Veri Hazırlama ve Kontrol İşletmeni görevde yükselme sınavı için: şartlar, müfredat, dilekçe ve resmî yazışma örnekleri, mevzuat özetleri.',
                style: TextStyle(fontSize: 14.5, height: 1.4),
              ),
              const SizedBox(height: 10),
              Material(
                color: const Color(0xFF2E7D32),
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => Navigator.push(context, MaterialPageRoute(settings: const RouteSettings(name: 'vhki-tekrar'), builder: (_) => VhkiTekrarScreen(veri: v))),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(children: [
                      const Icon(Icons.quiz, color: Colors.white),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text('Hızlı tekrar: ${v.kartSayisi} kart (karışık)', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
                      ),
                      const Icon(Icons.chevron_right, color: Colors.white),
                    ]),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              for (final b in v.bolumler)
                Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: CircleAvatar(backgroundColor: b.renk.withValues(alpha: 0.15), child: Text(b.ikon, style: const TextStyle(fontSize: 20))),
                    title: Text(b.baslik, style: const TextStyle(fontWeight: FontWeight.w800)),
                    subtitle: b.kartlar.isEmpty ? null : Text('${b.kartlar.length} tekrar kartı'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.push(context, MaterialPageRoute(settings: RouteSettings(name: 'vhki:${b.id}'), builder: (_) => VhkiBolumScreen(bolum: b))),
                  ),
                ),
              const SizedBox(height: 8),
              const Text(
                'Bu rehber özet ve hatırlatmadır; kanun ve yönetmeliklerin güncel metnini mevzuat.gov.tr ve mevzuat.diyanet.gov.tr adresinden oku. Her duyuru kendi şartlarını getirir.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ]);
          },
        ),
      );
}

/// Bölümü alt başlık alt başlık okunacak parçalara çevirir.
List<ReadItem> vhkiOkunacak(VhkiBolum b) {
  final out = <ReadItem>[];
  var baslik = b.baslik;
  final m = StringBuffer();
  void bitir() {
    if (m.toString().trim().isNotEmpty) out.add(ReadItem(baslik, '$baslik.\n$m'));
    m.clear();
  }

  for (final x in b.bloklar) {
    switch (x.k) {
      case 'h':
        bitir();
        baslik = x.x;
      case 'p' || 'b':
        m.writeln('${clean(x.x)}.');
      case 'n':
        m.writeln('Not: ${clean(x.x)}.');
      case 't':
        m.writeln('${x.r.map(clean).where((e) => e.isNotEmpty).join(': ')}.');
      case 'e':
        m.writeln('Örnek metin: ${clean(x.x)}. Metni ekranda görebilirsin.');
      case 'q':
        m.writeln('Soru: ${clean(x.x)}. Cevap: ${clean(x.a)}.');
    }
  }
  bitir();
  return out;
}

/// Tek bölümün içeriği.
class VhkiBolumScreen extends StatelessWidget {
  final VhkiBolum bolum;
  const VhkiBolumScreen({super.key, required this.bolum});

  @override
  Widget build(BuildContext context) {
    final w = <Widget>[];
    final tablo = <VhkiBlok>[];
    void tabloBitir() {
      if (tablo.isEmpty) return;
      w.add(_Tablo(satirlar: List.of(tablo), renk: bolum.renk));
      tablo.clear();
    }

    for (final b in bolum.bloklar) {
      if (b.k == 't' || b.k == 'th') {
        tablo.add(b);
        continue;
      }
      tabloBitir();
      switch (b.k) {
        case 'h':
          w.add(Padding(
            padding: const EdgeInsets.only(top: 16, bottom: 6),
            child: Text(b.x, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: bolum.renk)),
          ));
        case 'p':
          w.add(Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Text.rich(TextSpan(children: _zengin(b.x)), style: const TextStyle(fontSize: 16, height: 1.45)),
          ));
        case 'b':
          w.add(Padding(
            padding: const EdgeInsets.fromLTRB(4, 3, 0, 3),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Padding(padding: const EdgeInsets.only(top: 7, right: 10), child: Icon(Icons.circle, size: 7, color: bolum.renk)),
              Expanded(child: Text.rich(TextSpan(children: _zengin(b.x)), style: const TextStyle(fontSize: 16, height: 1.4))),
            ]),
          ));
        case 'n':
          w.add(Container(
            margin: const EdgeInsets.symmetric(vertical: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: const Color(0xFFFFF3CD), borderRadius: BorderRadius.circular(10), border: Border.all(color: const Color(0xFFE0B63A))),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Icon(Icons.info_outline, size: 20, color: Color(0xFF8A6A00)),
              const SizedBox(width: 8),
              Expanded(child: Text.rich(TextSpan(children: _zengin(b.x)), style: const TextStyle(fontSize: 14.5, height: 1.4, color: Color(0xFF4A3A00)))),
            ]),
          ));
        case 'e':
          w.add(_Ornek(blok: b, renk: bolum.renk));
        case 'q':
          w.add(_Kart(soru: b.x, cevap: b.a, renk: bolum.renk));
      }
    }
    tabloBitir();
    // Metin seçme (SelectionArea) bilerek yok: basılı tutma baloncuk işaretlemeye ayrılır.
    return Readable(
      label: bolum.baslik,
      items: () => vhkiOkunacak(bolum),
      child: Scaffold(
        appBar: AppBar(title: Text(bolum.baslik, overflow: TextOverflow.ellipsis)),
        body: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 32), children: w),
      ),
    );
  }
}

class _Tablo extends StatelessWidget {
  final List<VhkiBlok> satirlar;
  final Color renk;
  const _Tablo({required this.satirlar, required this.renk});

  @override
  Widget build(BuildContext context) {
    final n = satirlar.map((s) => s.r.length).reduce(max);
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(border: Border.all(color: renk.withValues(alpha: 0.35)), borderRadius: BorderRadius.circular(10)),
      clipBehavior: Clip.antiAlias,
      child: Table(
        columnWidths: {
          for (var i = 0; i < n; i++) i: i == 0 && n > 1 ? const FlexColumnWidth(1.1) : const FlexColumnWidth(2),
        },
        border: TableBorder(horizontalInside: BorderSide(color: renk.withValues(alpha: 0.2))),
        children: [
          for (final s in satirlar)
            TableRow(
              decoration: BoxDecoration(color: s.k == 'th' ? renk.withValues(alpha: 0.18) : null),
              children: [
                for (var i = 0; i < n; i++)
                  Padding(
                    padding: const EdgeInsets.all(8),
                    child: Text.rich(
                      TextSpan(children: _zengin(i < s.r.length ? s.r[i] : '')),
                      style: TextStyle(fontSize: 14.5, height: 1.35, fontWeight: s.k == 'th' || (i == 0 && n > 1) ? FontWeight.w700 : FontWeight.w400),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class _Ornek extends StatelessWidget {
  final VhkiBlok blok;
  final Color renk;
  const _Ornek({required this.blok, required this.renk});

  @override
  Widget build(BuildContext context) {
    final metin = blok.l.join('\n');
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(color: const Color(0xFFF7F4EC), borderRadius: BorderRadius.circular(12), border: Border.all(color: renk.withValues(alpha: 0.4))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Container(
          padding: const EdgeInsets.fromLTRB(12, 6, 4, 6),
          decoration: BoxDecoration(color: renk.withValues(alpha: 0.15), borderRadius: const BorderRadius.vertical(top: Radius.circular(11))),
          child: Row(children: [
            Expanded(child: Text(blok.x, style: TextStyle(fontWeight: FontWeight.w800, color: renk))),
            TextButton.icon(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: metin));
                if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Metin kopyalandı')));
              },
              icon: const Icon(Icons.copy, size: 16),
              label: const Text('Kopyala'),
            ),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.all(14),
          child: Text(metin, style: const TextStyle(fontFamily: 'serif', fontSize: 15, height: 1.45)),
        ),
      ]),
    );
  }
}

/// Dokununca cevabı açılan hızlı tekrar kartı.
class _Kart extends StatefulWidget {
  final String soru, cevap;
  final Color renk;
  const _Kart({super.key, required this.soru, required this.cevap, required this.renk});

  @override
  State<_Kart> createState() => _KartState();
}

class _KartState extends State<_Kart> {
  bool _acik = false;

  @override
  Widget build(BuildContext context) => Card(
        margin: const EdgeInsets.symmetric(vertical: 4),
        color: widget.renk.withValues(alpha: 0.07),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => setState(() => _acik = !_acik),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(Icons.help_outline, size: 20, color: widget.renk),
                const SizedBox(width: 8),
                Expanded(child: Text(widget.soru, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, height: 1.3))),
              ]),
              if (_acik) ...[
                const Divider(height: 18),
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Icon(Icons.check_circle, size: 20, color: Color(0xFF2E7D32)),
                  const SizedBox(width: 8),
                  Expanded(child: Text(widget.cevap, style: const TextStyle(fontSize: 15.5, height: 1.35))),
                ]),
              ] else
                const Padding(padding: EdgeInsets.only(top: 6, left: 28), child: Text('Cevap için dokun', style: TextStyle(fontSize: 12, color: Colors.grey))),
            ]),
          ),
        ),
      );
}

/// Tüm bölümlerin kartları karışık sırayla.
class VhkiTekrarScreen extends StatefulWidget {
  final VhkiVeri veri;
  const VhkiTekrarScreen({super.key, required this.veri});

  @override
  State<VhkiTekrarScreen> createState() => _VhkiTekrarScreenState();
}

class _VhkiTekrarScreenState extends State<VhkiTekrarScreen> {
  late List<(VhkiBlok, Color)> _liste;
  int _sira = 0; // yeni karıştırmada kartların durumunu sıfırlamak için anahtar

  @override
  void initState() {
    super.initState();
    _karistir();
  }

  void _karistir() {
    _liste = [
      for (final b in widget.veri.bolumler)
        for (final k in b.kartlar) (k, b.renk),
    ]..shuffle(Random());
    _sira++;
  }

  @override
  Widget build(BuildContext context) => Readable(
        label: 'Hızlı tekrar',
        items: () => [for (final k in _liste) ReadItem(k.$1.x, 'Soru: ${clean(k.$1.x)}. Cevap: ${clean(k.$1.a)}.')],
        child: Scaffold(
          appBar: AppBar(
            title: Text('Hızlı tekrar (${_liste.length})'),
            actions: [IconButton(tooltip: 'Karıştır', icon: const Icon(Icons.shuffle), onPressed: () => setState(_karistir))],
          ),
          body: ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: _liste.length,
            itemBuilder: (_, i) => _Kart(key: ValueKey('$_sira-$i'), soru: _liste[i].$1.x, cevap: _liste[i].$1.a, renk: _liste[i].$2),
          ),
        ),
      );
}
