# Aşama 1 önizlemesi: Konu haritası, sıra görünümü, alt konu sayfası, konu testi ve sınavdaki konu çipi.
# python3 tool/pdf/konu_haritasi_onizleme.py /home/claude/out
import asyncio, html as H, json, pathlib, sys
from playwright.async_api import async_playwright

root = pathlib.Path(__file__).resolve().parents[2]
out = pathlib.Path(sys.argv[1]); out.mkdir(parents=True, exist_ok=True)
e = H.escape
C = root / 'assets/content'
agac = json.loads((C / 'konu_agaci.json').read_text(encoding='utf-8'))
kar = json.loads((C / 'karisan.json').read_text(encoding='utf-8'))
kume = json.loads((C / 'soru_kume.json').read_text(encoding='utf-8'))
sk = json.loads((C / 'soru_konu.json').read_text(encoding='utf-8'))
K = {k['id']: k for k in agac['konular']}
dizin = [k['id'] for k in agac['konular']]
allent = {}
for f in ['fikih', 'hadis', 'kelam', 'kuran', 'siyer']:
    for x in json.loads((C / f'{f}.json').read_text(encoding='utf-8')):
        allent[x['id']] = x
RENK = {'hadis': '#B9862F', 'fikih': '#A8402F', 'kelam': '#3F7A3A', 'kuran': '#2E5A93', 'tefsir': '#6A4C93', 'siyer': '#0F5C63', 'mezhep': '#7A5A3A', 'dinler': '#5B6775'}
ALAN = {a['id']: a['ad'] for a in agac['alanlar']}
SIRA = {a['id']: a['s'] for a in agac['alanlar']}

css = '''<style>body{font-family:"DejaVu Sans","Noto Color Emoji",sans-serif;margin:0;color:#1e2430;font-size:12px}
h2{margin:0 0 6px}.not{font-size:12.5px;line-height:1.5;margin-bottom:10px}
.tel{width:380px;height:780px;margin:0 auto;background:#F7F5F0;border-radius:22px;border:8px solid #222;position:relative;overflow:hidden;page-break-inside:avoid}
.bar{padding:14px 14px 6px;font-weight:800;font-size:18px;display:flex;justify-content:space-between;align-items:center}
.ic{padding:0 12px 12px;height:700px;overflow:hidden;position:relative}
.chips{white-space:nowrap;overflow:hidden;margin:2px 0 8px}.chip{display:inline-block;border:1px solid #999;border-radius:8px;padding:5px 9px;margin-right:5px;font-size:11.5px}
.bas{font-size:11px;font-weight:800;margin:8px 0 4px}
.wrap{display:flex;flex-wrap:wrap;gap:8px;position:relative;z-index:1}
.dg{width:166px;background:#fff;border:1.2px solid #ccc;border-radius:12px;padding:7px 9px;box-sizing:border-box}
.dg b{display:block;font-size:12.5px;line-height:1.2;min-height:30px}.dg small{color:#666;font-size:10.5px}.dg i{float:right;font-style:normal;font-weight:800;font-size:10px}
.sec{border:2px solid var(--r);background:color-mix(in srgb,var(--r) 18%,white)}.once{border-color:#E08A00;background:#FFF3E0}.once i{color:#E08A00}
.sonra{border-color:#2E7D32;background:#E8F5E9}.sonra i{color:#2E7D32}.soluk{opacity:.45}
.panel{position:absolute;left:0;right:0;bottom:0;background:#ECEAE4;padding:10px 12px;box-shadow:0 -2px 8px #0003;display:flex;gap:8px;z-index:3}
.panel b{font-size:14px}.panel small{display:block;font-size:11px;margin-top:2px}
.btn{display:inline-block;background:#0F5C63;color:#fff;border-radius:18px;padding:7px 13px;font-size:12px;text-align:center}
.btn2{display:inline-block;border:1px solid #0F5C63;color:#0F5C63;border-radius:18px;padding:6px 12px;font-size:12px}
.liste{background:#fff;border-radius:12px;padding:8px 10px;margin-bottom:6px;display:flex;gap:10px;box-shadow:0 1px 2px #0002}
.liste .n{width:28px;height:28px;border-radius:50%;color:#fff;display:flex;align-items:center;justify-content:center;font-weight:800;flex:none}
.liste b{font-size:12.5px}.liste small{display:block;color:#555;font-size:10.5px;margin-top:2px}
.bas2{border-radius:14px;padding:12px;margin-bottom:10px;border-left:5px solid var(--r);background:color-mix(in srgb,var(--r) 10%,white)}
.bas2 .u{color:var(--r);font-weight:800;font-size:11px}.bas2 h3{margin:3px 0 6px;font-size:18px}
.st{font-weight:800;font-size:13.5px;margin:12px 0 5px}.c{display:inline-block;border:1px solid #999;border-radius:8px;padding:3px 8px;margin:2px;font-size:11px}
.kar{background:#fff;border-radius:10px;padding:6px;margin-bottom:6px}.kar .c{border-color:#7B1FA2}
.m{background:#fff;border-radius:10px;padding:7px 10px;margin-bottom:5px;font-size:11.5px}.m b{display:block;font-size:12px}
.soru{font-size:15px;font-weight:600;line-height:1.4;margin:6px 0 10px}
.op{background:#ECEAE4;border-radius:12px;padding:10px;margin-bottom:7px;display:flex;gap:9px;align-items:center;font-size:13px}
.op .h{width:24px;height:24px;border-radius:50%;color:#fff;display:flex;align-items:center;justify-content:center;font-size:11px;flex:none}
.ok{background:#3F7A3A40}.no{background:#A8402F40}
.ack{border-radius:12px;padding:10px;font-size:12px;line-height:1.45}
svg.cz{position:absolute;left:0;top:0;z-index:0}
.sayfa{page-break-before:always}</style>'''


def tel(baslik, icerik, sag=''):
    return f'<div class="tel"><div class="bar"><span>← {e(baslik)}</span><span>{sag}</span></div><div class="ic">{icerik}</div></div>'


def chips(sec):
    return '<div class="chips">' + ''.join(
        f'<span class="chip" style="{"background:" + RENK[a] + "38" if a == sec else ""}">{e(ALAN[a])}</span>' for a in SIRA) + '</div>'


def basamak(alan):
    ids = SIRA[alan]
    b = {}
    def h(i):
        if i in b:
            return b[i]
        m = 0
        for o in K[i]['on']:
            if o in ids:
                m = max(m, h(o) + 1)
        b[i] = m
        return m
    for i in ids:
        h(i)
    return b


def harita(alan, secili=None):
    b = basamak(alan)
    s = K[secili] if secili else None
    out = '<div style="font-size:11px;color:#555;margin-bottom:4px">Yukarıdan aşağı öğrenme basamakları. Çizgi: ön koşul.</div>'
    for lv in range(max(b.values()) + 1):
        out += f'<div class="bas" style="color:{RENK[alan]}">Basamak {lv + 1}</div><div class="wrap">'
        for i in [x for x in SIRA[alan] if b[x] == lv]:
            k = K[i]
            cls, roz = '', ''
            if s:
                if i == secili:
                    cls = 'sec'
                elif i in s['on']:
                    cls, roz = 'once', 'önce'
                elif i in s['sn']:
                    cls, roz = 'sonra', 'sonra'
                else:
                    cls = 'soluk'
            out += f'<div class="dg {cls}" style="--r:{RENK[alan]}"><b>{e(k["ad"])}</b><small>{k["n"]} soru</small><i>{roz}</i></div>'
        out += '</div>'
    return out


def panel(i):
    k = K[i]
    ad = lambda l: ', '.join(K[x]['ad'] for x in l)
    return (f'<div class="panel"><div style="flex:1"><b style="color:{RENK[k["a"]]}">{e(k["ad"])}</b><small>{k["n"]} soru · {len(k["m"])} madde</small>'
            f'<small>Önce: {e(ad(k["on"]))}</small><small>Sonra: {e(ad(k["sn"]))}</small></div>'
            '<div><div class="btn">Konuyu aç</div><div style="text-align:center;font-size:11px;margin-top:6px;color:#0F5C63">Kapat</div></div></div>')


def sira(alan):
    out = ''
    for n, i in enumerate(SIRA[alan][:9], 1):
        k = K[i]
        once = ', '.join(K[o]['ad'] for o in k['on'])
        out += (f'<div class="liste"><div class="n" style="background:{RENK[alan]}">{n}</div><div style="flex:1"><b>{e(k["ad"])}</b>'
                f'<small>{k["n"]} soru · {len(k["m"])} madde{("<br>Önce: " + e(once)) if once else ""}</small></div><span>›</span></div>')
    return out


def konu_sayfa(i):
    k = K[i]
    r = RENK[k['a']]
    n = SIRA[k['a']].index(i) + 1
    kk = [g for g in kar if g['konu'] == i]
    kmn = sum(1 for c in kume if any(_konu(s) == i for s in c))
    c = lambda l, col='#999': ''.join(f'<span class="c" style="border-color:{col}">{e(K[x]["ad"] if K[x]["a"] == k["a"] else ALAN[K[x]["a"]] + " › " + K[x]["ad"])}</span>' for x in l)
    out = (f'<div class="bas2" style="--r:{r}"><div class="u">{e(ALAN[k["a"]])} · {n}. konu</div><h3>{e(k["ad"])}</h3>'
           f'<b style="font-size:15px">{k["n"]}</b> sınav sorusu &nbsp; <b style="font-size:15px">{len(k["m"])}</b> madde &nbsp; <b style="font-size:15px">{kmn}</b> tekrar sorulan bilgi &nbsp; <b style="font-size:15px">{len(kk)}</b> karışan grup</div>'
           '<div style="display:flex;gap:8px"><div class="btn" style="flex:1">📝 10 soruluk konu testi</div><div class="btn2">20 soru</div></div>')
    if k['on']:
        out += '<div class="st">Önce bunlar</div>' + c(k['on'], '#E08A00')
    if k['sn']:
        out += '<div class="st">Bu konudan sonra</div>' + c(k['sn'], '#2E7D32')
    if k['kars']:
        out += '<div class="st">Karşılaştırılacak konular</div>' + c(k['kars'], '#7B1FA2')
    if kk:
        out += '<div class="st">Sınavda karıştırılan kavramlar</div><div style="font-size:10.5px;color:#555;margin-bottom:4px">Soruların şıklarında birbirinin yerine en sık konan kavramlar.</div>'
        for g in kk:
            out += '<div class="kar">' + ''.join(f'<span class="c">{e(t)}</span>' for t in g['k']) + '</div>'
    out += '<div class="st">Konu maddeleri</div>' + ''.join(
        f'<div class="m"><b>{allent[m].get("ic", "")} {e(allent[m]["t"])}</b>{e(allent[m].get("o", "")[:80])}…</div>' for m in k['m'][:4] if m in allent)
    return out


def _konu(sid):
    p = sid.split(':')
    if p[0] == 's':
        n = sk['n'].index(int(p[1]))
        v = sk['s'][n][int(p[2])]
    else:
        v = sk['q'][int(p[1])]
    return dizin[v] if v >= 0 else None


def soru(n, i):
    return json.loads((C / f'sinav_{n:03d}.json').read_text(encoding='utf-8'))[i]


# konu testinden örnek: h-kopukluk'tan bir soru
ids = []
for a, row in zip(sk['n'], sk['s']):
    for j, v in enumerate(row):
        if v >= 0 and dizin[v] == 'h-kopukluk':
            ids.append((a, j))
tn, ti = ids[3]
q = soru(tn, ti)
H_ = 'ABCDE'
test = (f'<div style="height:4px;background:#ddd;border-radius:2px;margin-bottom:8px"><div style="width:10%;height:4px;background:{RENK["hadis"]}"></div></div>'
        f'<div style="color:{RENK["hadis"]};font-weight:700;font-size:11.5px">Hazır sınav {tn}, soru {ti + 1}</div><div class="soru">{e(q["q"])}</div>')
sec = (q['c'] + 1) % 5
for j, o in enumerate(q['s']):
    cl = 'ok' if j == q['c'] else ('no' if j == sec else '')
    test += f'<div class="op {cl}"><span class="h" style="background:{RENK["hadis"]}">{H_[j]}</span>{e(o)}</div>'
test += f'<div class="ack" style="background:{RENK["hadis"]}1a"><b>Doğru cevap: {H_[q["c"]]}</b><br>{e(q["x"])}</div><div class="btn" style="display:block;margin-top:10px">Sonraki soru</div>'

# sınav ekranında konu çipi
q2 = soru(1, 0)
cip = (f'<div class="soru">1. {e(q2["q"])}</div>'
       + ''.join(f'<div class="op {"ok" if j == q2["c"] else ""}"><span class="h" style="background:#A8402F">{H_[j]}</span>{e(o)}</div>' for j, o in enumerate(q2['s']))
       + f'<div class="ack" style="border:1px solid #2E7D32;background:#2E7D3214"><b style="color:#2E7D32;font-size:14px">Doğru!</b><br><b>Açıklama</b><br>{e(q2["x"])}'
       f'<div style="margin-top:8px"><span class="c" style="background:#fff">🗺️ Konu: {e(K[_konu("s:1:0")]["ad"])}</span></div></div>')

say_es = sum(k['n'] for k in agac['konular'])
html = f'''<html><head><meta charset="utf-8">{css}</head><body>
<div style="padding:24px 30px">
<h2>Rehber MBSTS · Aşama 1: Konu haritası</h2>
<div class="not">66 alt konu, öğrenme sırası ve bağlar. {say_es:,} sınav sorusu kendi konusuna bağlandı. Konular sekmesinin en üstünde <b>Konu haritası</b> kapısı var.<br>
Bu sayfadaki ekranlar uygulamanın gerçek verisiyle çizildi; telefonda görünüm yazı tipine göre biraz değişebilir. Haritadaki ön koşul çizgileri uygulamada kutuların arasında çizilir, bu önizlemede gösterilmedi.</div>
<div style="display:flex;gap:30px;justify-content:center">
<div><div style="text-align:center;font-weight:800;margin-bottom:6px">1 · Harita: Fıkıh, “Namaz” seçili</div>{tel("Konu haritası", chips("fikih") + harita("fikih", "f-namaz") + panel("f-namaz"), "☰")}</div>
<div><div style="text-align:center;font-weight:800;margin-bottom:6px">2 · Sıra görünümü: Hadis</div>{tel("Konu haritası", chips("hadis") + sira("hadis"), "🌳")}</div>
</div></div>
<div class="sayfa" style="padding:24px 30px">
<div style="display:flex;gap:30px;justify-content:center">
<div><div style="text-align:center;font-weight:800;margin-bottom:6px">3 · Alt konu sayfası: Sened kopukluğu</div>{tel("Sened kopukluğu", konu_sayfa("h-kopukluk"))}</div>
<div><div style="text-align:center;font-weight:800;margin-bottom:6px">4 · Konu testi (aynı bilgiden tek soru)</div>{tel("Sened kopukluğu · 4/10", test)}</div>
</div></div>
<div class="sayfa" style="padding:24px 30px">
<div style="display:flex;gap:30px;justify-content:center">
<div><div style="text-align:center;font-weight:800;margin-bottom:6px">5 · Hazır sınavda konu çipi</div>{tel("Sınav 1 · 1/60", cip)}</div>
<div><div style="text-align:center;font-weight:800;margin-bottom:6px">6 · Harita: Kelam, “Sıfatlar” seçili</div>{tel("Konu haritası", chips("kelam") + harita("kelam", "k-sifat") + panel("k-sifat"), "☰")}</div>
</div></div>
</body></html>'''
(out / 'konu_onizleme.html').write_text(html, encoding='utf-8')


async def main():
    async with async_playwright() as p:
        b = await p.chromium.launch(executable_path='/usr/bin/google-chrome')
        pg = await b.new_page()
        await pg.goto((out / 'konu_onizleme.html').as_uri())
        await pg.pdf(path=str(out / 'Rehber MBSTS Konu Haritasi.pdf'), format='A4', landscape=True, print_background=True, scale=0.78)
        await b.close()

asyncio.run(main())
print(out / 'Rehber MBSTS Konu Haritasi.pdf')
