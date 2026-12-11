# Resimli kelime kartları önizleme PDF'i + Gemini istemleri metni:
# python3 tool/pdf/resimli_onizleme.py /home/claude/out
import asyncio, html as H, json, pathlib, sys
from playwright.async_api import async_playwright
root = pathlib.Path(__file__).resolve().parents[2]
out = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else '/home/claude/out'); out.mkdir(parents=True, exist_ok=True)
D = json.loads((root / 'assets/content/dil.json').read_text(encoding='utf-8'))
R = [g for g in D['g'] if g['b'] == 'R']
e = H.escape
def ay(s): return s.split(' · ', 1) + [''] if ' · ' not in s else s.split(' · ', 1)
font = (root / 'assets/fonts/AmiriQuran-Regular.ttf').as_uri()
css = '''<style>@font-face{font-family:Amiri;src:url(FONT)}body{font-family:"DejaVu Sans","Noto Color Emoji",sans-serif;margin:0;color:#1e2430;font-size:12px}
.tel{width:440px;margin:0 auto;background:#F7F1E3;padding:10px;border-radius:14px}.izg{display:grid;grid-template-columns:1fr 1fr;gap:8px}
.k{background:#fff;border-radius:16px;padding:8px;text-align:center;box-shadow:0 1px 3px #0002;page-break-inside:avoid}
.r{aspect-ratio:1;border:1.6px solid #8D6E63;border-radius:14px;background:#FFF8E8;display:flex;flex-direction:column;align-items:center;justify-content:center;font-size:46px}
.r small{font-size:9.5px;color:#999}.tr{color:#B3402F;font-weight:900;font-size:17px;margin-top:5px}.sz{font-size:10.5px;color:#888}
.ar{font-family:Amiri;font-size:23px;direction:rtl;line-height:1.7}.ao{font-weight:800;font-size:12.5px}.dil{font-weight:700;font-size:12.5px}
hr{border:none;border-top:1px solid #ddd;margin:5px 0}.sayfa{page-break-before:always}table{border-collapse:collapse;width:100%}
td,th{border:1px solid #ddd;padding:3px 5px;font-size:11px}th{background:#B3402F;color:#fff}.ist{white-space:pre-wrap;font-size:10px;background:#f4f4f4;border-radius:6px;padding:8px;font-family:monospace}</style>'''.replace('FONT', font)
def kart(c):
    tr, trs = (c['t'].split(' · ') + [''])[:2]
    ar = c['ar'].split(' · ')[0]; ao = c['ao'].split(' · ')[0]; bs = c['bs'].split(' · ')[0]; en = c['en'].split(' · ')[0]
    return f'<div class="k"><div class="r">{c["e"]}<small>görsel bekleniyor</small></div><div class="tr">{e(('İ' if tr[:1] == 'i' else tr[:1].upper()) + tr[1:])}</div>' + (f'<div class="sz">({e(trs)})</div>' if trs else '') + f'<div class="ar">{e(ar)}</div><div class="ao">{e(ao)}</div><hr><div class="dil">🇧🇦 {e(bs)}</div><div class="dil">🇬🇧 {e(en)}</div></div>'
h = '<html><head><meta charset="utf-8">' + css + '</head><body>'
h += '<h2>🖼️ Dil bölümü – Resimli kelime kartları (R)</h2><p style="font-size:12.5px;line-height:1.5">Dil bölümünde yeni bölüm: önce <b>fiiller</b> (7 set), sonra <b>bağlaçlar</b> (2 set) ve <b>yer–zaman kelimeleri</b> (2 set); toplam 99 kart. Her kartta resim, Türkçe (kırmızı), Arapça harekeli ve okunuşu, Boşnakça ve İngilizce. Fiillerde "·" sonrası sözlük biçimi (mastar / to … / mâzî) karta dokununca açılan ayrıntıda görünür. Görseller henüz yok: her setin içindeki "Gemini istemini kopyala" düğmesiyle istemi Gemini\'ye yapıştır, çıkan 3×3 görseli gönder, kartlara yerleştireyim. Aşağıdaki görünüm uygulamaya benzetilerek çizildi.</p>'
g = next(x for x in R if x['id'] == 'r-f6')
h += f'<div class="tel"><b>{g["ic"]} {e(g["t"])}</b><div style="font-size:11.5px;margin:4px 0 8px">{e(g["s"])}</div><div class="izg">' + ''.join(kart(c) for c in g['c'][:6]) + '</div></div>'
for g in R:
    h += f'<div class="sayfa"><h3>{g["ic"]} {e(g["t"])}</h3><p>{e(g["s"])}</p><table><tr><th>#</th><th>Türkçe</th><th>🇧🇦 Boşnakça</th><th>🇬🇧 İngilizce</th><th>🇸🇦 Arapça</th></tr>'
    for i, c in enumerate(g['c'], 1):
        h += f'<tr><td>{i}</td><td><b>{e(c["t"])}</b></td><td>{e(c["bs"])}<br><span class="sz">{e(c["bo"])}</span></td><td>{e(c["en"])}<br><span class="sz">{e(c["eo"])}</span></td><td><span class="ar" style="font-size:18px">{e(c["ar"])}</span><br><span class="sz">{e(c["ao"])}</span></td></tr>'
    h += f'</table><p><b>Gemini istemi</b> (uygulamada kopyala düğmesi var):</p><div class="ist">{e(g["p"])}</div></div>'
h += '</body></html>'
(out / 'resimli.html').write_text(h, encoding='utf-8')
(out / 'Gemini istemleri - resimli kelime kartlari.txt').write_text('\n\n'.join(f'===== {g["t"]} ({g["id"]}) =====\n{g["p"]}' for g in R) + '\n', encoding='utf-8')
async def main():
    async with async_playwright() as p:
        br = await p.chromium.launch(executable_path='/usr/bin/google-chrome', args=['--no-sandbox', '--allow-file-access-from-files'])
        pg = await br.new_page(); await pg.goto('file://' + str(out / 'resimli.html')); await pg.wait_for_timeout(500)
        await pg.pdf(path=str(out / 'Rehber MBSTS Resimli kelime kartlari onizleme.pdf'), format='A4', print_background=True, margin={'top': '10mm', 'bottom': '10mm', 'left': '9mm', 'right': '9mm'})
        await br.close()
asyncio.run(main()); print('ok')
