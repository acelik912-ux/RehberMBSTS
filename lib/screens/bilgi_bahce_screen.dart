import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../agac_resim.dart';
import 'bilgi_bahce3d.dart';
import '../vhki.dart';
import 'tahta_screen.dart';
import 'vhki_screen.dart';

/// Bilgi bahçesi: her konu bir ağaç. Yürü, ağacın önünde dur, terimlere dokun.
class BilgiBahceScreen extends StatefulWidget {
  const BilgiBahceScreen({super.key});

  @override
  State<BilgiBahceScreen> createState() => _BilgiBahceScreenState();
}

class _BilgiBahceScreenState extends State<BilgiBahceScreen> {
  List<TahtaVeri>? _veri;
  VhkiVeri? _vhki;
  int _sec = 0;
  int _rev = 0; // resim değişince bahçe yeniden kurulur
  bool _isliyor = false;

  @override
  void initState() {
    super.initState();
    Future.wait([TahtaVeri.load(), agacResim.yukle(), VhkiVeri.yukle()]).then((r) {
      if (mounted) {
        setState(() {
          _veri = r[0] as List<TahtaVeri>;
          _vhki = r[2] as VhkiVeri;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final v = _veri;
    return Scaffold(
      backgroundColor: const Color(0xFF0A0F1C),
      appBar: AppBar(
        title: const Text('Bilgi bahçesi'),
        actions: [
          if (v != null)
            PopupMenuButton<int>(
              tooltip: 'Konu seç',
              initialValue: _sec,
              onSelected: (i) => setState(() => _sec = i),
              itemBuilder: (_) => [
                for (var i = 0; i < v.length; i++) PopupMenuItem(value: i, child: Text(v[i].t)),
                if (_vhki != null) PopupMenuItem(value: v.length, child: const Text('VHKİ rehberi')),
              ],
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Text(_sec >= v.length ? 'VHKİ rehberi' : v[_sec].t, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                  const Icon(Icons.arrow_drop_down),
                ]),
              ),
            ),
        ],
      ),
      body: v == null || _isliyor
          ? const Center(child: CircularProgressIndicator())
          : _sec >= v.length
              ? _vhkiBahce()
              : LayoutBuilder(builder: (context, c) {
              final b = v[_sec];
              final taban = [for (var j = 0; j < _sec; j++) v[j].konular.length].fold<int>(0, (a, b) => a + b);
              final agaclar = [
                for (var i = 0; i < b.konular.length; i++)
                  BahceAgac(b.konular[i].t, b.konular[i].ic, b.konular[i].renk, [for (final t in b.konular[i].terimler) t.t],
                      agacResim.yol('${b.id}_${b.konular[i].id}') ?? 'assets/bahce/agac_${((taban + i) % 17 + 1).toString().padLeft(2, '0')}.png'),
              ];
              return Bahce3B(
                key: ValueKey('${b.id}_$_rev'),
                agaclar: agaclar,
                sahne: 'otlak',
                W: c.maxWidth,
                H: c.maxHeight,
                pad: EdgeInsets.zero,
                onTerim: (i, j) => terimKartiAc(context, b.konular[i], b.konular[i].terimler[j]),
                onOpen: (i) => _liste(context, b.konular[i]),
                onResim: (i) => _resimSec(context, '${b.id}_${b.konular[i].id}', b.konular[i].t),
              );
            }),
    );
  }

  /// VHKİ rehberi bahçesi: her bölüm bir ağaç, ağacın üstünde yalnız alt başlıklar; dokununca o başlığın metni açılır.
  Widget _vhkiBahce() {
    final vh = _vhki!;
    return LayoutBuilder(builder: (context, c) {
      final agaclar = [
        for (var i = 0; i < vh.bolumler.length; i++)
          BahceAgac(vh.bolumler[i].baslik, '', vh.bolumler[i].renk, [for (final g in vh.bolumler[i].gruplar) g.$1],
              agacResim.yol('vhki_${vh.bolumler[i].id}') ?? 'assets/bahce/agac_${((i * 3) % 17 + 1).toString().padLeft(2, '0')}.png'),
      ];
      return Bahce3B(
        key: ValueKey('vhki_$_rev'),
        agaclar: agaclar,
        sahne: 'otlak',
        W: c.maxWidth,
        H: c.maxHeight,
        pad: EdgeInsets.zero,
        onTerim: (i, j) => _vhkiAc(context, vh.bolumler[i], j),
        onOpen: (i) => Navigator.push(context, MaterialPageRoute(settings: RouteSettings(name: 'vhki:${vh.bolumler[i].id}'), builder: (_) => VhkiBolumScreen(bolum: vh.bolumler[i]))),
        onResim: (i) => _resimSec(context, 'vhki_${vh.bolumler[i].id}', vh.bolumler[i].baslik),
      );
    });
  }

  void _vhkiAc(BuildContext context, VhkiBolum b, int j) {
    final g = b.gruplar[j];
    Navigator.push(
      context,
      MaterialPageRoute(
        settings: RouteSettings(name: 'vhki:${b.id}:$j'),
        builder: (_) => VhkiBolumScreen(bolum: VhkiBolum(b.id, g.$1, b.ikon, b.renk, g.$2)),
      ),
    );
  }

  void _liste(BuildContext context, TahtaKonu k) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
          children: [
            Text('${k.ic} ${k.t}', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: k.renk)),
            const SizedBox(height: 6),
            for (final t in k.terimler)
              ListTile(
                dense: true,
                title: Text(t.t, style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(t.anlam),
                onTap: () {
                  Navigator.of(ctx).pop();
                  terimKartiAc(context, k, t);
                },
              ),
          ],
        ),
      ),
    );
  }

  // ağacın resmini telefondan değiştir (ya da aslına döndür)
  Future<void> _resimSec(BuildContext context, String anahtar, String ad) async {
    var zemin = true;
    final var_ = agacResim.yol(anahtar) != null;
    final sonuc = await showModalBottomSheet<String>(
      context: context,
      useRootNavigator: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('$ad ağacının resmi', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Düz zemini sil (şeffaf yap)'),
                subtitle: const Text('Beyaz ya da düz arka planlı resimler için'),
                value: zemin,
                onChanged: (v) => set(() => zemin = v),
              ),
              FilledButton.icon(icon: const Icon(Icons.photo_library), label: const Text('Galeriden seç'), onPressed: () => Navigator.pop(ctx, 'sec')),
              if (var_) ...[
                const SizedBox(height: 8),
                OutlinedButton.icon(icon: const Icon(Icons.restore), label: const Text('Aslına döndür'), onPressed: () => Navigator.pop(ctx, 'sil')),
              ],
            ]),
          ),
        ),
      ),
    );
    if (sonuc == null || !mounted) return;
    if (sonuc == 'sil') {
      await agacResim.sil(anahtar);
      if (mounted) setState(() => _rev++);
      return;
    }
    final f = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (f == null || !mounted) return;
    setState(() => _isliyor = true);
    try {
      final kaynak = await rgbaCoz(await f.readAsBytes());
      final r = await gorselHazirla(kaynak, zemin: zemin && !kaynak.saydamVar, tol: 28, hedefOran: 0.75);
      await agacResim.kaydet(anahtar, r.png);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Resim işlenemedi: $e')));
    }
    if (mounted) setState(() {
      _isliyor = false;
      _rev++;
    });
  }
}
