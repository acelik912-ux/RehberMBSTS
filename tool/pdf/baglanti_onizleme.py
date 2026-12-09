# Bağlantı haritası önizleme PDF'i: python3 tool/pdf/baglanti_onizleme.py /home/claude/out [ad ...]
import asyncio, html as H, json, math, pathlib, sys
from playwright.async_api import async_playwright
root = pathlib.Path(__file__).resolve().parents[2]
out = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else '/home/claude/out'); out.mkdir(parents=True, exist_ok=True)
C = root / 'assets/content'
B = json.loads((C / 'baglantilar.json').read_text(encoding='utf-8'))
ID = {b['id']: b for b in B}
T = {t['id']: t for t in json.loads((C / 'tablolar.json').read_text(encoding='utf-8'))}
Q = json.loads((C / 'sorular.json').read_text(encoding='utf-8'))
E = {}
for f in ('hadis', 'kelam', 'fikih', 'kuran', 'siyer'):
    for e in json.loads((C / f'{f}.json').read_text(encoding='utf-8')):
        E[e['id']] = e
SIN = {}
def sinav(n):
    if n not in SIN:
        SIN[n] = json.loads((C / f'sinav_{n:03d}.json').read_text(encoding='utf-8'))
    return SIN[n]
RENK = {'kisi': '#2B4C7E', 'mezhep': '#5D4037', 'din': '#00695C', 'eser': '#6A1B9A', 'kavram': '#0F5C63', 'olay': '#8B4513'}
IKON = {'kisi': '👤', 'mezhep': '🧭', 'din': '🌍', 'eser': '📘', 'kavram': '💡', 'olay': '📍'}
TUR = {'kisi': 'Kişi', 'mezhep': 'Mezhep / fırka', 'din': 'Din', 'eser': 'Eser', 'kavram': 'Kavram', 'olay': 'Olay / yer'}
sec = sys.argv[2:] or ['Mutezile', 'Gazâlî', 'İbn Sînâ', 'Zemahşerî', 'Ebû Hanîfe', 'Hafs']
e = H.escape
def ag(b):
    W, Hh, kw = 520, 360, 120
    k = [(ID[x], c) for x, c in b['b'] if x in ID][:8]
    m = max([c for _, c in k] + [1])
    rx, ry = W / 2 - kw / 2 - 4, Hh / 2 - 28
    pts = [(W / 2 + rx * math.cos(-math.pi / 2 + 2 * math.pi * i / len(k)), Hh / 2 + ry * math.sin(-math.pi / 2 + 2 * math.pi * i / len(k))) for i in range(len(k))]
    r = RENK[b['tur']]
    s = f'<div style="position:relative;width:{W}px;height:{Hh}px;margin:6px auto"><svg width="{W}" height="{Hh}" style="position:absolute;left:0;top:0">'
    for (x, y), (_, c) in zip(pts, k):
        s += f'<line x1="{W/2}" y1="{Hh/2}" x2="{x}" y2="{y}" stroke="{r}" stroke-opacity="{0.25+0.5*c/m:.2f}" stroke-width="{1.2+5*c/m:.1f}" stroke-linecap="round"/>'
    s += '</svg>'
    for (x, y), (v, c) in zip(pts, k):
        s += f'<div style="position:absolute;left:{x-kw/2}px;top:{y-22}px;width:{kw}px;background:#fff;border:1.5px solid {RENK[v["tur"]]};border-radius:12px;padding:4px;text-align:center;font-size:11px;font-weight:700;color:{RENK[v["tur"]]};box-shadow:0 1px 3px #0003">{IKON[v["tur"]]} {e(v["ad"])}<br><span style="font-weight:400">{c} ortak yer</span></div>'
    s += f'<div style="position:absolute;left:{W/2-70}px;top:{Hh/2-38}px;width:140px;background:{r};color:#fff;border-radius:16px;padding:8px;text-align:center;font-weight:900;font-size:13px;box-shadow:0 2px 6px #0004"><div style="font-size:22px">{IKON[b["tur"]]}</div>{e(b["ad"])}</div></div>'
    return s
css = '''<style>body{font-family:"DejaVu Sans","Noto Color Emoji",sans-serif;font-size:12px;margin:0;color:#1e2430}
.sayfa{page-break-before:always}.bas{color:#fff;border-radius:10px;padding:10px 14px;font-size:20px;font-weight:900}.bas small{display:block;font-size:11.5px;font-weight:400;opacity:.9}
h3{margin:14px 0 4px;font-size:14px}.k{border:1px solid #dde;border-radius:8px;padding:6px 9px;margin:4px 0;page-break-inside:avoid}.kay{font-size:10px;color:#888}
.c{color:#8B1E1E;font-weight:700}.ok{color:#2E7D32;font-weight:700}.ch{display:inline-block;border:1px solid #bbb;border-radius:14px;padding:2px 8px;margin:2px;font-size:11px}</style>'''
h = '<html><head><meta charset="utf-8">' + css + '</head><body>'
h += '<h1 style="font-size:22px">🕸️ Rehber MBSTS – Bağlantı haritası</h1><p style="font-size:12.5px;line-height:1.5">Ana sayfadaki yeni <b>Bağlantı haritası</b> düğmesi: 317 kişi, eser, mezhep, din, kavram ve olay. Her birinin sayfasında uygulamada geçtiği <b>bütün yerler</b> bir arada: bağlantı ağı, bütün tablolardaki satırlar, konu sayfaları, konu soruları ve deneme sınavı soruları. Tablolarda numarası halkalı satıra, konu sayfasında 🕸️ düğmesine dokununca da bu sayfalar açılır. Aşağıda örnek sayfalar uygulamadaki görünüme benzetilerek çizildi.</p>'
say = {}
for b in B: say[b['tur']] = say.get(b['tur'], 0) + 1
h += '<p>' + ' · '.join(f'{IKON[k]} {TUR[k]}: {v}' for k, v in say.items()) + '</p>'
for ad in sec:
    b = next(x for x in B if x['ad'] == ad)
    r = RENK[b['tur']]
    ys = b['y']
    tl = [y for y in ys if y.startswith('t:')]; ml = [y for y in ys if y.startswith('m:')]; ql = [y for y in ys if y.startswith('q:')]; sl = [y for y in ys if y.startswith('s:')]
    h += f'<div class="sayfa"><div class="bas" style="background:{r}">{IKON[b["tur"]]} {e(b["ad"])}<small>{TUR[b["tur"]]} · {len(ys)} yerde geçiyor: {len(ml)} konu sayfası · {len(tl)} tablo satırı · {len(ql)} soru · {len(sl)} sınav sorusu</small></div>'
    h += f'<h3 style="color:{r}">🕸️ Bağlantı ağı</h3>' + ag(b)
    diger = [ID[x]['ad'] for x, _ in b['b'][8:] if x in ID]
    if diger: h += '<div>Diğer bağlantılar: ' + ''.join(f'<span class="ch">{e(d)}</span>' for d in diger) + '</div>'
    if tl:
        h += f'<h3 style="color:{r}">📋 Tablolarda bir arada</h3>'
        for y in tl[:14]:
            _, tid, bi, ri = y.split(':'); t = T[tid]; bo = t['s'][int(bi)]; row = bo['r'][int(ri)]
            cells = ''.join((f' → <span class="c">{e(c)}</span>' if i == 1 else f'<br><span class="kay">{e(bo["c"][i])}:</span> {e(c)}') for i, c in enumerate(row['c']) if i > 0 and c)
            h += f'<div class="k"><div class="kay">{t["ic"]} {e(t["t"])} · {"bizim" if t["k"] == "bizim" else "DKAB"}{" · " + e(bo["t"]) if bo["t"] else ""} · {row["n"]}</div>{row["i"]} <b>{e(row["c"][0])}</b>{cells}</div>'
        if len(tl) > 14: h += f'<div class="kay">… ve {len(tl) - 14} satır daha (uygulamada hepsi görünür)</div>'
    if ml:
        h += f'<h3 style="color:{r}">📖 Geçtiği konu sayfaları</h3>' + ''.join(f'<span class="ch">{E[y[2:]].get("ic","")} {e(E[y[2:]]["t"])}</span>' for y in ml if y[2:] in E)
    if ql:
        h += f'<h3 style="color:{r}">❓ Uygulamanın sorularında</h3>'
        for y in ql[:4]:
            q = Q[int(y[2:])]; h += f'<div class="k">{e(q["q"])}<br><span class="ok">✔ {e(q["s"][q["c"]])}</span></div>'
    if sl:
        h += f'<h3 style="color:{r}">📝 Deneme sınavlarında ({len(sl)} soru)</h3>'
        for y in sl[:4]:
            _, n, i = y.split(':'); q = sinav(int(n))[int(i)]
            h += f'<div class="k"><div class="kay">Sınav {n} · {int(i)+1}. soru</div>{e(q["q"])}<br><span class="ok">✔ {e(q["s"][q["c"]])}</span></div>'
    h += '</div>'
h += '</body></html>'
(out / 'baglanti.html').write_text(h, encoding='utf-8')
async def main():
    async with async_playwright() as p:
        br = await p.chromium.launch(executable_path='/usr/bin/google-chrome', args=['--no-sandbox'])
        pg = await br.new_page(); await pg.goto('file://' + str(out / 'baglanti.html'))
        await pg.pdf(path=str(out / 'Rehber MBSTS Baglanti haritasi onizleme.pdf'), format='A4', print_background=True, margin={'top': '10mm', 'bottom': '10mm', 'left': '9mm', 'right': '9mm'})
        await br.close()
asyncio.run(main()); print('ok')
