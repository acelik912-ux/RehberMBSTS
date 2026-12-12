# Yerleşen kart görsellerinin önizleme PDF'i (uygulamaya benzer kart ızgarası):
# python3 tool/pdf/resim_yerlesim_onizleme.py /home/claude/out
import asyncio, html as H, json, pathlib, sys
from playwright.async_api import async_playwright
root = pathlib.Path(__file__).resolve().parents[2]
out = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else '/home/claude/out'); out.mkdir(parents=True, exist_ok=True)
D = json.loads((root / 'assets/content/dil.json').read_text(encoding='utf-8'))
G = {g['id']: g for g in D['g']}
e = H.escape
font = (root / 'assets/fonts/AmiriQuran-Regular.ttf').as_uri()
css = '''<style>@font-face{font-family:Amiri;src:url(FONT)}body{font-family:"DejaVu Sans","Noto Color Emoji",sans-serif;margin:0;color:#1e2430;font-size:12px}
.tel{width:470px;margin:0 auto 14px;background:#F7F1E3;padding:10px;border-radius:14px;page-break-inside:avoid}.izg{display:grid;grid-template-columns:1fr 1fr 1fr;gap:7px}
.k{background:#fff;border-radius:14px;padding:6px;text-align:center;box-shadow:0 1px 3px #0002}
.r{aspect-ratio:1;border:1.6px solid #8D6E63;border-radius:12px;background:#FFF8E8;display:flex;flex-direction:column;align-items:center;justify-content:center;font-size:40px;overflow:hidden}
.r img{width:92%;height:92%;object-fit:contain}.r small{font-size:9px;color:#999}
.tr{color:#B3402F;font-weight:900;font-size:14px;margin-top:4px}.ar{font-family:Amiri;font-size:19px;direction:rtl;line-height:1.6}.ao{font-weight:800;font-size:11px}
.dil{font-weight:700;font-size:11px}hr{border:none;border-top:1px solid #ddd;margin:4px 0}h3{margin:4px 0 6px}.not{font-size:12px;line-height:1.5}</style>'''.replace('FONT', font)


def kart(c):
    tr = c['t'].split(' · ')[0]
    if c.get('g'):
        r = f'<div class="r"><img src="{(root / c["g"]).as_uri()}"></div>'
    else:
        r = f'<div class="r">{c["e"]}<small>görsel bekleniyor</small></div>'
    ar = c.get('ar', '').split(' · ')[0]; ao = c.get('ao', '').split(' · ')[0]
    return (f'<div class="k">{r}<div class="tr">{e(tr)}</div>' + (f'<div class="ar">{e(ar)}</div><div class="ao">{e(ao)}</div>' if ar else '') +
            f'<hr><div class="dil">🇧🇦 {e(c["bs"].split(" · ")[0])}</div><div class="dil">🇬🇧 {e(c["en"].split(" · ")[0])}</div></div>')


def tel(gid, n=9, bas=0):
    g = G[gid]
    return f'<div class="tel"><h3>{g.get("ic", "")} {e(g["t"])}</h3><div class="izg">' + ''.join(kart(c) for c in g['c'][bas:bas + n]) + '</div></div>'


tum = [c for g in D['g'] for c in g['c']]
h = '<html><head><meta charset="utf-8">' + css + '</head><body>'
h += ('<h2>🖼️ Dil bölümü – gelen görseller yerleşti (Kart 1–400)</h2><p class="not">'
      f'20 sayfa bölündü, arka planı silindi, kartlara kondu. Uygulamada artık <b>{sum(1 for c in tum if c.get("g"))} / {len(tum)}</b> kartta resim var '
      '(aynı anlamdaki kelime farklı bölümlerde geçince resmi ortak). Aşağıdaki görünüm uygulamadaki kart ızgarasına benzetilerek çizildi. '
      '"görsel bekleniyor" yazanlar yeniden istenecek: <b>8 çıkıyor</b> (giriyor ile aynı çizilmiş), <b>altı</b> ve <b>dokuz</b> (sayı yanlış çizilmiş); '
      '<b>beş</b> ve <b>sekiz</b> için doğru sayıda olan çizimler kullanıldı.</p>')
yeni = '<div style="page-break-before:always"></div>'
h += tel('r-f1') + yeni + tel('c-sayilar', 9, 3) + yeni + tel('r-z1') + yeni + tel('c-yiyecek', 9) + yeni + tel('k1', 6) + tel('a5', 3)
h += '</body></html>'
(out / 'resim_yerlesim.html').write_text(h, encoding='utf-8')


async def main():
    async with async_playwright() as p:
        br = await p.chromium.launch(executable_path='/usr/bin/google-chrome', args=['--no-sandbox', '--allow-file-access-from-files'])
        pg = await br.new_page(); await pg.goto('file://' + str(out / 'resim_yerlesim.html')); await pg.wait_for_timeout(800)
        await pg.pdf(path=str(out / 'Rehber MBSTS Kart gorselleri 1-400.pdf'), format='A4', print_background=True,
                     margin={'top': '9mm', 'bottom': '9mm', 'left': '9mm', 'right': '9mm'})
        await br.close()
asyncio.run(main()); print('ok')
