# Akıllı konu haritası önizlemesi (aşama 2): harita, seçili konu + ön koşul önerisi, arama, konu sayfası.
# Yerleşim uygulamadaki _Yerlesim ile aynı hesaplanır. Durumlar ÖRNEKTİR (gösterim için).
# python3 tool/pdf/akilli_harita_onizleme.py /home/claude/out
import asyncio, html as H, json, math, pathlib, sys
from playwright.async_api import async_playwright

root = pathlib.Path(__file__).resolve().parents[2]
out = pathlib.Path(sys.argv[1]); out.mkdir(parents=True, exist_ok=True)
e = H.escape
C = root / 'assets/content'
agac = json.loads((C / 'konu_agaci.json').read_text(encoding='utf-8'))
K = {k['id']: k for k in agac['konular']}
SIRA = {a['id']: a['s'] for a in agac['alanlar']}
ALAN = {a['id']: a['ad'] for a in agac['alanlar']}
RENK = {'hadis': '#B9862F', 'fikih': '#A8402F', 'kelam': '#3F7A3A', 'kuran': '#2E5A93', 'tefsir': '#6A4C93', 'siyer': '#0F5C63', 'mezhep': '#7A5A3A', 'dinler': '#5B6775'}
DR = {'g': '#8C9399', 'm': '#2F6FD0', 'y': '#2E7D4F', 't': '#E07B00'}
DAD = {'g': 'Henüz çalışılmadı', 'm': 'Çalışılıyor', 'y': 'Öğrenildi', 't': 'Tekrar gerekiyor'}
YESIL, KREM, ALTIN, KARS, ILG = '#173F33', '#F7F1E3', '#C59A2E', '#7B4BA8', '#4F7A8C'
GORSEL = {a: (root / f'assets/categories/{"mezhepler" if a == "mezhep" else a}.png').as_uri() for a in SIRA}
ORNEK = {'h-kavram': 'y', 'h-sayi': 'y', 'h-sihhat': 'm', 'h-ricâl': 'm', 'h-tarih': 't', 'h-metin': 'm', 'h-kopukluk': 'm', 'f-giris': 'y', 'f-hukum': 'y', 'f-delil': 'm', 'f-taharet': 't', 'f-namaz': 'm'}
ent = {}
for f in ['fikih', 'hadis', 'kelam', 'kuran', 'siyer']:
    for x in json.loads((C / f'{f}.json').read_text(encoding='utf-8')):
        ent[x['id']] = x
bag = json.loads((C / 'baglantilar.json').read_text(encoding='utf-8'))
kar = json.loads((C / 'karisan.json').read_text(encoding='utf-8'))
sk = json.loads((C / 'soru_konu.json').read_text(encoding='utf-8'))
dizin = [k['id'] for k in agac['konular']]


def yerlesim(alan, W):
    pad, ara, satir, bas, et, h = 12, 12, 14, 30, 20, 70
    ids = SIRA[alan]
    b = {}
    def sv(i):
        if i in b: return b[i]
        m = 0
        for o in K[i]['on']:
            if o in ids: m = max(m, sv(o) + 1)
        b[i] = m; return m
    for i in ids: sv(i)
    sut = max(2, int((W - 2 * pad + ara) // (150 + ara)))
    w = min(200, (W - 2 * pad - ara * (sut - 1)) / sut)
    kutu, basl, y = {}, [], pad
    for s in range(max(b.values()) + 1):
        l = [i for i in ids if b[i] == s]
        basl.append((s, y)); y += et
        for i in range(0, len(l), sut):
            r = l[i:i + sut]; top = len(r) * w + (len(r) - 1) * ara; x = (W - top) / 2
            for k in r:
                kutu[k] = (x, y, w, h); x += w + ara
            y += h + satir
        y += bas - satir
    return kutu, basl, y + pad


def bags(alan):
    ids = set(SIRA[alan]); o, c = [], set()
    for i in SIRA[alan]:
        k = K[i]
        o += [('on', p, i) for p in k['on'] if p in ids]
        for t in ('ilg', 'kars'):
            for x in k[t]:
                if x in ids and (t, *sorted((i, x))) not in c:
                    c.add((t, *sorted((i, x)))); o.append((t, i, x))
    return o


def harita(alan, W, H_, secili=None, gorunen=('on',)):
    kutu, basl, tH = yerlesim(alan, W)
    s = K.get(secili) if secili else None
    roz = {}
    if s:
        for x in s['kars']: roz[x] = ('karşılaştır', KARS)
        for x in s['ilg']: roz[x] = ('ilişkili', ILG)
        for x in s['sn']: roz[x] = ('sonra', '#2E7D4F')
        for x in s['on']: roz[x] = ('önce öğren', '#B86200')
    svg = [f'<svg width="{W}" height="{tH}" style="position:absolute;left:0;top:0">']
    for vurgu in (False, True):
        for t, a, b in bags(alan):
            il = s is not None and secili in (a, b)
            if il != vurgu or (not il and t not in gorunen): continue
            ax, ay, aw, ah = kutu[a]; bx, by, bw, bh = kutu[b]
            col = (ALTIN if vurgu else YESIL) if t == 'on' else (ILG if t == 'ilg' else KARS)
            op = 1 if vurgu else (0.55 if s is None else 0.15); sw = 2.6 if vurgu else 1.4
            if t == 'on':
                sx, sy, ex, ey = ax + aw / 2, ay + ah, bx + bw / 2, by; my = (sy + ey) / 2
                svg.append(f'<path d="M{sx} {sy} C{sx} {my} {ex} {my} {ex} {ey-2}" stroke="{col}" stroke-opacity="{op}" stroke-width="{sw}" fill="none"/>'
                           f'<path d="M{ex-5} {ey-9} L{ex} {ey-1} L{ex+5} {ey-9}" stroke="{col}" stroke-opacity="{op}" stroke-width="{sw}" fill="none"/>')
            else:
                sx, sy, ex, ey = ax + aw / 2, ay + ah / 2, bx + bw / 2, by + bh / 2
                nx, ny = -(ey - sy), ex - sx; d = math.hypot(nx, ny) or 1
                cx, cy = (sx + ex) / 2 + nx / d * 28, (sy + ey) / 2 + ny / d * 28
                da = '2 5' if t == 'ilg' else '8 5'
                svg.append(f'<path d="M{sx} {sy} Q{cx} {cy} {ex} {ey}" stroke="{col}" stroke-opacity="{op}" stroke-width="{sw}" stroke-dasharray="{da}" fill="none"/>')
    svg.append('</svg>')
    h = [f'<div style="position:relative;width:{W}px;height:{H_}px;overflow:hidden"><div style="position:relative;width:{W}px;height:{tH}px">' + ''.join(svg)]
    for sv, y in basl:
        h.append(f'<div style="position:absolute;left:12px;top:{y}px;font-size:11.5px;font-weight:800;color:{RENK[alan]}">{sv + 1}. basamak</div>')
    for i, (x, y, w, hh) in kutu.items():
        k = K[i]; d = ORNEK.get(i, 'g'); sel = i == secili
        sol = s is not None and not sel and i not in roz
        r = roz.get(i)
        alt = f'<b style="color:{r[1]}">{r[0]}</b>' if r else f'{k["n"]} soru'
        h.append(f'<div style="position:absolute;left:{x}px;top:{y}px;width:{w}px;height:{hh}px;box-sizing:border-box;background:{"#FFF8E6" if sel else "#fff"};'
                 f'border:{2.5 if sel else 1.2}px solid {ALTIN if sel else DR[d]};border-radius:12px;display:flex;overflow:hidden;opacity:{0.3 if sol else 1};'
                 f'box-shadow:0 {3 if sel else 1}px {6 if sel else 2}px #0002"><div style="width:6px;background:{DR[d]}"></div>'
                 f'<div style="padding:6px 8px;flex:1;display:flex;flex-direction:column;justify-content:space-between"><div style="font-size:12.5px;font-weight:700;line-height:1.2;overflow:hidden;max-height:30px">{e(k["ad"])}</div>'
                 f'<div style="font-size:10.5px;color:#666"><span style="color:{DR[d]}">●</span> {alt}</div></div></div>')
    h.append('</div><div style="position:absolute;right:10px;bottom:10px;background:#fff;border-radius:14px;box-shadow:0 2px 6px #0003;padding:6px 10px;font-size:18px;line-height:34px;text-align:center">＋<br>－<br>⛶</div></div>')
    return ''.join(h)


def tel(govde, baslik='Konu haritası'):
    return (f'<div style="width:390px;height:844px;border:8px solid #222;border-radius:24px;overflow:hidden;background:{KREM};display:flex;flex-direction:column">'
            f'<div style="background:{YESIL};color:{KREM};padding:16px 14px;font-weight:800;font-size:18px;display:flex;justify-content:space-between"><span>← {e(baslik)}</span><span>☰</span></div>{govde}</div>')


def cipler(sec):
    return ('<div style="white-space:nowrap;overflow:hidden;padding:8px 10px 6px">' + ''.join(
        f'<span style="display:inline-flex;align-items:center;gap:4px;border:1px solid {ALTIN if a == sec else "#D9D2BF"};background:{"#F0E1B8" if a == sec else "#fff"};border-radius:9px;padding:3px 9px 3px 4px;margin-right:6px;font-size:12px">'
        f'<img src="{GORSEL[a]}" style="width:26px;height:26px">{e(ALAN[a])}</span>' for a in SIRA) + '</div>')


def arama(t=''):
    return (f'<div style="padding:0 12px 6px"><div style="background:#fff;border:1px solid #D9D2BF;border-radius:14px;padding:9px 12px;font-size:13px;color:{"#222" if t else "#888"}">🔍 {e(t) if t else "Konu ya da kavram ara (ör. namaz, muallak)"}</div></div>')


def suzgec(alan, n):
    ch = lambda t, d=None, on=False: f'<span style="display:inline-block;border:1px solid #D9D2BF;background:{"#F0E1B8" if on else "#fff"};border-radius:8px;padding:4px 8px;margin-right:5px;font-size:11.5px">{f"<span style=color:{DR[d]}>●</span> " if d else ""}{t}</span>'
    return (f'<div style="white-space:nowrap;overflow:hidden;padding:2px 10px 6px"><b style="font-size:12px;color:{YESIL};margin-right:8px">{n}/{len(SIRA[alan])} konu</b>'
            + ch('Tümü', on=True) + ch('Çalışılmadı', 'g') + ch('Çalışılıyor', 'm') + ch('Öğrenilen', 'y') + ch('Tekrar gereken', 't') + ' │ ' + ch('↓ Ön koşul', on=True) + ch('⋯ İlişkili') + ch('⇄ Karşılaştırma') + '</div>')


def panel(i):
    k = K[i]; d = ORNEK.get(i, 'g')
    eksik = [K[o] for o in k['on'] if ORNEK.get(o) != 'y']
    ek = ''
    if eksik:
        ek = ('<div style="font-size:12px;font-weight:700;color:#B86200;margin-top:6px">Önce şu konuyu çalışman yararlı olur:</div>' + ''.join(
            f'<span style="display:inline-block;border:1px solid #ccc;border-radius:8px;padding:3px 8px;margin:4px 4px 0 0;font-size:11.5px"><span style="color:{DR[ORNEK.get(o["id"], "g")]}">●</span> {e(o["ad"])}</span>' for o in eksik))
    return (f'<div style="background:#fff;box-shadow:0 -3px 10px #0003;padding:10px 14px 12px"><div style="display:flex;justify-content:space-between"><b style="font-size:15px;color:{YESIL}">{e(k["ad"])}</b><span>✕</span></div>'
            f'<span style="display:inline-block;margin-top:4px;border:1px solid {DR[d]};color:{DR[d]};background:{DR[d]}1f;border-radius:20px;padding:2px 8px;font-size:11.5px;font-weight:800">{DAD[d]}</span> '
            f'<span style="font-size:12px">{k["n"]} soru · {len(k["m"])} madde</span>{ek}'
            f'<div style="background:{YESIL};color:#fff;border-radius:20px;text-align:center;padding:9px;margin-top:8px;font-size:13px">{"Yine de konuyu aç" if eksik else "Konuyu aç"}</div></div>')


def kavramlar(i):
    m2k = {m: k['id'] for k in agac['konular'] for m in k['m']}
    p = {}
    for b in bag:
        for y in b['y']:
            t = y.split(':'); kk = None; w = 1
            if t[0] == 'm': kk = m2k.get(t[1]); w = 3
            elif t[0] == 's':
                j = sk['n'].index(int(t[1])); v = sk['s'][j][int(t[2])]; kk = dizin[v] if v >= 0 else None
            if kk == i: p[b['ad'], b['tur']] = p.get((b['ad'], b['tur']), 0) + w
    ik = {'kisi': '👤', 'mezhep': '🧭', 'din': '🌍', 'eser': '📘', 'kavram': '💡', 'olay': '📍'}
    return [f'{ik[t]} {a}' for (a, t), _ in sorted(p.items(), key=lambda x: -x[1])]


def konu_sayfa(i):
    k = K[i]; d = ORNEK.get(i, 'g'); a = k['a']; sira = SIRA[a].index(i) + 1
    cip = lambda l, c='#999': ''.join(f'<span style="display:inline-block;border:1px solid {c};border-radius:8px;padding:3px 8px;margin:3px 4px 0 0;font-size:11.5px;background:#fff"><span style="color:{DR[ORNEK.get(x, "g")]}">●</span> {e(K[x]["ad"] if K[x]["a"] == a else ALAN[K[x]["a"]] + " › " + K[x]["ad"])}</span>' for x in l)
    st = lambda t, s='': f'<div style="margin:14px 0 4px"><b style="color:{YESIL};font-size:14px">{t}</b>{"<div style=font-size:11px;color:#666>" + s + "</div>" if s else ""}</div>'
    kv = kavramlar(i)
    g = (f'<div style="padding:10px 14px;overflow:hidden">'
         f'<div style="background:#fff;border-left:5px solid {RENK[a]};border-radius:14px;padding:12px;display:flex;gap:6px"><div style="flex:1"><div style="color:{RENK[a]};font-size:11.5px;font-weight:800">{e(ALAN[a])} · {sira}. konu</div>'
         f'<div style="font-size:19px;font-weight:900;margin:3px 0 5px">{e(k["ad"])}</div><div style="font-size:12px;line-height:1.35">{e(ALAN[a])} alanının {len(SIRA[a])} konusundan {sira}.si. Sınav sorularında {k["n"]} soru bu konuya bağlı; {len(k["m"])} madde.</div></div>'
         f'<img src="{GORSEL[a]}" style="width:64px;height:64px"></div>'
         f'<div style="background:#fff;border:1.5px solid {DR[d]};border-radius:14px;padding:10px;margin-top:10px"><span style="border:1px solid {DR[d]};color:{DR[d]};background:{DR[d]}1f;border-radius:20px;padding:2px 8px;font-size:11.5px;font-weight:800">{DAD[d]}</span>'
         f' <span style="font-size:12px">Bu konuda çalışmaya başladın.</span><div style="font-size:11.5px;margin-top:6px;line-height:1.4">Madde: 1/{len(k["m"])} okundu · Tekrar kartı: 1<br>Hazır sınavlarda: 6 soru çözüldü, 4 doğru · Çözülmemiş yanlış: 0</div>'
         f'<div style="margin-top:6px">' + ''.join(f'<span style="display:inline-block;border:1px solid #ccc;border-radius:8px;padding:3px 8px;margin-right:4px;font-size:11px;{"background:#F0E1B8" if t == "Otomatik" else ""}">{t}</span>' for t in ['Çalışıyorum', 'Öğrendim', 'Tekrar gerekiyor', 'Otomatik']) + '</div></div>')
    eksik = [o for o in k['on'] if ORNEK.get(o) != 'y']
    if eksik:
        g += f'<div style="background:#FFF3E0;border-radius:14px;padding:10px;margin-top:10px"><b style="color:#B86200;font-size:13px">Önce şu konuyu çalışman yararlı olur</b><div style="font-size:11.5px">Bu konu onların üzerine kurulu. İstersen yine de buradan devam edebilirsin.</div>{cip(eksik, "#E08A00")}</div>'
    g += st('Sorular', f'{k["n"]} soru bu konuya bağlı') + f'<span style="display:inline-block;background:{YESIL};color:#fff;border-radius:18px;padding:7px 12px;font-size:12px">📝 10 soruluk konu testi</span> <span style="font-size:12px;color:{YESIL}">☰ Soruları listele</span>'
    g += st('Alt konular (maddeler)') + ''.join(f'<div style="background:#fff;border-radius:10px;padding:7px 10px;margin-bottom:5px;font-size:12px"><b>{ent[m].get("ic", "")} {e(ent[m]["t"])}</b></div>' for m in k['m'][:3] if m in ent)
    if k['on']: g += st('Ön koşul konuları', 'Önce öğrenilmesi gereken') + cip(k['on'], '#E08A00')
    if k['kars']: g += st('Karşılaştırılacak konular', 'Kavramları birbirine karıştırılıyor') + cip(k['kars'], KARS)
    g += st('İlgili kavramlar', 'Bağlantı haritasından') + ''.join(f'<span style="display:inline-block;border:1px solid #ccc;border-radius:8px;padding:3px 8px;margin:3px 4px 0 0;font-size:11.5px;background:#fff">{e(x)}</span>' for x in kv[:12])
    return g + '</div>'


def sonuclar():
    sat = [('📄', 'Muallak', 'Madde · Hadis › Sened kopukluğu', 'm'), ('💡', 'Muallak', 'Kavram · Hadis › Sened kopukluğu', 'g'),
           ('⇄', 'Muallak', 'Karıştırılan kavram · Hadis › Sened kopukluğu', 'g')]
    return '<div style="padding:0 10px">' + ''.join(
        f'<div style="background:#fff;border-radius:12px;padding:10px;margin-bottom:6px;display:flex;gap:10px;align-items:center"><span style="font-size:20px">{i}</span>'
        f'<div style="flex:1"><b>{t}</b><div style="font-size:11.5px;color:#555">{s}</div></div><span style="color:{DR[d]}">●</span> ↗</div>' for i, t, s, d in sat) + '</div>'


W = 374
s1 = tel(cipler('fikih') + arama() + suzgec('fikih', 15) + harita('fikih', W, 560))
s2 = tel(cipler('hadis') + arama() + suzgec('hadis', 10) + harita('hadis', W, 470, 'h-kopukluk') + panel('h-kopukluk'))
s3 = tel(cipler('hadis') + arama('muallak') + sonuclar())
s4 = tel(konu_sayfa('h-kopukluk'), 'Sened kopukluğu')
s5 = tel(cipler('fikih') + arama() + suzgec('fikih', 15).replace('⋯ İlişkili</span>', '⋯ İlişkili</span>').replace('background:#fff;border-radius:8px;padding:4px 8px;margin-right:5px;font-size:11.5px">⋯', 'background:#F0E1B8;border-radius:8px;padding:4px 8px;margin-right:5px;font-size:11.5px">⋯') + harita('fikih', W, 560, None, ('on', 'ilg', 'kars')))
s6 = tel(cipler('kelam') + arama() + suzgec('kelam', 10) + harita('kelam', W, 560))
lab = lambda t: f'<div style="text-align:center;font-weight:800;margin-bottom:6px;font-size:14px">{t}</div>'
html = f'''<html><head><meta charset="utf-8"><style>body{{font-family:"DejaVu Sans","Noto Color Emoji",sans-serif;margin:0;color:#1e2430}}.s{{page-break-before:always}}</style></head><body>
<div style="padding:20px 30px"><h2 style="margin:0 0 4px">Rehber MBSTS · Akıllı konu haritası</h2>
<div style="font-size:13px;margin-bottom:12px">Bu önizlemedeki konu durumları <b>örnektir</b>; uygulamada senin okuduğun maddelerden, tekrar kartlarından, hazır sınav cevaplarından ve elle işaretlerinden hesaplanır. Renkler: <span style="color:{DR['g']}">● gri</span> çalışılmadı · <span style="color:{DR['m']}">● mavi</span> çalışılıyor · <span style="color:{DR['y']}">● yeşil</span> öğrenildi · <span style="color:{DR['t']}">● turuncu</span> tekrar gerekiyor.</div>
<div style="display:flex;gap:28px;justify-content:center"><div>{lab("1 · İlk açılış: Fıkıh, yalnız ön koşul çizgileri")}{s1}</div><div>{lab("2 · Konuya dokununca: bağları ve ön koşul önerisi")}{s2}</div></div></div>
<div class="s" style="padding:20px 30px"><div style="display:flex;gap:28px;justify-content:center"><div>{lab("3 · Arama: konu, madde ve kavram adıyla")}{s3}</div><div>{lab("4 · Konu sayfası")}{s4}</div></div></div>
<div class="s" style="padding:20px 30px"><div style="display:flex;gap:28px;justify-content:center"><div>{lab("5 · Bütün bağ türleri açık (ilişkili ve karşılaştırma)")}{s5}</div><div>{lab("6 · Kelam haritası")}{s6}</div></div></div>
</body></html>'''
(out / 'akilli_harita.html').write_text(html, encoding='utf-8')


async def main():
    async with async_playwright() as p:
        b = await p.chromium.launch(executable_path='/usr/bin/google-chrome', args=['--allow-file-access-from-files'])
        pg = await b.new_page()
        await pg.goto((out / 'akilli_harita.html').as_uri())
        await pg.wait_for_timeout(500)
        await pg.pdf(path=str(out / 'Rehber MBSTS Akilli Konu Haritasi.pdf'), format='A4', landscape=True, print_background=True, scale=0.6)
        await b.close()

asyncio.run(main())
print(out / 'Rehber MBSTS Akilli Konu Haritasi.pdf')
