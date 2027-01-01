import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../app_state.dart';
import '../backup_archive.dart';
import '../store.dart' show KurtarmaAdayi;

String _tarihSaat(DateTime t) {
  String iki(int x) => x.toString().padLeft(2, '0');
  return '${iki(t.day)}.${iki(t.month)}.${t.year} ${iki(t.hour)}:${iki(t.minute)}';
}

/// Açılışta veri dosyası okunamadıysa kurtarma penceresini gösterir (seçim yapılana kadar her açılışta).
Future<void> veriSorunuGoster(BuildContext context) async {
  if (store.veriSorunu == null) return;
  final mesaj = await showDialog<String>(context: context, barrierDismissible: false, builder: (_) => const VeriKurtarmaPenceresi());
  if (mesaj != null && context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(mesaj)));
}

/// Okunamayan veri dosyası: ne yapıldığını söyler, okunabilen otomatik yedekleri sunar.
class VeriKurtarmaPenceresi extends StatefulWidget {
  const VeriKurtarmaPenceresi({super.key});

  @override
  State<VeriKurtarmaPenceresi> createState() => _VeriKurtarmaPenceresiState();
}

class _VeriKurtarmaPenceresiState extends State<VeriKurtarmaPenceresi> {
  // Pencere açıldığındaki durum: geri yükleme sürerken (kayıt bitene kadar) içerik boşalmasın.
  final _sorun = store.veriSorunu;
  bool _mesgul = false;
  String? _hata;

  Future<void> _yukle(KurtarmaAdayi a) async {
    setState(() => _mesgul = true);
    final ok = await store.yedektenKurtar(a.dosya);
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context, 'Veriler ${_tarihSaat(a.zaman)} yedeğinden geri yüklendi.');
    } else {
      setState(() {
        _mesgul = false;
        _hata = 'Bu yedek geri yüklenemedi; verilerine dokunulmadı. Başka bir yedek seç ya da boş verilerle devam et.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = _sorun;
    if (s == null) return const SizedBox.shrink();
    final ad = s.bozukKopya?.split('/').last;
    return AlertDialog(
      title: const Text('Kayıtlı veriler açılamadı'),
      content: SingleChildScrollView(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
          Text(ad != null
              ? 'Çalışma verilerinin kayıtlı olduğu dosya okunamadı. Dosya silinmedi ve üstüne yazılmadı; “$ad” adıyla saklandı.'
              : 'Çalışma verilerinin kayıtlı olduğu dosya okunamadı ve kenara alınamadı. Dosyaya dokunulmadı; korunması için yaptığın değişiklikler şimdilik kaydedilmiyor.'),
          const SizedBox(height: 12),
          if (s.adaylar.isEmpty)
            const Text('Okunabilen bir otomatik yedek bulunamadı. Uygulama boş verilerle açıldı. Daha önce “Yedek al ve paylaş” ile '
                'aldığın bir yedek dosyan varsa Ayarlar › Yedekle / geri yükle bölümünden yükleyebilirsin.')
          else ...[
            const Text('Okunabilen otomatik yedekler (en yenisi üstte):', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            for (final a in s.adaylar.take(5))
              Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Text(_tarihSaat(a.zaman), style: const TextStyle(fontWeight: FontWeight.w700)),
                    Text(a.ozet),
                    Align(
                      alignment: Alignment.centerRight,
                      child: FilledButton(onPressed: _mesgul ? null : () => _yukle(a), child: const Text('Bu yedekten geri yükle')),
                    ),
                  ]),
                ),
              ),
          ],
          if (_hata != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(_hata!, style: const TextStyle(color: Color(0xFFB3261E)))),
        ]),
      ),
      actions: [
        TextButton(
          onPressed: _mesgul
              ? null
              : () {
                  store.bosVerilerleDevam();
                  Navigator.pop(context);
                },
          child: Text(s.adaylar.isEmpty ? 'Tamam' : 'Boş verilerle devam et'),
        ),
      ],
    );
  }
}

/// Notlar, görseller, eklenen maddeler ve kart durumlarını tek bir .zip dosyasına yedekler.
class BackupScreen extends StatefulWidget {
  const BackupScreen({super.key});

  @override
  State<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends State<BackupScreen> {
  bool _busy = false;
  late List<KurtarmaAdayi> _otomatik = store.otomatikYedekler();

  Future<void> _otomatiktenYukle(KurtarmaAdayi a) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Otomatik yedek geri yüklensin mi?'),
        content: Text('Şu anki verilerin ${_tarihSaat(a.zaman)} yedeğindekilerle DEĞİŞTİRİLECEK. Şu anki veri dosyasının bir kopyası saklanır.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Vazgeç')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Geri yükle')),
        ],
      ),
    );
    if (ok != true) return;
    final sonuc = await store.yedektenKurtar(a.dosya);
    if (!mounted) return;
    setState(() => _otomatik = store.otomatikYedekler());
    _msg(sonuc ? 'Yedek geri yüklendi.' : 'Bu yedek geri yüklenemedi; verilerine dokunulmadı.');
  }

  void _msg(String s) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s)));

  Future<void> _export() async {
    setState(() => _busy = true);
    try {
      final arc = Archive();
      final data = utf8.encode(jsonEncode(store.toJson()));
      arc.addFile(ArchiveFile('rehber_veri.json', data.length, data));
      for (final f in store.imgDir.listSync().whereType<File>()) {
        final b = f.readAsBytesSync();
        arc.addFile(ArchiveFile('gorseller/${f.uri.pathSegments.last}', b.length, b));
      }
      final zip = ZipEncoder().encode(arc)!;
      final tmp = await getTemporaryDirectory();
      final d = DateTime.now();
      final out = File('${tmp.path}/rehber-mbsts-yedek-${d.year}${d.month.toString().padLeft(2, '0')}${d.day.toString().padLeft(2, '0')}.zip');
      await out.writeAsBytes(zip);
      await Share.shareXFiles([XFile(out.path)], text: 'Rehber MBSTS yedeği');
    } catch (e) {
      _msg('Yedek alınamadı: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _import() async {
    final XFile? picked = await openFile();
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    if (!mounted) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Yedek geri yüklensin mi?'),
        content: const Text('Şu anki notların, maddelerin ve kart durumların yedektekilerle DEĞİŞTİRİLECEK.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Vazgeç')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Geri yükle')),
        ],
      ),
    );
    if (ok != true) return;
    setState(() => _busy = true);
    Directory? staging;
    final installedImages = <String>[];
    final previousData = store.toJson();
    try {
      // Decode and validate every field and image name before changing live files or records.
      final backup = decodeRehberBackup(bytes);
      final temp = await getTemporaryDirectory();
      staging = Directory('${temp.path}/rehber-yedek-${DateTime.now().microsecondsSinceEpoch}');
      final staged = Directory('${staging.path}/new');
      final originals = Directory('${staging.path}/old');
      await staged.create(recursive: true);
      await originals.create(recursive: true);

      for (final entry in backup.images.entries) {
        await File('${staged.path}/${entry.key}').writeAsBytes(entry.value, flush: true);
      }

      try {
        // Keep a rollback copy of every image that will be overwritten.
        for (final name in backup.images.keys) {
          final destination = store.imageFile(name);
          if (await destination.exists()) {
            await destination.copy('${originals.path}/$name');
          }
          installedImages.add(name);
          await File('${staged.path}/$name').copy(destination.path);
        }
        await store.replaceAll(backup.data);
      } catch (_) {
        // Restore overwritten images (or remove newly-created ones) if the restore fails.
        for (final name in installedImages.reversed) {
          final destination = store.imageFile(name);
          final original = File('${originals.path}/$name');
          try {
            if (await original.exists()) {
              await original.copy(destination.path);
            } else if (await destination.exists()) {
              await destination.delete();
            }
          } catch (_) {}
        }
        try {
          await store.replaceAll(previousData);
        } catch (_) {
          store.restoreInMemorySnapshot(previousData);
        }
        rethrow;
      }
      _msg('Yedek geri yüklendi.');
    } catch (e) {
      _msg('Geri yüklenemedi; mevcut veriler korunmaya çalışıldı: $e');
    } finally {
      if (staging != null && await staging.exists()) {
        try {
          await staging.delete(recursive: true);
        } catch (_) {}
      }
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Yedekle / geri yükle')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Notların ve görsellerin yalnızca bu telefonda durur. Telefon değiştirmeden ya da uygulamayı silmeden önce yedek al: '
            'yedek dosyasını kendine e-postayla gönderebilir veya Google Drive\'a kaydedebilirsin.',
          ),
          const SizedBox(height: 16),
          Text('${store.notes.length} not · ${store.custom.length} madde · ${store.cards.length} kart · ${store.overrides.length} düzenleme'),
          const SizedBox(height: 16),
          if (_busy) const LinearProgressIndicator(),
          const SizedBox(height: 8),
          FilledButton.icon(onPressed: _busy ? null : _export, icon: const Icon(Icons.upload_file), label: const Text('Yedek al ve paylaş')),
          const SizedBox(height: 10),
          OutlinedButton.icon(onPressed: _busy ? null : _import, icon: const Icon(Icons.download), label: const Text('Yedekten geri yükle')),
          const SizedBox(height: 24),
          Text('Otomatik yedekler', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 6),
          const Text('Uygulama her gün ilk açılışta veri dosyasının bir kopyasını bu telefonda saklar (son 7 gün). '
              'Veri dosyası okunamazsa o ana kadarki kopyalar silinmez, burada kalır.'),
          const SizedBox(height: 8),
          if (_otomatik.isEmpty) const Text('Henüz otomatik yedek yok.'),
          for (final a in _otomatik.take(12))
            Card(
              child: ListTile(
                title: Text(_tarihSaat(a.zaman)),
                subtitle: Text(a.ozet),
                trailing: TextButton(onPressed: _busy ? null : () => _otomatiktenYukle(a), child: const Text('Geri yükle')),
              ),
            ),
        ],
      ),
    );
  }
}
