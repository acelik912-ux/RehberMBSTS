# Tablolar bölümünün PDF'i (vektör yazı: yakınlaştırınca net):
# python3 tool/pdf/tablolar_onizleme.py /home/claude/out
import asyncio, html as H, json, pathlib, sys
from playwright.async_api import async_playwright
root = pathlib.Path(__file__).resolve().parents[2]
out = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else '/home/claude/out'); out.mkdir(parents=True, exist_ok=True)
T = json.loads((root / 'assets/content/tablolar.json').read_text(encoding='utf-8'))
RENK = {'fikih': '#0F5C63', 'hadis': '#A8402F', 'kelam': '#2B4C7E', 'kuran': '#1B5E20', 'tefsir': '#6A1B9A', 'siyer': '#8B4513', 'mezhep': '#5D4037', 'dinler': '#00695C', 'oabt': '#6A3D9A'}
AD = {'fikih': 'Fıkıh', 'hadis': 'Hadis', 'kelam': 'Kelam', 'kuran': "Kur'an-ı Kerim", 'tefsir': 'Tefsir', 'siyer': 'Siyer', 'mezhep': 'Mezhepler', 'dinler': 'Dinler Tarihi', 'oabt': 'ÖABT (MBSTS dışı)'}
def e(s): return H.escape(s)
def buyuk(s): return s.replace('i', 'İ').replace('ı', 'I').upper()
def hucre(s):
    p = s.split('; ')
    return '<br>'.join('• ' + e(x) for x in p) if len(p) >= 3 else e(s)
css = '''<style>@page{size:A4;margin:10mm 8mm}body{font-family:"DejaVu Sans","Noto Color Emoji",sans-serif;font-size:10.5px;margin:0;color:#1e2430}
.kapak h1{font-size:24px;margin:0 0 4px}.kapak p{font-size:12px;line-height:1.5}.ic td{padding:3px 6px;font-size:12px}
.tb{page-break-before:always}.bas{color:#fff;border-radius:8px;padding:8px 12px;font-size:17px;font-weight:900;display:flex;gap:10px;align-items:center}
.bas small{display:block;font-size:10.5px;font-weight:400;opacity:.85}.not{font-size:10px;color:#555;margin:4px 0}
.bol{color:#fff;font-weight:800;padding:4px 9px;border-radius:6px 6px 0 0;margin-top:9px;font-size:12px}
table{border-collapse:collapse;width:100%;page-break-inside:auto}tr{page-break-inside:avoid}th{color:#fff;padding:4px;font-size:10.5px}
td{border:1px solid #d9dce3;padding:3px 5px;vertical-align:middle;line-height:1.3}td.no{text-align:center;font-weight:900;width:22px}td.ic{text-align:center;font-size:14px;width:24px}
td.k{font-weight:700}td{font-style:normal}td.c1{font-weight:700;color:#8B1E1E;text-align:center}tr:nth-child(even) td{background:#f6f7fa}</style>'''
h = '<html><head><meta charset="utf-8">' + css + '</head><body><div class="kapak"><h1>📋 Rehber MBSTS – Tablolar</h1>'
h += '<p>Uygulamadaki yeni <b>Tablolar</b> bölümünün içeriği. Bu PDF\'teki yazılar resim değil gerçek yazıdır; ne kadar yakınlaştırırsan yakınlaştır net okunur (uygulamada da öyle). '
h += 'İlk 8 tablo uygulamanın kendi konu özetleri, terimleri ve sorularından; sonraki 13 tablo gönderdiğin DKAB ÖABT görsellerinden yazıya aktarıldı. ⚠️ işaretli satırlarda kaynaktaki bilgi şüpheli görünüyor.</p><table class="ic">'
for t in T:
    h += f'<tr><td>{t["ic"]}</td><td><b>{e(t["t"])}</b></td><td>{"Bizim" if t["k"] == "bizim" else "DKAB"}</td><td>{AD[t["a"]]}</td><td>{sum(len(b["r"]) for b in t["s"])} satır</td></tr>'
h += '</table></div>'
for t in T:
    r = RENK[t['a']]
    h += f'<div class="tb"><div class="bas" style="background:{r}"><span style="font-size:24px">{t["ic"]}</span><div>{e(buyuk(t["t"]))}<small>{AD[t["a"]]} · {"bizim bilgilerimiz" if t["k"] == "bizim" else "DKAB ÖABT tablosu"} · {sum(len(b["r"]) for b in t["s"])} satır</small></div></div>'
    for n in t['n']:
        h += f'<div class="not">ℹ️ {e(n)}</div>'
    for b in t['s']:
        if b['t']:
            h += f'<div class="bol" style="background:{r}">{e(b["t"])}</div>'
        h += f'<table><tr style="background:{r}"><th>No</th><th></th>' + ''.join(f'<th>{e(c)}</th>' for c in b['c']) + '</tr>'
        for x in b['r']:
            h += f'<tr><td class="no" style="color:{r}">{x["n"]}</td><td class="ic">{x["i"]}</td>'
            for i, c in enumerate(x['c']):
                vurgu = i == 1 and (t['k'] != 'bizim' or b['c'][1] == 'Cevap')
                st = '' if not vurgu or len(c) < 60 else ' style="text-align:left"'
                h += f'<td class="{"k" if i == 0 else ("c1" if vurgu else "")}"{st}>{hucre(c)}</td>'
            h += '</tr>'
        h += '</table>'
    h += '</div>'
h += '</body></html>'
(out / 'tablolar.html').write_text(h, encoding='utf-8')
async def main():
    async with async_playwright() as p:
        b = await p.chromium.launch(executable_path='/usr/bin/google-chrome', args=['--no-sandbox'])
        pg = await b.new_page(); await pg.goto('file://' + str(out / 'tablolar.html'))
        await pg.pdf(path=str(out / 'Rehber MBSTS Tablolar.pdf'), format='A4', print_background=True, margin={'top': '10mm', 'bottom': '10mm', 'left': '8mm', 'right': '8mm'})
        await b.close()
asyncio.run(main()); print('ok')
