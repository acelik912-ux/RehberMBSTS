# Beyaz tahta hikâyelerinin önizleme PDF'i: python3 tool/pdf/hikaye_onizleme.py /home/claude/out
import asyncio, base64, json, re, sys, pathlib
from playwright.async_api import async_playwright
root = pathlib.Path(__file__).resolve().parents[2]
out = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else '/home/claude/out'); out.mkdir(parents=True, exist_ok=True)
hk = json.loads((root / 'assets/content/hikaye.json').read_text(encoding='utf-8'))
tj = json.loads((root / 'assets/content/tahta.json').read_text(encoding='utf-8'))
def img(i): return 'data:image/png;base64,' + base64.b64encode((root / f'assets/hikaye/{i}.png').read_bytes()).decode()
css = '<style>body{font-family:DejaVu Sans,sans-serif;margin:0}h1{font-size:22px;margin:0 0 4px}.cap{font-size:12px;color:#555;margin-bottom:8px}.b{display:flex;gap:14px;margin-bottom:12px;page-break-inside:avoid}.b img{width:330px;height:220px;border-radius:12px;border:3px solid}.t{font-size:12.5px;line-height:1.5}.t u{font-weight:800}.h{margin-top:4px;padding:5px 8px;border-radius:8px;font-style:italic}</style>'
html = '<html><head><meta charset="utf-8">' + css + '</head><body>'
for b in tj['b']:
    html += f'<div style="page-break-before:always"><h1 style="color:{b["c"]}">📖 {b["t"]} HİKÂYESİ (beyaz tahtanın altında)</h1><div class="cap">Altı çizili kelimeye dokununca anlam, ne işe yaradığı ve örnek açılır. Görseller şimdilik kodla çizilmiş basit sürüm.</div>'
    for i, h in enumerate(hk[b['id']]):
        p = ''.join('<p style="margin:0 0 5px">' + re.sub(r'\{\{(.+?)\}\}', lambda m: f'<u style="color:{h["c"]}">{m.group(1)}</u>', x) + '</p>' for x in h['p'])
        im = f'<img src="{img(h["id"])}" style="border-color:{h["c"]}">'
        body = f'<div class="t"><b style="font-size:15px;color:{h["c"]}">{i+1}. {h["t"]}</b>{p}<div class="h" style="background:{h["c"]}18">🧠 {h["h"]}</div></div>'
        html += '<div class="b">' + (im + body if i % 2 == 0 else body + im) + '</div>'
    html += '</div>'
html += '</body></html>'
(out / 'hikaye.html').write_text(html, encoding='utf-8')
async def main():
    async with async_playwright() as p:
        b = await p.chromium.launch(executable_path='/usr/bin/google-chrome', args=['--no-sandbox'])
        pg = await b.new_page(); await pg.goto('file://' + str(out / 'hikaye.html'))
        await pg.pdf(path=str(out / 'Rehber-MBSTS-hikayeler.pdf'), format='A4', print_background=True, margin={'top': '12mm', 'bottom': '12mm', 'left': '10mm', 'right': '10mm'})
        await b.close()
asyncio.run(main()); print('ok')
