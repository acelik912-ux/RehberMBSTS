# Çalışma planı + kaynak eserler önizleme PDF'i (telefon görünümüne benzer kartlar):
# python3 tool/pdf/plan_kaynak_onizleme.py /home/claude/out
import asyncio, datetime, html as H, json, pathlib, re, sys
from playwright.async_api import async_playwright
root = pathlib.Path(__file__).resolve().parents[2]
out = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else '/home/claude/out'); out.mkdir(parents=True, exist_ok=True)
C = root / 'assets/content'
plan = json.loads((C / 'plan.json').read_text(encoding='utf-8'))
kay = json.loads((C / 'kaynaklar.json').read_text(encoding='utf-8'))
basliklar = {}
for f in ('hadis', 'kelam', 'fikih', 'kuran', 'siyer'):
    for e in json.loads((C / f'{f}.json').read_text(encoding='utf-8')):
        basliklar[e['id']] = e['t']
AD = {'hadis': 'Hadis', 'kelam': 'Kelam', 'fikih': 'Fıkıh', 'kuran': "Kur'an", 'tefsir': 'Tefsir', 'siyer': 'Siyer', 'mezhep': 'Mezhepler', 'dinler': 'Dinler'}
AY = ['Oca', 'Şub', 'Mar', 'Nis', 'May', 'Haz', 'Tem', 'Ağu', 'Eyl', 'Eki', 'Kas', 'Ara']
def tr(d): return f'{d.day} {AY[d.month-1]}'
def zg(s): return re.sub(r'\*\*(.+?)\*\*', r'<b>\1</b>', H.escape(s))
def chip(t, ok=False): return f'<span class="ch">{"✅ " if ok else ""}{H.escape(t)}</span>'
css = '''<style>body{font-family:DejaVu Sans,sans-serif;margin:0;font-size:12.5px;line-height:1.45}
h1{font-size:21px;margin:0 0 6px}h2{font-size:15px;margin:12px 0 4px}.cap{font-size:11.5px;color:#555;margin-bottom:8px}
.sec{page-break-before:always}.bt{display:flex;align-items:center;gap:10px;border-radius:14px;padding:10px 12px;margin-bottom:8px;color:#fff;font-weight:800}
.k{border:1px solid #ccd;border-radius:12px;padding:9px 12px;margin-bottom:8px;page-break-inside:avoid}.v{border:2px solid #B9862F}
.hd{display:flex;align-items:center;gap:10px}.no{width:32px;height:32px;border-radius:50%;display:flex;align-items:center;justify-content:center;font-weight:900;background:#2B4C7E22;color:#2B4C7E}
.v .no{background:#B9862F26;color:#B9862F}.sub{font-size:11px;color:#555}.g{margin:2px 0}.ch{display:inline-block;border:1px solid #bbb;border-radius:14px;padding:2px 8px;margin:2px 3px 2px 0;font-size:11px}
.t{font-weight:800;margin:7px 0 3px}.ic{width:36px;height:36px;border-radius:50%;display:flex;align-items:center;justify-content:center;font-size:19px;background:#6D4C4122}</style>'''
bugun = datetime.date(2026, 12, 9)
def hafta(h, vurgu=False, acik=True):
    bas = datetime.date.fromisoformat(h['d']); son = bas + datetime.timedelta(days=6)
    x = f'<div class="k{" v" if vurgu else ""}"><div class="hd"><div class="no">{h["n"]}</div><div><b>{H.escape(h["t"])}</b><div class="sub">{tr(bas)} – {tr(son)} · görev 0/{len(h["g"])}' + (f' · sınav 0/{len(h["s"])}' if h['s'] else '') + '</div></div></div>'
    if acik:
        x += f'<div style="margin-top:6px">{H.escape(h["x"])}</div>'
        x += ''.join(f'<div class="g">☐ {H.escape(g)}</div>' for g in h['g'])
        if h['s']: x += '<div class="t" style="color:#2B4C7E">Bu haftanın sınavları</div>' + ''.join(chip(f'📝 Sınav {n}') for n in h['s'])
        if h['e']: x += '<div class="t" style="color:#2B4C7E">Okunacak konular</div>' + ''.join(chip(basliklar.get(i, i)) for i in h['e'])
    return x + '</div>'
h = '<html><head><meta charset="utf-8">' + css + '</head><body>'
h += '<h1>Rehber MBSTS – yeni bölümler</h1><div class="cap">Ana sayfaya iki düğme eklendi (sayaçtan hemen sonra "Çalışma planı", ÖSYM sınavlarının altında "Kaynak eserler"). Aşağıdaki görünümler uygulamadaki kartlara benzetilerek çizildi; gerçek telefon ekran görüntüsü değildir.</div>'
h += '<div class="bt" style="background:#B9862F">📅 Çalışma planı<span style="font-weight:400;font-size:11px">17 hafta: konular, görevler, haftanın sınavları</span></div>'
h += '<div class="bt" style="background:#6D4C41">📚 Kaynak eserler<span style="font-weight:400;font-size:11px">Sınav kaynak kitapları: neye odaklanmalı, ilgili konular</span></div>'
h += '<h2>Çalışma planı ekranı – "Bu hafta" kartı (9 Aralık 2026)</h2>' + hafta(plan[0], True)
h += '<div class="sec"><h1>Bütün haftalar</h1><div class="cap">Uygulamada her hafta açılır kapanır kart; burada hepsi açık gösterildi.</div>' + ''.join(hafta(x) for x in plan) + '</div>'
h += '<div class="sec"><h1>📚 Kaynak eserler</h1><div class="cap">Liste ekranı: eser, yazar, alan ve okunan madde sayısı. Altta: 2027 kılavuzu çıkınca listeyi osym.gov.tr\'den kontrol et.</div>'
for k in kay:
    h += f'<div class="k"><div class="hd"><div class="ic">{k["ic"]}</div><div><b>{H.escape(k["t"])}</b><div class="sub">{H.escape(k["y"])}<br>{" · ".join(AD.get(a, a) for a in k["a"])} · 0/{len(k["e"])} madde okundu</div></div></div></div>'
h += '</div>'
for k in kay:
    h += f'<div class="k" style="margin-top:10px"><div class="hd"><div style="font-size:30px">{k["ic"]}</div><div><b style="font-size:14px">{H.escape(k["t"])}</b><div class="sub">{H.escape(k["y"])}</div></div></div>'
    h += f'<div style="margin-top:6px">{zg(k["d"])}</div><div class="t" style="color:#6D4C41">Neye odaklanmalı?</div>'
    h += ''.join(f'<div class="g">● {zg(o)}</div>' for o in k['o'])
    h += f'<div class="t" style="color:#6D4C41">Uygulamadaki ilgili konular (0/{len(k["e"])} okundu)</div>' + ''.join(chip(basliklar.get(i, i)) for i in k['e']) + '</div>'
h += '</body></html>'
(out / 'plan_kaynak.html').write_text(h, encoding='utf-8')
async def main():
    async with async_playwright() as p:
        b = await p.chromium.launch(executable_path='/usr/bin/google-chrome', args=['--no-sandbox'])
        pg = await b.new_page(); await pg.goto('file://' + str(out / 'plan_kaynak.html'))
        await pg.pdf(path=str(out / 'Rehber MBSTS Plan ve Kaynaklar onizleme.pdf'), format='A4', print_background=True, margin={'top': '12mm', 'bottom': '12mm', 'left': '10mm', 'right': '10mm'})
        await b.close()
asyncio.run(main()); print('ok', len(basliklar))
