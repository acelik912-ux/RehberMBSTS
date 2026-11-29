import 'package:flutter/material.dart';

import 'bilgi_bahce3d.dart';
import 'tahta_screen.dart';

/// Bilgi bahçesi: her konu bir ağaç. Yürü, ağacın önünde dur, terimlere dokun.
class BilgiBahceScreen extends StatefulWidget {
  const BilgiBahceScreen({super.key});

  @override
  State<BilgiBahceScreen> createState() => _BilgiBahceScreenState();
}

class _BilgiBahceScreenState extends State<BilgiBahceScreen> {
  List<TahtaVeri>? _veri;
  int _sec = 0;

  @override
  void initState() {
    super.initState();
    TahtaVeri.load().then((v) {
      if (mounted) setState(() => _veri = v);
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
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: SegmentedButton<int>(
                showSelectedIcon: false,
                segments: [for (var i = 0; i < v.length; i++) ButtonSegment(value: i, label: Text(v[i].t))],
                selected: {_sec},
                onSelectionChanged: (s) => setState(() => _sec = s.first),
              ),
            ),
        ],
      ),
      body: v == null
          ? const Center(child: CircularProgressIndicator())
          : LayoutBuilder(builder: (context, c) {
              final b = v[_sec];
              final agaclar = [for (final k in b.konular) BahceAgac(k.t, k.ic, k.renk, [for (final t in k.terimler) t.t])];
              return Bahce3B(
                key: ValueKey(b.id),
                agaclar: agaclar,
                sahne: 'otlak',
                W: c.maxWidth,
                H: c.maxHeight,
                pad: EdgeInsets.zero,
                onTerim: (i, j) => terimKartiAc(context, b.konular[i], b.konular[i].terimler[j]),
                onOpen: (i) => _liste(context, b.konular[i]),
              );
            }),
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
}
