# Dil → Hikâyeler önizlemesi (uygulamadaki ekranlara benzetilerek): liste, İngilizce okuma, kelime penceresi, Arapça.
# python3 tool/pdf/hikaye_onizleme.py /home/claude/out
import asyncio, html as H, json, pathlib, re, sys
from playwright.async_api import async_playwright

root = pathlib.Path(__file__).resolve().parents[2]
out = pathlib.Path(sys.argv[1]); out.mkdir(parents=True, exist_ok=True)
e = H.escape
HK = json.loads((root / 'assets/content/dil_hikaye.json').read_text(encoding='utf-8'))
font = (root / 'assets/fonts/AmiriQuran-Regular.ttf').as_uri()
img = lambda p: (root / p).as_uri()

css = '''<style>@font-face{font-family:Amiri;src:url(FONT)}body{font-family:"DejaVu Sans","Noto Color Emoji",sans-serif;margin:0;color:#1e2430;font-size:12px}
h2{margin:0 0 6px}.not{font-size:12.5px;line-height:1.5;margin-bottom:10px}.sayfa{page-break-before:always}
.tel{width:380px;min-height:740px;margin:0 auto;background:#FFFBF2;border-radius:22px;border:8px solid #222;overflow:hidden;position:relative}
.bar{padding:12px 14px 6px;font-weight:800;font-size:17px;display:flex;justify-content:space-between}
.ic{padding:0 12px 12px}.izg{display:grid;grid-template-columns:1fr 1fr;gap:8px}
.k{background:#fff;border-radius:12px;box-shadow:0 1px 3px #0002;overflow:hidden}.k .r{height:118px;background:#FFFBF2;display:flex;align-items:center;justify-content:center}
.k .r img{max-height:104px;max-width:90%}.k b{display:block;font-size:12.5px;padding:5px 7px 0}.k small{display:block;color:#666;font-size:10.5px;padding:0 7px 6px}
.kap{height:150px;display:flex;justify-content:center}.kap img{max-height:150px}
.bas{text-align:center;color:#D81B60;font-weight:900;font-size:26px;margin-top:4px}.alt{text-align:center;color:#777;font-size:11px}
.seg{display:flex;border:1px solid #999;border-radius:18px;overflow:hidden;margin:8px 0 4px}.seg span{flex:1;text-align:center;padding:5px 0;font-size:11px}.seg .s{background:#CDE7E3;font-weight:800}
.cm{background:#fff;border-radius:12px;border:1px solid #0001;padding:7px 8px;margin-top:7px}.cm.o{background:#FFF0C2}
.w{font-weight:800;font-size:17px;line-height:1.45}.w span{padding:0 1px;border-radius:4px}.w .sec{background:#CDE7E3}
.ar{font-family:Amiri;font-size:23px;direction:rtl;text-align:right;line-height:1.9}
.th{display:flex;gap:5px;margin:3px 0}.th img{width:34px;height:34px;object-fit:contain;background:#FFFBF2;border:1px solid #0002;border-radius:7px;padding:2px}
.tr{font-style:italic;color:#555;font-size:12.5px}.trb{float:right;color:#0F5C63;font-weight:800;font-size:11px}
.sheet{position:absolute;left:0;right:0;bottom:0;background:#fff;border-radius:18px 18px 0 0;box-shadow:0 -4px 16px #0004;padding:10px 16px 14px}
.sheet .kel{font-size:26px;font-weight:900}.sheet .an{font-size:19px;font-weight:800;color:#0F5C63}.sheet .ac{font-size:12.5px;margin-top:4px}
.sheet .res{width:110px;height:110px;margin:8px auto;border:1.4px solid #8D6E63;border-radius:12px;background:#FFFBF2;display:flex;align-items:center;justify-content:center}.sheet .res img{max-width:96px;max-height:96px}
.parca{display:inline-block;background:#3F7A3A1f;border-radius:9px;padding:0 9px 3px;margin:3px;text-align:center}.parca div{font-family:Amiri;font-size:21px}.parca small{font-weight:700}
.golge{position:absolute;inset:0;background:#0005}</style>'''.replace('FONT', font)

tav = next(h for h in HK if h['id'] == 'tavsan')


def tel(baslik, ic, ek=''):
    return f'<div class="tel"><div class="bar"><span>{e(baslik)}</span><span>🌐 ▶</span></div><div class="ic">{ic}</div>{ek}</div>'


def kelimeler(k, dil, sec=None):
    sinif = 'w ar' if dil == 'ar' else 'w'
    return f'<div class="{sinif}">' + ' '.join(f'<span class="{"sec" if x["w"] == sec else ""}">{e(x["w"])}</span>' for x in k) + '</div>'


def cumle(c, dil, tr=False, sec=None):
    resim = []
    for x in c[dil]['k']:
        if x.get('r') and x['r'] not in resim and re.search(r'/c_(?!sifat|zarf|fiil|edat)[a-z]+\d*_\d+\.', x['r']):
            resim.append(x['r'])
    th = '<div class="th">' + ''.join(f'<img src="{img(r)}">' for r in resim) + '</div>' if resim else ''
    t = f'<div class="tr">🇹🇷 {e(c["tr"])}</div>' if tr else '<div class="trb">TR</div><div style="clear:both"></div>'
    return f'<div class="cm">{kelimeler(c[dil]["k"], dil, sec)}{th}{t}</div>'


liste = '<div class="izg">' + ''.join(
    f'<div class="k"><div class="r"><img src="{img(h["g"])}"></div><b>{e(h["ic"])} {e(h["t"]["tr"])}</b><small>{e(h["t"]["en"])} · {len(h["c"])} cümle</small></div>' for h in HK[:8]) + '</div>'

seg = lambda s: '<div class="seg">' + ''.join(f'<span class="{"s" if i == s else ""}">{t}</span>' for i, t in enumerate(['🇧🇦 Boş.', '🇬🇧 İng.', '🇸🇦 Arap.', 'Üçü'])) + '</div>'
ust = lambda dil, s: f'<div class="kap"><img src="{img(tav["g"])}"></div><div class="bas" style="{"font-family:Amiri" if dil == "ar" else ""}">{e(tav["t"][dil])}</div><div class="alt">{e(tav["t"]["tr"])}</div>{seg(s)}'

en_ic = ust('en', 1) + ''.join(cumle(c, 'en', tr=(i == 1)) for i, c in enumerate(tav['c'][:5]))
k0 = next(x for x in tav['c'][2]['en']['k'] if x['w'] == 'ears')
sheet = (f'<div class="golge"></div><div class="sheet"><div style="display:flex;justify-content:space-between"><span class="kel">🇬🇧 {e(k0["w"])}</span><span>🔊</span></div>'
         f'<div class="an">{e(k0["g"])}</div><div class="ac">{e(k0.get("n", ""))}</div><div class="res"><img src="{img(k0["r"])}"></div>'
         f'<hr><small style="color:#777">Cümlenin Türkçesi</small><div class="tr">{e(tav["c"][2]["tr"])}</div></div>')
en_ic2 = ust('en', 1) + ''.join(cumle(c, 'en', sec=('ears' if i == 2 else None)) for i, c in enumerate(tav['c'][:4]))

ar_ic = ust('ar', 2) + ''.join(cumle(c, 'ar', sec=('وَذَيْلٌ' if i == 2 else None)) for i, c in enumerate(tav['c'][:4]))
k1 = next(x for x in tav['c'][2]['ar']['k'] if x['w'] == 'وَذَيْلٌ')
sheet_ar = (f'<div class="golge"></div><div class="sheet"><div style="display:flex;justify-content:space-between"><span class="kel ar">🇸🇦 {e(k1["w"])}</span><span>🔊</span></div>'
            f'<div class="an">{e(k1["g"])}</div><div style="direction:rtl">' + ''.join(f'<span class="parca"><div>{e(a)}</div><small>{e(b)}</small></span>' for a, b in k1['p']) +
            f'</div><hr><small style="color:#777">Cümlenin Türkçesi</small><div class="tr">{e(tav["c"][2]["tr"])}</div></div>')

uc = ust('en', 3) + ''.join(
    '<div class="cm">' + ''.join(f'<div style="display:flex;gap:4px"><span>{f}</span>{kelimeler(c[d]["k"], d)}</div>' for d, f in (('bs', '🇧🇦'), ('en', '🇬🇧'), ('ar', '🇸🇦'))) + f'<div class="tr">🇹🇷 {e(c["tr"])}</div></div>'
    for c in tav['c'][:3])

htm = '<html><head><meta charset="utf-8">' + css + '</head><body>'
htm += ('<h2>📚 Dil → Hikâyeler</h2><p class="not">12 kısa hikâye: Boşnakça, İngilizce ve Arapça (harekeli), her cümlenin Türkçesiyle. '
        'Her kelimeye dokununca Türkçesi, gerekiyorsa açıklaması ve varsa resmi çıkıyor. Kapaklar şimdilik kart resimlerinden; '
        'Gemini\'den hikâye sahneleri gelince onlarla değişecek. Görünüm uygulamadaki ekrana benzetilerek çizildi.</p>')
htm += tel('Hikâyeler', liste)
htm += '<div class="sayfa"></div><h2>Okuma (İngilizce)</h2><p class="not">Dil düğmeleriyle Boşnakça / İngilizce / Arapça / üçü birden. Resimli kelimeler cümlenin altında küçük resim olarak duruyor. "TR" cümlenin Türkçesini açar; üstteki 🌐 hepsini açar, ▶ hikâyeyi baştan dinletir.</p>' + tel('🐰 Tavşanım', en_ic)
htm += '<div class="sayfa"></div><h2>Kelimeye dokununca</h2><p class="not">Kelime, Türkçesi, kısa açıklama, resmi ve 🔊 dinleme; altta cümlenin Türkçesi.</p>' + tel('🐰 Tavşanım', en_ic2, sheet)
htm += '<div class="sayfa"></div><h2>Arapça: ekler ayrı gösterilir</h2><p class="not">Arapçada kelimeye bitişik ekler (وَ، بِ، الْ، ـي، ـهُ …) parça parça açıklanıyor.</p>' + tel('🐰 Tavşanım', ar_ic, sheet_ar)
htm += '<div class="sayfa"></div><h2>Üçü birden</h2><p class="not">Her cümle üç dilde alt alta ve Türkçesiyle.</p>' + tel('🐰 Tavşanım', uc)
htm += '</body></html>'
(out / 'hikaye.html').write_text(htm, encoding='utf-8')


async def main():
    async with async_playwright() as p:
        br = await p.chromium.launch(executable_path='/usr/bin/google-chrome', args=['--no-sandbox', '--allow-file-access-from-files'])
        pg = await br.new_page(); await pg.goto('file://' + str(out / 'hikaye.html')); await pg.wait_for_timeout(800)
        await pg.pdf(path=str(out / 'Rehber MBSTS Hikayeler.pdf'), format='A4', print_background=True,
                     margin={'top': '10mm', 'bottom': '10mm', 'left': '10mm', 'right': '10mm'})
        await br.close()
asyncio.run(main()); print('ok')
