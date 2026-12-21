import 'package:flutter/material.dart';

import '../app_state.dart';
import '../content.dart';
import '../plan.dart';
import '../reminder.dart';
import '../tts.dart';
import '../widgets/not_katman.dart';
import '../widgets/read_bar.dart';
import 'area_screen.dart';
import 'backup_screen.dart' show veriSorunuGoster;
import 'baglanti_screen.dart';
import 'bilgi_bahce_screen.dart';
import 'cards_screen.dart';
import 'dil_screen.dart';
import 'gunluk_screen.dart';
import 'kapali_sema_screen.dart';
import 'kaynaklar_screen.dart';
import 'konu_haritasi_screen.dart';
import 'konu_analiz_screen.dart';
import 'notebook_screen.dart';
import 'plan_screen.dart';
import 'quiz_screen.dart';
import 'saray_screen.dart';
import 'search_screen.dart';
import 'settings_screen.dart';
import 'tablolar_screen.dart';
import 'tahta_screen.dart';
import 'vhki_screen.dart';
import 'yanlislar_screen.dart';
import '../widgets/alan_gorseli.dart';

/// Ana ekran sekmeleri. Kimlikler baloncuk notlarının sayfa anahtarında kullanılır ('bugun' eski ana sayfanınkileri taşır).
const _sekmeler = <(String, String, IconData, IconData)>[
  ('bugun', 'Bugün', Icons.today_outlined, Icons.today),
  ('konular', 'Konular', Icons.menu_book_outlined, Icons.menu_book),
  ('sinav', 'Sınav', Icons.quiz_outlined, Icons.quiz),
  ('hafiza', 'Hafıza', Icons.psychology_outlined, Icons.psychology),
  ('dil', 'Dil', Icons.translate_outlined, Icons.translate),
];

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _sekme = 'bugun';

  @override
  void initState() {
    super.initState();
    notRegistry.setHomeTab(_sekme);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) veriSorunuGoster(context); // veri dosyası açılışta okunamadıysa
    });
  }

  void _sec(String id) {
    setState(() => _sekme = id);
    notRegistry.setHomeTab(id);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final liste = [for (final s in _sekmeler) if (s.$1 != 'dil' || !store.dilGizli) s];
        var i = liste.indexWhere((s) => s.$1 == _sekme);
        if (i < 0) {
          i = 0;
          _sekme = liste.first.$1;
          WidgetsBinding.instance.addPostFrameCallback((_) => notRegistry.setHomeTab(_sekme));
        }
        final body = switch (_sekme) {
          'konular' => const _KonularSekme(),
          'sinav' => const TestMerkezi(),
          'hafiza' => const _HafizaSekme(),
          'dil' => const DilScreen(),
          _ => _BugunSekme(onSekme: _sec),
        };
        return Readable(
          label: _sekme == 'sinav' ? 'yanlış yaptığım sorular (cevaplı)' : (store.dueCards().any(entryExists) ? 'bugünün tekrar kartları' : 'rastgele 10 madde'),
          items: () => _sekme == 'sinav'
              ? [for (final q in content.questions.where(store.isWrongBefore)) questionItem(q, withAnswer: true)]
              : (store.dueCards().where(entryExists).isNotEmpty ? store.dueCards().where(entryExists).toList() : (store.allEntries(content).map((e) => e.id).toList()..shuffle()).take(10).toList())
                  .map(entryItem)
                  .whereType<ReadItem>()
                  .toList(),
          child: Scaffold(
            // Dil sekmesi kendi başlık çubuğunu getirir.
            appBar: _sekme == 'dil'
                ? null
                : AppBar(
                    title: Text(_sekme == 'bugun' ? 'Rehber MBSTS' : liste[i].$2, style: const TextStyle(fontWeight: FontWeight.w800)),
                    actions: [
                      IconButton(
                        tooltip: 'Ayarlar ve yedek',
                        icon: const Icon(Icons.settings),
                        onPressed: () => Navigator.push(context, MaterialPageRoute(settings: const RouteSettings(name: 'ayarlar'), builder: (_) => const SettingsScreen())),
                      ),
                    ],
                  ),
            body: body,
            bottomNavigationBar: NavigationBar(
              selectedIndex: i,
              height: 64,
              labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
              onDestinationSelected: (k) => _sec(liste[k].$1),
              destinations: [
                for (final s in liste)
                  NavigationDestination(
                    icon: _rozet(s.$1, Icon(s.$3)),
                    selectedIcon: _rozet(s.$1, Icon(s.$4)),
                    label: s.$2,
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Bugün sekmesinde bekleyen tekrar kartı sayısı.
  Widget _rozet(String id, Widget ikon) {
    final n = id == 'bugun' ? store.dueCards().where(entryExists).length : 0;
    return Badge(isLabelVisible: n > 0, label: Text('$n'), child: ikon);
  }
}

// ---------------------------------------------------------------- Bugün

class _BugunSekme extends StatelessWidget {
  final void Function(String) onSekme;
  const _BugunSekme({required this.onSekme});

  @override
  Widget build(BuildContext context) {
    final due = store.dueCards().where(entryExists).length;
    final tt = Theme.of(context).textTheme;
    return ListView(
      key: const PageStorageKey('sekme-bugun'),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
      children: [
        const GunlukRotaKarti(),
        if (store.bubbles.isEmpty)
          const Padding(
            padding: EdgeInsets.only(bottom: 10),
            child: Text('💬 Ekranın herhangi bir yerine basılı tut: yazılı veya resimli baloncuk not ekle.', style: TextStyle(fontSize: 12.5, color: Colors.black54)),
          ),
        const _AramaKutusu(),
        const SizedBox(height: 10),
        _Countdown(days: daysToExam()),
        const SizedBox(height: 14),
        Text('Bugün sırayla', style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 2),
        const Text('Yukarıdan aşağı yap: haftanın konuları ve sınavı, sonra tekrar kartları, sonra yanlışlar.', style: TextStyle(fontSize: 12.5, color: Colors.black54)),
        const SizedBox(height: 8),
        const _Adim(no: 1, baslik: 'Bu haftanın planı'),
        FutureBuilder<List<PlanHafta>>(
          future: PlanHafta.yukle(),
          builder: (context, snap) {
            if (!snap.hasData) return const Padding(padding: EdgeInsets.all(12), child: LinearProgressIndicator());
            final bu = PlanHafta.buHafta(snap.data!);
            return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (bu != null) HaftaKart(key: ValueKey('bugun-${bu.no}'), h: bu, acik: true, vurgu: true),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () => Navigator.push(context, MaterialPageRoute(settings: const RouteSettings(name: 'plan'), builder: (_) => const PlanScreen())),
                  icon: const Icon(Icons.calendar_month, size: 18),
                  label: Text('Bütün plan (${snap.data!.length} hafta)'),
                ),
              ),
            ]);
          },
        ),
        const _Adim(no: 2, baslik: 'Tekrar kartları'),
        _Kapi(
          ikon: Icons.style,
          renk: const Color(0xFFB9862F),
          baslik: due == 0 ? 'Bugün bekleyen kart yok' : '$due kart bekliyor',
          alt: due == 0 ? 'Yarın yine bak · toplam ${store.cards.length} kart' : 'Bildiğin kart seyrekleşir, bilemediğin yarın yine gelir',
          rozet: due,
          onTap: () => Navigator.push(context, MaterialPageRoute(settings: const RouteSettings(name: 'kartlar'), builder: (_) => const CardsScreen())),
        ),
        const SizedBox(height: 8),
        const _Adim(no: 3, baslik: 'Yanlışlar'),
        FutureBuilder<List<Yanlis>>(
          future: tumYanlislar(),
          builder: (context, snap) {
            final n = snap.data?.length;
            return _Kapi(
              ikon: Icons.replay,
              renk: const Color(0xFFA8402F),
              baslik: n == null ? 'Yanlışlarım' : (n == 0 ? 'Yanlışın yok' : '$n yanlış soru'),
              alt: 'Test, deneme ve ÖSYM tarzı sınavların yanlışları bir arada · yeniden çöz',
              rozet: n ?? 0,
              onTap: () => Navigator.push(context, MaterialPageRoute(settings: const RouteSettings(name: 'yanlislar'), builder: (_) => const YanlislarScreen())),
            );
          },
        ),
        if (store.history.any(entryExists)) ...[
          const SizedBox(height: 16),
          Text('Son baktıkların', style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final id in store.history.take(12))
              if (entryExists(id)) ActionChip(label: Text(store.resolve(content, id)!.title), onPressed: () => openEntry(context, id)),
          ]),
        ],
        const SizedBox(height: 16),
        Wrap(alignment: WrapAlignment.center, spacing: 4, children: [
          TextButton(onPressed: () => onSekme('konular'), child: const Text('Konulara git')),
          TextButton(onPressed: () => onSekme('sinav'), child: const Text('Sınav çöz')),
          TextButton(onPressed: () => onSekme('hafiza'), child: const Text('Hafıza araçları')),
        ]),
        const SizedBox(height: 8),
        const Text(
          'Sınav: 4 Nisan 2027 · Başvuru: 9–17 Şubat 2027\n60 soru · 90 dakika · yanlış doğruyu götürmez',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12, color: Colors.grey),
        ),
      ],
    );
  }
}

class _Adim extends StatelessWidget {
  final int no;
  final String baslik;
  const _Adim({required this.no, required this.baslik});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 6, bottom: 6),
        child: Row(children: [
          CircleAvatar(radius: 11, backgroundColor: const Color(0xFF0F5C63), child: Text('$no', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800))),
          const SizedBox(width: 8),
          Text(baslik, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
        ]),
      );
}

// ---------------------------------------------------------------- Konular

class _KonularSekme extends StatelessWidget {
  const _KonularSekme();

  @override
  Widget build(BuildContext context) {
    final all = store.allEntries(content);
    final tt = Theme.of(context).textTheme;
    void ac(String ad, Widget w) => Navigator.push(context, MaterialPageRoute(settings: RouteSettings(name: ad), builder: (_) => w));
    return ListView(
      key: const PageStorageKey('sekme-konular'),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
      children: [
        const _AramaKutusu(),
        const SizedBox(height: 14),
        _Kapi(
          ikon: Icons.account_tree,
          renk: const Color(0xFF0F5C63),
          baslik: 'Konu haritası',
          alt: '66 alt konu, öğrenme sırası ve bağları; her konunun sınav soruları ve konu testi',
          onTap: () => ac('konu-haritasi', const KonuHaritasiScreen()),
        ),
        _Kapi(
          ikon: Icons.insights_outlined,
          renk: const Color(0xFF2B6D56),
          baslik: 'Konu başarı analizi',
          alt: 'Güçlü ve eksik konularını gör; hangi konuyu önce çalışacağını belirle',
          onTap: () => ac('konu-analiz', const KonuAnalizScreen()),
        ),
        const SizedBox(height: 8),
        Text('Alanlar', style: tt.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 2),
        const Text('Her alanda konu maddeleri; maddenin içinden ilgili tablo, bağlantı ve sorulara geçilir.', style: TextStyle(fontSize: 12.5, color: Colors.black54)),
        const SizedBox(height: 8),
        for (final a in areas) _AreaTile(area: a, entries: all.where((e) => e.area == a.id).toList()),
        const SizedBox(height: 16),
        Text('Toplu bakış', style: tt.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 2),
        const Text('Aynı bilgileri başka açılardan gör.', style: TextStyle(fontSize: 12.5, color: Colors.black54)),
        const SizedBox(height: 8),
        _Kapi(
          ikon: Icons.table_chart,
          renk: const Color(0xFF00695C),
          baslik: 'Tablolar',
          alt: 'Konu–cevap tabloları: bizim 9 tablo + 13 DKAB tablosu, yakınlaştırılabilir',
          onTap: () => ac('tablolar', const TablolarScreen()),
        ),
        _Kapi(
          ikon: Icons.hub,
          renk: const Color(0xFF37474F),
          baslik: 'Bağlantı haritası',
          alt: 'Bir kişi, eser, mezhep ya da kavramın geçtiği her yer tek sayfada',
          onTap: () => ac('baglantilar', const BaglantilarScreen()),
        ),
        _Kapi(
          ikon: Icons.library_books,
          renk: const Color(0xFF6D4C41),
          baslik: 'Kaynak eserler',
          alt: 'Sınav kaynak kitapları: neye odaklanmalı, ilgili konular',
          onTap: () => ac('kaynaklar', const KaynaklarScreen()),
        ),
        const SizedBox(height: 16),
        Text('Diğer sınav', style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        _Kapi(
          ikon: Icons.assignment_ind,
          renk: const Color(0xFF8E3B46),
          baslik: 'VHKİ rehberi',
          alt: 'Veri hazırlama memurluğu: şartlar, müfredat, dilekçe, resmî yazışma',
          onTap: () => ac('vhki', const VhkiScreen()),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------- Hafıza

class _HafizaSekme extends StatelessWidget {
  const _HafizaSekme();

  @override
  Widget build(BuildContext context) {
    final due = store.dueCards().where(entryExists).length;
    void ac(String ad, Widget w) => Navigator.push(context, MaterialPageRoute(settings: RouteSettings(name: ad), builder: (_) => w));
    return ListView(
      key: const PageStorageKey('sekme-hafiza'),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        const Text('Okuduğunu akılda tutmak için araçlar. Hangisi ne işe yarar, altında yazıyor.', style: TextStyle(fontSize: 13.5, height: 1.4)),
        const SizedBox(height: 10),
        _Kapi(
          ikon: Icons.style,
          renk: const Color(0xFFB9862F),
          baslik: 'Tekrar kartları',
          alt: due == 0 ? 'Aralıklı tekrar · ${store.cards.length} kart, bugün bekleyen yok' : 'Aralıklı tekrar · $due kart bekliyor',
          rozet: due,
          onTap: () => ac('kartlar', const CardsScreen()),
        ),
        _Kapi(
          ikon: Icons.visibility_off,
          renk: const Color(0xFF7A4E9A),
          baslik: 'Kapalı şema',
          alt: 'Şemadaki terimi kapat, hatırlamaya çalış, aç ve kontrol et',
          onTap: () => ac('sema-liste', const KapaliSemaListScreen()),
        ),
        _Kapi(
          ikon: Icons.mosque,
          renk: const Color(0xFF2B4C7E),
          baslik: 'Cami sarayı',
          alt: '10 duraklı hafıza sarayı: her durakta bir konu, hep aynı rota',
          onTap: () => ac('saray', const SarayScreen()),
        ),
        _Kapi(
          ikon: Icons.dashboard_customize,
          renk: const Color(0xFF2E7D32),
          baslik: 'Beyaz tahta',
          alt: 'Fıkıh ve hadis tek bakışta · terime dokun, örneği gör',
          onTap: () => ac('tahta', const TahtaScreen()),
        ),
        _Kapi(
          ikon: Icons.park,
          renk: const Color(0xFF3D7A3A),
          baslik: 'Bilgi bahçesi (3B)',
          alt: 'Bahçede yürü: her konu bir ağaç, terimler ağacın üstünde',
          onTap: () => ac('bahce', const BilgiBahceScreen()),
        ),
        _Kapi(
          ikon: Icons.edit_note,
          renk: const Color(0xFF0F5C63),
          baslik: 'Defterim',
          alt: '${store.notes.length} not · kendi notların ve resimlerin',
          onTap: () => ac('defter', const NotebookScreen()),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------- ortak parçalar

class _AramaKutusu extends StatelessWidget {
  const _AramaKutusu();

  @override
  Widget build(BuildContext context) => InkWell(
        borderRadius: BorderRadius.circular(28),
        onTap: () => Navigator.push(context, MaterialPageRoute(settings: const RouteSettings(name: 'ara'), builder: (_) => const SearchScreen())),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          decoration: BoxDecoration(color: Theme.of(context).colorScheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(28)),
          child: const Row(children: [Icon(Icons.search), SizedBox(width: 10), Text('Terim ara: mihne, mürsel, istihsan…')]),
        ),
      );
}

/// Bir bölüme giden satır: renkli simge, ad ve ne işe yaradığı.
class _Kapi extends StatelessWidget {
  final IconData ikon;
  final Color renk;
  final String baslik, alt;
  final int rozet;
  final VoidCallback onTap;
  const _Kapi({required this.ikon, required this.renk, required this.baslik, required this.alt, required this.onTap, this.rozet = 0});

  @override
  Widget build(BuildContext context) => Card(
        margin: const EdgeInsets.only(bottom: 8),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
          leading: Badge(
            isLabelVisible: rozet > 0,
            label: Text('$rozet'),
            child: CircleAvatar(backgroundColor: renk, child: Icon(ikon, color: Colors.white, size: 22)),
          ),
          title: Text(baslik, style: const TextStyle(fontWeight: FontWeight.w800)),
          subtitle: Text(alt, style: const TextStyle(fontSize: 12.5)),
          trailing: const Icon(Icons.chevron_right),
          onTap: onTap,
        ),
      );
}

class _AreaTile extends StatelessWidget {
  final Area area;
  final List<Entry> entries;
  const _AreaTile({required this.area, required this.entries});

  @override
  Widget build(BuildContext context) {
    final read = entries.where((e) => store.read.contains(e.id)).length;
    final p = entries.isEmpty ? 0.0 : read / entries.length;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.push(context, MaterialPageRoute(settings: RouteSettings(name: 'alan:${area.id}'), builder: (_) => AreaScreen(area: area))),
        child: Row(children: [
          Container(width: 8, height: 80, color: area.color),
          const SizedBox(width: 8),
          AlanGorseli(area: area, size: 64),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(area.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              const SizedBox(height: 2),
              Text('${area.questions} soru · ${entries.length} madde · $read okundu', style: const TextStyle(fontSize: 12)),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(value: p, minHeight: 5, color: area.color, backgroundColor: area.color.withValues(alpha: 0.12)),
              ),
            ]),
          ),
          const Icon(Icons.chevron_right),
          const SizedBox(width: 6),
        ]),
      ),
    );
  }
}

class _Countdown extends StatelessWidget {
  final int days;
  const _Countdown({required this.days});

  @override
  Widget build(BuildContext context) {
    final last = store.denemeler.isEmpty ? null : store.denemeler.first;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(color: const Color(0xFF2E5A93).withValues(alpha: 0.12), borderRadius: BorderRadius.circular(14)),
      child: Row(children: [
        const Icon(Icons.event, color: Color(0xFF2E5A93)),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            days > 0 ? 'Sınava $days gün kaldı' : (days == 0 ? 'Sınav bugün, başarılar!' : 'Sınav tamamlandı'),
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
        ),
        if (last != null) Flexible(child: Text('Son deneme: ${last.right}/${last.total}', textAlign: TextAlign.right, style: const TextStyle(fontWeight: FontWeight.w600))),
      ]),
    );
  }
}
