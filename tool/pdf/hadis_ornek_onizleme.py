# Örnek hadislerle hadis çeşitleri önizleme PDF'i: python3 tool/pdf/hadis_ornek_onizleme.py /home/claude/out
import asyncio, html as H, json, pathlib, sys
from playwright.async_api import async_playwright
root = pathlib.Path(__file__).resolve().parents[2]
out = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else '/home/claude/out'); out.mkdir(parents=True, exist_ok=True)
T = next(t for t in json.loads((root / 'assets/content/tablolar.json').read_text(encoding='utf-8')) if t['id'] == 'hadis-ornekleri')
R = ['#2B4C7E', '#2E7D32', '#B35C00', '#A8402F', '#00796B']
e = H.escape
css = '''<style>body{font-family:"DejaVu Sans","Noto Color Emoji",sans-serif;margin:0;color:#1e2430;font-size:12px}
.tel{width:430px;margin:0 auto}.bar{background:#fff;border-bottom:1px solid #ddd;padding:10px;font-weight:800;font-size:16px}
.bol{color:#fff;font-weight:800;padding:7px 12px;border-radius:8px;margin:14px 0 6px;font-size:14px}
.k{display:flex;border-radius:10px;box-shadow:0 1px 3px #0003;margin:0 0 8px;overflow:hidden;page-break-inside:avoid;background:#fff}
.s{flex:11;padding:9px 8px 9px 10px}.s .h{font-style:italic;font-size:13.5px;line-height:1.4}.s .kay{color:#888;font-size:11px;margin-top:4px}
.r{flex:8;padding:9px}.r b{font-size:13.5px}.r div{font-size:11.5px;line-height:1.35;margin-top:4px}
.gizli{display:flex;align-items:center;justify-content:center;text-align:center;font-weight:700}
.sayfa{page-break-before:always}.alan{background:#A8402F;color:#fff;padding:12px;font-weight:800;font-size:16px}</style>'''
def kart(r, renk, gizli=False):
    sag = f'<div class="r gizli" style="background:{renk}1A;color:{renk}">❔<br>Ne tür?<br>Dokun</div>' if gizli else f'<div class="r" style="background:{renk}1A"><b style="color:{renk}">{e(r["c"][1])}</b><div>{e(r["c"][2])}</div></div>'
    return f'<div class="k"><div class="s"><b style="color:{renk}">{r["n"]}. {r["i"]}</b><div class="h">{e(r["c"][0])}</div><div class="kay">{e(r["c"][3])}</div></div>{sag}</div>'
h = '<html><head><meta charset="utf-8">' + css + '</head><body><div class="tel">'
h += '<h2>📜 Örnek hadislerle hadis çeşitleri</h2><p style="font-size:12.5px;line-height:1.5">Hadis alanının en üstüne eklenen yeni bölüm. Solda örnek hadis, sağda türü ve nedeni; her satırda akılda tutmak için kısa bir ipucu var. Sağ üstteki göz düğmesiyle türler gizlenir, sağdaki kutuya dokununca açılır. Görünümler uygulamaya benzetilerek çizildi.</p>'
h += '<div class="alan">Hadis</div><div class="k" style="margin-top:10px;background:#A8402F14"><div class="s"><b>📜 Örnek Hadislerle Hadis Çeşitleri</b><div style="font-size:11.5px;margin-top:3px">Solda örnek hadis, sağda türü: mütevâtir, garîb, mürsel, munkatı\', mu\'dal, şâz, münker…</div></div></div>'
h += '<p style="font-size:11.5px;color:#777">↑ Hadis alan sayfasının en üstünde görünen kart</p>'
for bi, b in enumerate(T['s']):
    h += f'<div class="bol" style="background:{R[bi % 5]}">{e(b["t"])}</div>' + ''.join(kart(r, R[bi % 5]) for r in b['r'])
h += '<div class="sayfa"><h3>Kendini deneme görünümü (türler gizli)</h3>'
h += f'<div class="bol" style="background:{R[2]}">{e(T["s"][2]["t"])}</div>' + ''.join(kart(r, R[2], gizli=(i != 1)) for i, r in enumerate(T['s'][2]['r']))
h += '<p style="font-size:11.5px;color:#777">2. kart dokunulmuş, açılmış hâli.</p></div></div></body></html>'
(out / 'hadis_ornek.html').write_text(h, encoding='utf-8')
async def main():
    async with async_playwright() as p:
        br = await p.chromium.launch(executable_path='/usr/bin/google-chrome', args=['--no-sandbox'])
        pg = await br.new_page(); await pg.goto('file://' + str(out / 'hadis_ornek.html'))
        await pg.pdf(path=str(out / 'Rehber MBSTS Ornek hadisler onizleme.pdf'), format='A4', print_background=True, margin={'top': '10mm', 'bottom': '10mm', 'left': '9mm', 'right': '9mm'})
        await br.close()
asyncio.run(main()); print('ok')
