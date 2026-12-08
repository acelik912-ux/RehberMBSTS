# ÖSYM sınav önizleme PDF'i: python3 tool/pdf/sinav_onizleme.py /home/claude/out [sınav_no]
import asyncio, html as H, json, pathlib, sys
from playwright.async_api import async_playwright
root = pathlib.Path(__file__).resolve().parents[2]
out = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else '/home/claude/out'); out.mkdir(parents=True, exist_ok=True)
no = int(sys.argv[2]) if len(sys.argv) > 2 else 1
qs = json.loads((root / f'assets/content/sinav_{no:03d}.json').read_text(encoding='utf-8'))
AD = {'fikih': 'Fıkıh', 'kuran': "Kur'an", 'tefsir': 'Tefsir', 'kelam': 'Kelam', 'hadis': 'Hadis', 'siyer': 'Siyer', 'mezhep': 'Mezhepler', 'dinler': 'Dinler'}
css = '''<style>body{font-family:DejaVu Sans,sans-serif;font-size:12.5px;line-height:1.45}h1{font-size:21px;margin:0 0 6px}.cap{color:#555;font-size:11.5px;margin-bottom:10px}
.q{page-break-inside:avoid;border:1px solid #ddd;border-radius:12px;padding:9px 12px;margin-bottom:10px}.al{font-size:11px;color:#2B4C7E;font-weight:700}
.o{border:1px solid #bbb;border-radius:9px;padding:6px 9px;margin:4px 0}.d{background:#E3F4E1;border:2px solid #2E7D32}.y{background:#FCE4E1;border:2px solid #C62828}
.x{background:#F3F6FB;border-radius:9px;padding:7px 10px;margin-top:6px}</style>'''
h = '<html><head><meta charset="utf-8">' + css + '</head><body>'
h += f'<h1>📝 ÖSYM tarzı Sınav {no}</h1><div class="cap">60 soru. Şıka dokununca doğru yeşil, yanlış seçim kırmızı görünür; her durumda açıklama çıkar. Örnek: aşağıda ilk 8 soru, ilkinde yanlış seçim gösterildi.</div>'
sec = [q for q in qs if '\n' in q['q']][:6] + [q for q in qs if '\n' not in q['q']][:2]
for i, q in enumerate(sec):
    h += f'<div class="q"><div class="al">{AD[q["a"]]}</div><b>{i+1}. {H.escape(q["q"]).replace(chr(10), "<br>")}</b>'
    wrong = (q['c'] + 1) % 5 if i == 0 else None
    for k, o in enumerate(q['s']):
        c = 'd' if k == q['c'] else ('y' if k == wrong else '')
        mk = ' ✔' if k == q['c'] else (' ✘' if k == wrong else '')
        h += f'<div class="o {c}"><b>{"ABCDE"[k]})</b> {H.escape(o)}{mk}</div>'
    h += f'<div class="x"><b>Açıklama:</b> {H.escape(q["x"])}</div></div>'
h += '</body></html>'
(out / 'sinav.html').write_text(h, encoding='utf-8')
async def main():
    async with async_playwright() as p:
        b = await p.chromium.launch(executable_path='/usr/bin/google-chrome', args=['--no-sandbox'])
        pg = await b.new_page(); await pg.goto('file://' + str(out / 'sinav.html'))
        await pg.pdf(path=str(out / 'Rehber-MBSTS-Sinav-onizleme.pdf'), format='A4', print_background=True, margin={'top': '12mm', 'bottom': '12mm', 'left': '10mm', 'right': '10mm'})
        await b.close()
asyncio.run(main()); print('ok')
