# VHKİ rehberi önizleme PDF'i (uygulamadaki kart görünümüne benzer): python3 tool/pdf/vhki_onizleme.py /home/claude/out
import asyncio, html as H, json, pathlib, re, sys
from playwright.async_api import async_playwright
root = pathlib.Path(__file__).resolve().parents[2]
out = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else '/home/claude/out'); out.mkdir(parents=True, exist_ok=True)
v = json.loads((root / 'assets/content/vhki.json').read_text(encoding='utf-8'))
def zg(s): return re.sub(r'\*\*(.+?)\*\*', r'<b>\1</b>', H.escape(s))
css = '''<style>body{font-family:DejaVu Sans,sans-serif;margin:0;font-size:12.5px;line-height:1.5}
h1{font-size:22px;margin:0 0 6px}h2{font-size:15px;margin:14px 0 4px}.cap{font-size:11.5px;color:#555;margin-bottom:10px}
.sec{page-break-before:always}.li{display:flex;align-items:center;gap:10px;border:1px solid #ddd;border-radius:12px;padding:9px 12px;margin-bottom:7px}
.ic{width:38px;height:38px;border-radius:50%;display:flex;align-items:center;justify-content:center;font-size:20px}
.n{background:#FFF3CD;border:1px solid #E0B63A;border-radius:9px;padding:8px 10px;margin:8px 0;color:#4A3A00}
.q{border-radius:10px;padding:8px 10px;margin:5px 0;page-break-inside:avoid}.a{color:#2E7D32;margin-top:3px}
table{border-collapse:collapse;width:100%;margin:6px 0;page-break-inside:avoid}td{border:1px solid #ccc;padding:5px 7px;vertical-align:top}
.ex{background:#F7F4EC;border:1px solid #bbb;border-radius:10px;margin:8px 0;page-break-inside:avoid}.ex .t{padding:5px 10px;font-weight:700}.ex pre{margin:0;padding:8px 12px;font-family:DejaVu Serif,serif;font-size:12px;white-space:pre-wrap}
.b{margin:2px 0 2px 6px}</style>'''
n = sum(1 for s in v for b in s['b'] if b['k'] == 'q')
h = '<html><head><meta charset="utf-8">' + css + '</head><body>'
h += f'<h1>🧭 VHKİ rehberi (uygulamadaki yeni bölüm)</h1><div class="cap">Ana sayfada "VHKİ rehberi" düğmesi → bölüm listesi. {len(v)} bölüm, {n} hızlı tekrar kartı. Aşağıda bölümler uygulamadaki sırayla.</div>'
h += '<div style="background:#2E7D32;color:#fff;border-radius:12px;padding:10px 14px;font-weight:800;margin-bottom:10px">❓ Hızlı tekrar: %d kart (karışık)</div>' % n
for s in v:
    k = sum(1 for b in s['b'] if b['k'] == 'q')
    h += f'<div class="li"><div class="ic" style="background:{s["c"]}26">{s["ic"]}</div><div><b>{H.escape(s["t"])}</b><div class="cap" style="margin:0">{k} tekrar kartı</div></div></div>'
for s in v:
    c = s['c']
    h += f'<div class="sec"><h1 style="color:{c}">{s["ic"]} {H.escape(s["t"])}</h1>'
    rows = []
    def flush():
        global h
        if rows:
            h += '<table>' + ''.join(('<tr style="background:%s2e">' % c if r['k'] == 'th' else '<tr>') + ''.join(f'<td style="{"font-weight:700" if (r["k"]=="th" or i==0) else ""}">{zg(x)}</td>' for i, x in enumerate(r['r'])) + '</tr>' for r in rows) + '</table>'
            rows.clear()
    for b in s['b']:
        if b['k'] in ('t', 'th'): rows.append(b); continue
        flush()
        if b['k'] == 'h': h += f'<h2 style="color:{c}">{H.escape(b["x"])}</h2>'
        elif b['k'] == 'p': h += f'<p style="margin:3px 0">{zg(b["x"])}</p>'
        elif b['k'] == 'b': h += f'<div class="b"><span style="color:{c}">●</span> {zg(b["x"])}</div>'
        elif b['k'] == 'n': h += f'<div class="n">ⓘ {zg(b["x"])}</div>'
        elif b['k'] == 'e': h += f'<div class="ex"><div class="t" style="background:{c}26;color:{c}">{H.escape(b["x"])} &nbsp; ⧉ Kopyala</div><pre>{H.escape(chr(10).join(b["l"]))}</pre></div>'
        elif b['k'] == 'q': h += f'<div class="q" style="background:{c}12"><b>❔ {H.escape(b["s"])}</b><div class="a">✅ {H.escape(b["a"])}</div></div>'
    flush(); h += '</div>'
h += '</body></html>'
(out / 'vhki.html').write_text(h, encoding='utf-8')
async def main():
    async with async_playwright() as p:
        b = await p.chromium.launch(executable_path='/usr/bin/google-chrome', args=['--no-sandbox'])
        pg = await b.new_page(); await pg.goto('file://' + str(out / 'vhki.html'))
        await pg.pdf(path=str(out / 'Rehber-MBSTS-VHKI-rehberi.pdf'), format='A4', print_background=True, margin={'top': '12mm', 'bottom': '12mm', 'left': '10mm', 'right': '10mm'})
        await b.close()
asyncio.run(main()); print('ok')
