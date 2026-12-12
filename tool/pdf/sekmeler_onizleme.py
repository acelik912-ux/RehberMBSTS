# Yeni ana ekran (5 sekme) ve tek Yanlışlarım ekranının önizleme PDF'i.
# python3 tool/pdf/sekmeler_onizleme.py /home/claude/out
import asyncio, html as H, json, pathlib, sys
from playwright.async_api import async_playwright

root = pathlib.Path(__file__).resolve().parents[2]
out = pathlib.Path(sys.argv[1]); out.mkdir(parents=True, exist_ok=True)
e = H.escape
allent = {}
for f in ['fikih', 'hadis', 'kelam', 'kuran']:
    for x in json.loads((root / f'assets/content/{f}.json').read_text(encoding='utf-8')):
        allent[x['id']] = x
plan = json.loads((root / 'assets/content/plan.json').read_text(encoding='utf-8'))
h1 = plan[0]
ALAN = [('Hadis', '#B9862F', '📖'), ('Fıkıh ve İlmihal', '#A8402F', '⚖️'), ('Akaid ve Kelam', '#3F7A3A', '💡'), ("Kur'an Bilgisi", '#2E5A93', '📘'),
        ('Tefsir', '#6A4C93', '📗'), ('Siyer ve İslam Tarihi', '#0F5C63', '📜'), ('Mezhepler Tarihi', '#7A5A3A', '🌳'), ('Dinler Tarihi', '#5B6775', '🌍')]

css = '''<style>body{font-family:"DejaVu Sans","Noto Color Emoji",sans-serif;margin:0;color:#1e2430;font-size:12px}
h2{margin:0 0 6px}.not{font-size:12.5px;line-height:1.5;margin-bottom:10px}
.tel{width:380px;height:760px;margin:0 auto;background:#F7F5F0;border-radius:22px;border:8px solid #222;position:relative;overflow:hidden;page-break-inside:avoid}
.bar{background:#F7F5F0;padding:14px 14px 8px;font-weight:800;font-size:18px;display:flex;justify-content:space-between}
.ic{padding:0 12px 80px;height:600px;overflow:hidden}
.nav{position:absolute;left:0;right:0;bottom:0;height:64px;background:#E8EFEE;display:flex;justify-content:space-around;align-items:center}
.nav div{text-align:center;font-size:11px;color:#444}.nav .s span{background:#B8DBD6;border-radius:14px;padding:2px 14px}
.nav span{display:inline-block;font-size:18px}
.ara{background:#E3E6E5;border-radius:24px;padding:10px 14px;margin:2px 0 8px;color:#333}
.say{background:#2E5A931F;border-radius:12px;padding:8px 12px;font-weight:800;margin-bottom:8px}
.adim{display:flex;align-items:center;gap:6px;font-weight:800;font-size:13.5px;margin:8px 0 5px}.adim b{background:#0F5C63;color:#fff;border-radius:50%;width:20px;height:20px;display:inline-flex;align-items:center;justify-content:center;font-size:11px}
.kart{background:#fff;border-radius:12px;padding:8px 10px;margin-bottom:6px;box-shadow:0 1px 2px #0002}
.hafta{border:1.6px solid #B9862F}.kutu{font-size:11.5px;margin:3px 0}.cip{display:inline-block;border:1px solid #bbb;border-radius:8px;padding:2px 7px;margin:2px;font-size:10.5px}
.kapi{display:flex;align-items:center;gap:10px;background:#fff;border-radius:12px;padding:9px 10px;margin-bottom:6px;box-shadow:0 1px 2px #0002}
.kapi .y{width:36px;height:36px;border-radius:50%;display:flex;align-items:center;justify-content:center;color:#fff;font-size:17px;flex:none;position:relative}
.kapi .r{position:absolute;top:-4px;right:-6px;background:#B3261E;color:#fff;border-radius:9px;font-size:9.5px;padding:0 5px}
.kapi b{display:block;font-size:13px}.kapi small{color:#555;font-size:10.5px}
.alan{display:flex;align-items:center;gap:8px;background:#fff;border-radius:12px;margin-bottom:6px;overflow:hidden;box-shadow:0 1px 2px #0002}
.alan .c{width:7px;align-self:stretch}.alan b{font-size:13px}.alan small{font-size:10px;color:#555}
.sb{font-weight:800;font-size:15px;margin:10px 0 2px}.gri{color:#666;font-size:10.5px;margin-bottom:5px}
.renk{color:#fff;border-radius:12px;padding:9px 10px;margin-bottom:6px}.renk b{display:block;font-size:13px}.renk small{font-size:10.5px;opacity:.85}
.yanlis{background:#fff;border-radius:12px;padding:8px 10px;margin-bottom:6px;box-shadow:0 1px 2px #0002;font-size:11.5px}
.ch{display:inline-block;border:1px solid #999;border-radius:8px;padding:3px 8px;margin:2px;font-size:11px}.ch.s{background:#CDE7E3}
.btn{display:inline-block;background:#0F5C63;color:#fff;border-radius:18px;padding:6px 14px;margin:6px 0;font-size:12px}
.sayfa{page-break-before:always}</style>'''


def tel(baslik, icerik, secili):
    nav = ''.join(f'<div class="{"s" if k == secili else ""}"><span>{i}</span><br>{t}</div>' for k, (t, i) in enumerate(
        [('Bugün', '📅'), ('Konular', '📚'), ('Sınav', '📝'), ('Hafıza', '🧠'), ('Dil', '🔤')]))
    return f'<div class="tel"><div class="bar"><span>{e(baslik)}</span><span>⚙️</span></div><div class="ic">{icerik}</div><div class="nav">{nav}</div></div>'


def kapi(ik, renk, b, s, rozet=''):
    r = f'<span class="r">{rozet}</span>' if rozet else ''
    return f'<div class="kapi"><div class="y" style="background:{renk}">{ik}{r}</div><div style="flex:1"><b>{e(b)}</b><small>{e(s)}</small></div><span>›</span></div>'


bugun = ('<div class="ara">🔍 Terim ara: mihne, mürsel, istihsan…</div><div class="say">📅 Sınava 113 gün kaldı</div>'
         '<div class="sb">Bugün sırayla</div><div class="gri">Yukarıdan aşağı yap: haftanın konuları ve sınavı, sonra tekrar kartları, sonra yanlışlar.</div>'
         '<div class="adim"><b>1</b>Bu haftanın planı</div>'
         f'<div class="kart hafta"><b>1 · {e(h1["t"])}</b><br><small>7 Ara – 13 Ara · görev 1/4 · sınav 0/6</small>'
         + ''.join(f'<div class="kutu">{"☑" if i == 0 else "☐"} {e(g)}</div>' for i, g in enumerate(h1['g'][:3]))
         + '<div class="kutu"><b style="color:#B9862F">Bu haftanın sınavları</b></div>' + ''.join(f'<span class="cip">📝 Sınav {n}</span>' for n in h1['s'])
         + '<div class="kutu"><b style="color:#B9862F">Okunacak konular</b></div>' + ''.join(f'<span class="cip">{e(allent[x]["t"])}</span>' for x in h1['e'][:6])
         + '</div><div style="text-align:right;color:#0F5C63;font-size:11.5px">📆 Bütün plan (17 hafta)</div>'
         '<div class="adim"><b>2</b>Tekrar kartları</div>' + kapi('🗂️', '#B9862F', '12 kart bekliyor', 'Bildiğin kart seyrekleşir, bilemediğin yarın yine gelir', '12')
         + '<div class="adim"><b>3</b>Yanlışlar</div>' + kapi('↻', '#A8402F', '23 yanlış soru', 'Test, deneme ve ÖSYM tarzı sınavların yanlışları bir arada · yeniden çöz', '23'))

konular = ('<div class="ara">🔍 Terim ara: mihne, mürsel, istihsan…</div><div class="sb">Alanlar</div><div class="gri">Her alanda konu maddeleri; maddenin içinden ilgili tablo, bağlantı ve sorulara geçilir.</div>'
           + ''.join(f'<div class="alan"><div class="c" style="background:{c}"></div><span style="font-size:18px">{i}</span><div style="padding:7px 0"><b>{e(a)}</b><br><small>madde · okundu</small></div></div>' for a, c, i in ALAN[:6])
           + '<div class="sb">Toplu bakış</div><div class="gri">Aynı bilgileri başka açılardan gör.</div>'
           + kapi('▦', '#00695C', 'Tablolar', 'Konu–cevap tabloları: bizim 9 tablo + 13 DKAB tablosu')
           + kapi('⬡', '#37474F', 'Bağlantı haritası', 'Bir kişi, eser, mezhep ya da kavramın geçtiği her yer'))

sinav = ('<div class="renk" style="background:#2B4C7E"><b>📝 ÖSYM tarzı sınavlar · 100 sınav</b><small>60 soru, şıka dokununca doğru/yanlış ve açıklama hemen görünür</small></div>'
         '<div class="renk" style="background:#2E5A93"><b>⏱️ Deneme sınavı · 60 soru / 90 dk</b><small>Süreli, gerçek dağılım: Fıkıh 20, Kur\'an 7, Tefsir 7…</small></div>'
         '<div class="renk" style="background:#A8402F"><b>🔀 Karışık test (15 soru)</b><small>Bütün alanlardan rastgele, kısa</small></div>'
         '<div class="kart"><b>↻ Yanlışlarım</b><br><small>23 soru · test, deneme ve ÖSYM tarzı sınavlar bir arada</small></div>'
         '<div class="sb" style="font-size:13px">Alana göre test</div>'
         + ''.join(f'<div class="alan" style="padding:6px 8px"><span style="font-size:16px">{i}</span><b>{e(a)}</b></div>' for a, c, i in ALAN[:4])
         + '<div class="gri" style="margin-top:6px">Yanlış yaptığın ya da boş bıraktığın her soru Yanlışlarım\'a düşer; konusu belli olanların konusu tekrar kartlarına da girer.</div>')

hafiza = ('<div class="gri" style="font-size:12px">Okuduğunu akılda tutmak için araçlar. Hangisi ne işe yarar, altında yazıyor.</div>'
          + kapi('🗂️', '#B9862F', 'Tekrar kartları', 'Aralıklı tekrar · 12 kart bekliyor', '12')
          + kapi('🙈', '#7A4E9A', 'Kapalı şema', 'Şemadaki terimi kapat, hatırlamaya çalış, aç ve kontrol et')
          + kapi('🕌', '#2B4C7E', 'Cami sarayı', '10 duraklı hafıza sarayı: her durakta bir konu, hep aynı rota')
          + kapi('🧩', '#2E7D32', 'Beyaz tahta', 'Fıkıh ve hadis tek bakışta · terime dokun, örneği gör')
          + kapi('🌳', '#3D7A3A', 'Bilgi bahçesi (3B)', 'Bahçede yürü: her konu bir ağaç, terimler ağacın üstünde')
          + kapi('📝', '#0F5C63', 'Defterim', 'Kendi notların ve resimlerin'))

q = json.loads((root / 'assets/content/sinav_001.json').read_text(encoding='utf-8'))[0]
yanlis = ('<div style="font-size:12px;line-height:1.4">Testte, denemede ve ÖSYM tarzı sınavlarda yanlış yaptığın ya da boş bıraktığın sorular. Yeniden çözüp doğru bilince listeden çıkar.</div>'
          '<span class="ch s">Hepsi · 23</span><span class="ch">Test ve deneme · 9</span><span class="ch">ÖSYM tarzı · 14</span><br><span class="btn">↻ Yeniden çöz (20 soru)</span>'
          f'<div class="yanlis"><span style="color:#A8402F;font-weight:700">⚖️ Fıkıh ve İlmihal · Sınav 1 · 1. soru</span><br><b>{e(q["q"])}</b><br>'
          f'<span style="color:#C62828">Senin cevabın: B) {e(q["s"][1])}</span><br><span style="color:#2E7D32;font-weight:700">Doğru: E) {e(q["s"][q["c"]])}</span>'
          f'<br><small>{e(q["x"])}</small><br><span style="float:right;color:#0F5C63">✓ Öğrendim, çıkar</span><div style="clear:both"></div></div>')

htm = '<html><head><meta charset="utf-8">' + css + '</head><body>'
htm += ('<h2>Ana ekran 5 sekmeye bölündü</h2><p class="not">Eskiden 16 düğme alt alta duruyordu. Şimdi alttaki çubukta 5 sekme var: '
        '<b>Bugün · Konular · Sınav · Hafıza · Dil</b>. Hiçbir bölüm silinmedi, yalnızca yerleri değişti. Notların, kartların ve işaretlerin aynen duruyor. '
        'Ana sayfaya koyduğun baloncuk notları <b>Bugün</b> sekmesinde kaldı. Dil sekmesini Ayarlar\'dan gizleyebilirsin. Sayılar örnektir.</p>')
htm += tel('Rehber MBSTS', bugun, 0)
htm += '<div class="sayfa"></div><h2>Konular</h2><p class="not">Alanlar ve toplu bakış (Tablolar, Bağlantı haritası, Kaynak eserler) aynı sekmede. VHKİ rehberi en altta.</p>' + tel('Konular', konular, 1)
htm += '<div class="sayfa"></div><h2>Sınav</h2><p class="not">Bütün testler tek yerde. "Test" ve "ÖSYM tarzı sınavlar" artık ayrı düğmeler değil.</p>' + tel('Sınav', sinav, 2)
htm += '<div class="sayfa"></div><h2>Hafıza</h2><p class="not">Hafıza araçları bir arada, her birinin altında ne işe yaradığı yazıyor.</p>' + tel('Hafıza', hafiza, 3)
htm += ('<div class="sayfa"></div><h2>Tek Yanlışlarım</h2><p class="not">ÖSYM tarzı sınavlardaki yanlışlar ve boş bıraktıkların artık kaybolmuyor, buraya düşüyor. '
        'Yeniden çözüp doğru bilince listeden çıkıyor. Konu testinde yanlış yaptığın sorunun konusu tekrar kartlarına kendiliğinden giriyor. '
        'ÖSYM sorularının altında da o soruda geçen kişi ve kavramlar görünüyor; dokununca bağlantı haritası açılıyor.</p>')
htm += tel('Yanlışlarım', yanlis, 2).replace('<span>⚙️</span>', '<span></span>')
htm += '</body></html>'
(out / 'sekmeler.html').write_text(htm, encoding='utf-8')


async def main():
    async with async_playwright() as p:
        br = await p.chromium.launch(executable_path='/usr/bin/google-chrome', args=['--no-sandbox'])
        pg = await br.new_page(); await pg.goto('file://' + str(out / 'sekmeler.html')); await pg.wait_for_timeout(500)
        await pg.pdf(path=str(out / 'Rehber MBSTS Yeni ana ekran.pdf'), format='A4', print_background=True,
                     margin={'top': '10mm', 'bottom': '10mm', 'left': '10mm', 'right': '10mm'})
        await br.close()
asyncio.run(main()); print('ok')
