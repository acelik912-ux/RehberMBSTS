# Akıllı günlük çalışma (B aşaması) ekran önizlemesi: Bugün kartı, günlük rota (Gün), haftalık görünüm,
# bugünün yanlışları, gün sonu. Gün bölümü ve süreler lib/gunluk.dart ile aynı kurallarla hesaplanır;
# ilerleme durumu ÖRNEKTİR (3. hafta salı, 22 Aralık 2026).
# python3 tool/pdf/gunluk_rota_onizleme.py /home/claude/out
import asyncio, glob, html as H, itertools, json, math, pathlib, re, sys
from playwright.async_api import async_playwright

root = pathlib.Path(__file__).resolve().parents[2]
out = pathlib.Path(sys.argv[1]); out.mkdir(parents=True, exist_ok=True)
e = H.escape
C = root / 'assets/content'
plan = json.loads((C / 'plan.json').read_text(encoding='utf-8'))
agac = json.loads((C / 'konu_agaci.json').read_text(encoding='utf-8'))
K = {k['id']: k for k in agac['konular']}
ent = {}
for f in glob.glob(str(C / '*.json')):
    d = json.loads(pathlib.Path(f).read_text(encoding='utf-8'))
    if isinstance(d, list):
        for x in d:
            if isinstance(x, dict) and 'id' in x and 't' in x and isinstance(x.get('b', ''), str) and 'a' in x:
                ent[x['id']] = x

YESIL, KREM, ALTIN = '#173F33', '#F7F1E3', '#C59A2E'
G_YESIL, MAVI, GRI, TURUNCU, YAZI, SOLUK = '#2E7D4F', '#2F6FD0', '#8C9399', '#E07B00', '#1E2A26', '#5E6B66'
GUNLER = ['Pazartesi', 'Salı', 'Çarşamba', 'Perşembe', 'Cuma', 'Cumartesi', 'Pazar']
EK = [('k-giris', 3, None), ('f-giris', 3, None), ('h-ilim', 4, 'h-sihhat'), ('q-sure', 8, 'q-genel'), ('f-mezhep', 10, 'f-delil'),
      ('h-metin', 11, 'h-kavram'), ('m-fikhi', 11, 'm-giris'), ('t-kavram', 12, 't-sure'), ('k-akim', 12, 'd-genel')]
EKS = {x[0] for x in EK}


def dk(m):
    x = ent.get(m)
    return 3 if not x else 3 + len(re.findall(r'\S+', (x.get('o') or '') + ' ' + (x.get('b') or ''))) / 60


def sure(d):
    d = round(d)
    if d < 60: return f'{d} dk'
    s, m = divmod(d, 60)
    return f'{s} sa' if m == 0 else f'{s} sa {m} dk'


# ---- lib/gunluk.dart ile aynı bölme
mk = {}
for k in agac['konular']:
    for m in k['m']: mk.setdefault(m, []).append(k['id'])
plandaki = {m for w in plan for m in w['e']}
atanan, ekm = set(), {}
for x in sorted(EK, key=lambda x: x[1]):
    ekm[x[0]] = [m for m in K[x[0]]['m'] if m not in plandaki and not (m in atanan or atanan.add(m))]


def mkonu(m, hm):
    best, bs = None, -1
    for k in mk.get(m, []):
        s = sum(1 for y in hm if k in mk.get(y, [])) - (1000 if k in EKS else 0)
        if s > bs: best, bs = k, s
    return best


def bol(w):
    km = {}
    for m in w['e']:
        km.setdefault(mkonu(m, w['e']), []).append(m)
    kalan, sira = list(km), []
    while kalan:
        i = next((i for i, k in enumerate(kalan) if not any(o != k and o in kalan for o in K[k]['on'])), 0)
        sira.append(kalan.pop(i))
    he = [x for x in EK if x[1] == w['n']]
    dizi = []
    ekle = lambda k, ms: dizi.extend([(k, m) for m in ms] or [(k, None)])
    for x in he:
        if x[2] is None: ekle(x[0], ekm[x[0]])
    for k in sira:
        ekle(k, km[k])
        for x in he:
            if x[2] == k: ekle(x[0], ekm[x[0]])
    n = max(1, min(5, len([1 for _, m in dizi if m])))
    wt = [0 if m is None else dk(m) for _, m in dizi]
    best, bv, bk = None, 1e18, 1e18
    for b in itertools.combinations(range(1, len(dizi)), n - 1):
        if any(dizi[x][1] is None for x in b): continue
        bb = [0, *b, len(dizi)]; mx = kare = bolme = 0
        for i in range(len(bb) - 1):
            t = sum(wt[bb[i]:bb[i + 1]]); mx = max(mx, t); kare += t * t
            if i > 0 and dizi[bb[i] - 1][0] == dizi[bb[i]][0]: bolme += 1
        v = mx + 4 * bolme
        if v < bv - 1e-9 or (abs(v - bv) <= 1e-9 and kare < bk - 1e-9): bv, bk, best = v, kare, bb
    parcalar = [dizi[best[i]:best[i + 1]] for i in range(len(best) - 1)]
    gunler = []
    for p in parcalar:
        ks = []
        [ks.append(k) for k, _ in p if k not in ks]
        gunler.append((ks, [m for _, m in p if m]))
    return gunler


w3 = plan[2]
gun = bol(w3)
pzt, sal = gun[0], gun[1]
ad = lambda k: K[k]['ad']
baslik = lambda m: ent[m]['t'] if m in ent else m

# ---- örnek durum (salı)
sal_m = sal[1]
okunan_sal = sal_m[:1]
ring = lambda o, s, kal, renk=ALTIN, iz='rgba(255,255,255,.2)', yazi='#fff': (
    f'<svg width="{s}" height="{s}" viewBox="0 0 {s} {s}"><circle cx="{s/2}" cy="{s/2}" r="{(s-kal)/2}" fill="none" stroke="{iz}" stroke-width="{kal}"/>'
    f'<circle cx="{s/2}" cy="{s/2}" r="{(s-kal)/2}" fill="none" stroke="{renk}" stroke-width="{kal}" stroke-linecap="round" stroke-dasharray="{math.pi*(s-kal)*o} 9999" transform="rotate(-90 {s/2} {s/2})"/>'
    f'<text x="50%" y="54%" text-anchor="middle" dominant-baseline="middle" fill="{yazi}" font-weight="800" font-size="{s*0.24}">%{round(o*100)}</text></svg>')

isler = []  # (adım, başlık, dakika, tamam)
for k in sal[0]: isler.append((1, ad(k), 2, 1))
for m in sal_m: isler.append((2, baslik(m), dk(m), 1 if m in okunan_sal else 0))
isler.append((3, '10 konu sorusu', 15, 0.4))
isler.append((3, 'Sınav 14 · 1–30. sorular', 45, 0))
isler.append((3, 'Sınav 14 · 31–60. sorular', 45, 0))
isler.append((4, 'Yanlış soru', 2, 1)); isler.append((4, 'Yanlış soru', 2, 0))
isler.append((5, '8 tekrar kartı', 4, 0.25))
isler.append((6, 'Gün sonu değerlendirmesi', 2, 0))
telafi = [(3, 'Sınav 13 · 31–60. sorular', 45, 0, 'Pazartesi gününden')]
hepsi = [(a, b, c, d) for a, b, c, d, *_ in telafi] + isler
toplam = sum(x[2] for x in hepsi); biten = sum(x[2] * x[3] for x in hepsi); oran = biten / toplam
sira = next(x for x in sorted([x for x in isler if x[3] < 1], key=lambda x: x[0]))
ADIM = {1: 'Yeni konu', 2: 'Konu öğrenme', 3: 'Soru çözümü', 4: 'Yanlış analizi', 5: 'Akıllı tekrar', 6: 'Gün sonu değerlendirmesi'}
IKON = {1: '🧭', 2: '📖', 3: '📝', 4: '🔎', 5: '🗂️', 6: '🌙'}


def tel(govde, baslik='Rehber MBSTS', geri=True, sag=''):
    return (f'<div style="width:360px;border:10px solid #222;border-radius:30px;overflow:hidden;background:{KREM};font-size:14px">'
            f'<div style="background:{YESIL};color:#fff;padding:16px 14px;font-weight:800;font-size:18px;display:flex;justify-content:space-between"><span>{"← " if geri else ""}{e(baslik)}</span><span>{sag}</span></div>'
            f'<div style="padding:12px 14px 18px">{govde}</div></div>')


def kart_bugun():
    gec = '<div style="color:%s;font-weight:700;margin-top:8px">1 geciken iş · bugün 45 dk telafi</div>' % ALTIN
    return (f'<div style="background:{YESIL};border-radius:20px;padding:16px;color:#fff">'
            f'<div style="display:flex;gap:14px;align-items:center">{ring(oran, 72, 8)}<div><div style="color:{KREM};font-size:18px;font-weight:800">Bugünün rotası</div>'
            f'<div style="color:rgba(247,241,227,.7);font-size:12.5px">3. hafta · Salı</div><div style="margin-top:6px;font-weight:600">{sure(biten)} tamam · {sure(toplam - biten)} kaldı</div></div></div>'
            f'<div style="background:rgba(247,241,227,.12);border-radius:12px;padding:10px 12px;margin-top:12px;display:flex;gap:10px"><span>{IKON[sira[0]]}</span>'
            f'<div><span style="color:rgba(247,241,227,.7)">Sıradaki: </span><b>{ADIM[sira[0]]}</b> · {e(sira[1])}</div></div>{gec}'
            f'<div style="margin-top:12px;display:flex;gap:8px;flex-wrap:wrap"><span style="background:{ALTIN};color:{YESIL};border-radius:20px;padding:9px 16px;font-weight:800">▶ Devam et</span>'
            f'<span style="border:1px solid rgba(247,241,227,.5);color:{KREM};border-radius:20px;padding:9px 16px">↝ Rotayı aç</span></div></div>')


def bugun_sekmesi():
    alt = (f'<div style="margin-top:12px;background:#fff;border-radius:14px;padding:10px 12px;color:#888">🔍 Ara</div>'
           f'<div style="margin-top:10px;background:rgba(46,90,147,.12);border-radius:14px;padding:10px 14px;font-weight:800">📅 Sınava 103 gün kaldı</div>'
           f'<div style="margin-top:14px;font-weight:800;font-size:16px">Bugün sırayla</div><div style="color:#666;font-size:12.5px">Yukarıdan aşağı yap: haftanın konuları ve sınavı, sonra tekrar kartları, sonra yanlışlar.</div>'
           f'<div style="margin-top:8px;font-weight:800">① Bu haftanın planı</div><div style="background:#fff;border-radius:14px;padding:12px;margin-top:6px;color:#555">3. hafta · {e(w3["t"])} …</div>'
           f'<div style="margin-top:8px;font-weight:800">② Tekrar kartları</div><div style="margin-top:8px;font-weight:800">③ Yanlışlar</div>')
    return tel(kart_bugun() + alt, geri=False, sag='⚙')


def etiket(t, r=SOLUK):
    return f'<span style="display:inline-block;background:{r}1f;color:{r};border-radius:20px;padding:3px 9px;font-size:12px;font-weight:700;margin-right:6px">{t}</span>'


def satir(b, d, t, alt=''):
    ik = ('✔', G_YESIL) if t >= 1 else (('◔', MAVI) if t > 0 else ('○', GRI))
    return (f'<div style="display:flex;gap:10px;align-items:center;padding:6px 8px"><span style="color:{ik[1]};font-size:17px">{ik[0]}</span>'
            f'<div style="flex:1"><div style="{"text-decoration:line-through;" if t >= 1 else ""}color:{YAZI}">{e(b)}</div>{f"<div style=font-size:12px;color:{SOLUK}>{alt}</div>" if alt else ""}</div>'
            f'<span style="color:{SOLUK};font-size:12.5px">{"bitti" if t >= 1 else sure(d * (1 - t))}</span></div>')


def adim(no, aciklama, l, satirli=True):
    if not l: durum, renk = 'Bugün yok', GRI
    elif all(x[3] >= 1 for x in l): durum, renk = 'Tamamlandı', G_YESIL
    elif any(x[3] > 0 for x in l): durum, renk = 'Sürüyor', MAVI
    else: durum, renk = 'Bekliyor', GRI
    rozet = (f'<span style="width:36px;height:36px;border-radius:18px;background:{renk};color:#fff;display:flex;align-items:center;justify-content:center;font-weight:800">✓</span>'
             if durum == 'Tamamlandı' else f'<span style="width:36px;height:36px;border-radius:18px;background:{renk}29;color:{YAZI if renk == GRI else renk};display:flex;align-items:center;justify-content:center;font-weight:800">{no}</span>')
    dkk = sum(x[2] for x in l)
    dug = '' if not l else (f'<div style="text-align:right;margin-top:6px"><span style="color:{YESIL};font-weight:700">↗ Yeniden aç</span></div>' if durum == 'Tamamlandı'
                            else f'<div style="text-align:right;margin-top:6px"><span style="background:#DCE8E2;color:{YESIL};border-radius:18px;padding:7px 14px;font-weight:700">→ {"Devam et" if durum == "Sürüyor" else "Başla"}</span></div>')
    return (f'<div style="background:#fff;border-radius:18px;border:{"2px solid " + MAVI if durum == "Sürüyor" else "1px solid #173F331a"};padding:14px 14px 10px;margin-bottom:10px">'
            f'<div style="display:flex;gap:12px">{rozet}<div style="flex:1"><div style="font-weight:800;font-size:16px;color:{YAZI}">{IKON[no]} {ADIM[no]}</div>'
            f'<div style="color:{SOLUK};font-size:13px;margin-top:3px">{e(aciklama)}</div></div></div>'
            f'<div style="margin-top:10px">{etiket("⏱ ~" + sure(dkk)) if l else ""}{etiket(durum, renk)}</div>'
            + (''.join(satir(x[1], x[2], x[3]) for x in l) if satirli else '') + dug + '</div>')


def gun_ust():
    return (f'<div style="text-align:center;margin-bottom:12px"><span style="display:inline-flex;border:1px solid #8C9399;border-radius:20px;overflow:hidden">'
            f'<span style="background:#CFE3DA;padding:7px 22px;font-weight:700">Gün</span><span style="padding:7px 22px">Hafta</span></span></div>'
            f'<div style="background:linear-gradient(135deg,{YESIL},#24584A);border-radius:22px;padding:16px;display:flex;gap:16px;align-items:center">{ring(oran, 104, 10)}'
            f'<div style="color:#fff"><div style="color:{KREM};font-size:17px;font-weight:800">22 Aralık Salı</div><div style="color:rgba(247,241,227,.7);font-size:12.5px">3. hafta · {e(w3["t"])}</div>'
            f'<div style="margin-top:8px;font-weight:600">Tamamlanan: {sure(biten)}</div><div style="font-weight:600">Kalan: {sure(toplam - biten)}</div>'
            f'<div style="color:rgba(247,241,227,.7);font-size:12.5px">Hedef: 3 sa · sınava 103 gün</div></div></div>')


def baslik_b(t, alt=''):
    return f'<div style="margin:18px 4px 8px"><div style="font-size:17px;font-weight:800;color:{YESIL}">{t}</div>{f"<div style=font-size:12.5px;color:{SOLUK}>{alt}</div>" if alt else ""}</div>'


def gun1():
    g = gun_ust() + baslik_b('Geciken işler (telafi)', 'Bu haftanın önceki günlerinden, bugünün telafi payına sığanlar')
    g += f'<div style="background:#fff;border-radius:18px;border:2px solid {ALTIN};padding:6px 0">' + ''.join(satir(b, d, t, a) for _, b, d, t, a in telafi) + '</div>'
    g += baslik_b('Bugünün adımları', 'Bitirdiğin işler kendiliğinden işaretlenir')
    l = lambda n: [x for x in isler if x[0] == n]
    g += adim(1, ' · '.join(ad(k) for k in sal[0]) + '. Konunun haritadaki yerine ve ön koşullarına bak.', l(1))
    g += adim(2, f'{len(sal_m)} maddeyi oku. Okuduğun madde kendiliğinden işaretlenir.', l(2))
    return tel(g, 'Günlük rota', sag='⚙')


def gun2():
    l = lambda n: [x for x in isler if x[0] == n]
    g = adim(3, '10 konu sorusu + Sınav 14.', l(3))
    g += adim(4, '2 yanlışın doğru cevabına ve açıklamasına bak.', l(4), satirli=False)
    g += adim(5, '8 tekrar kartı', l(5), satirli=False)
    g += adim(6, 'Bugünün özeti, yarına kalanlar ve kısa bir not.', l(6), satirli=False)
    return tel(g, 'Günlük rota', sag='⚙')


def hafta():
    pzt_t = 3 * 2 + sum(dk(m) for m in pzt[1]) + 90
    sal_t = len(sal[0]) * 2 + sum(dk(m) for m in sal_m) + 90
    oranlar = [(3 * 2 + sum(dk(m) for m in pzt[1]) + 45) / pzt_t, (len(sal[0]) * 2 + sum(dk(m) for m in okunan_sal)) / sal_t, 0, 0, 0, 0, None]
    g = (f'<div style="text-align:center;margin-bottom:12px"><span style="display:inline-flex;border:1px solid #8C9399;border-radius:20px;overflow:hidden">'
         f'<span style="padding:7px 22px">Gün</span><span style="background:#CFE3DA;padding:7px 22px;font-weight:700">Hafta</span></span></div>'
         f'<div style="background:{YESIL};border-radius:18px;padding:14px"><div style="color:{KREM};font-weight:800;font-size:16px">3. hafta · 21 Aralık – 27 Aralık</div>'
         f'<div style="color:rgba(247,241,227,.8);font-size:13px">{e(w3["t"])}</div></div><div style="height:10px"></div>')
    for i in range(7):
        o = oranlar[i]
        if i < 5: kn = ' · '.join(ad(k) for k in gun[i][0])
        elif i == 5: kn = 'Haftanın tekrarı: konulardan karışık soru'
        else: kn = 'Telafi ve haftalık değerlendirme'
        renk = GRI if o is None else (G_YESIL if o >= 1 else (MAVI if o > 0 else GRI))
        sinav = w3['s'][i] if i < 6 else None
        g += (f'<div style="background:#fff;border-radius:18px;border:{"2px solid " + ALTIN if i == 1 else "1px solid #173F331a"};padding:12px;margin-bottom:8px">'
              f'<div style="display:flex;align-items:center;gap:6px"><b style="flex:1;color:{YESIL if i == 1 else YAZI}">{GUNLER[i]}, {21 + i} Aralık{" · bugün" if i == 1 else ""}</b>'
              f'{etiket("Sınav " + str(sinav), YESIL) if sinav else ""}<b style="color:{renk}">{"—" if o is None else "%" + str(round(o * 100))}</b></div>'
              f'<div style="color:{SOLUK};font-size:13px;margin-top:4px">{e(kn)}</div>'
              f'<div style="background:#173F331a;border-radius:6px;height:8px;margin-top:8px"><div style="background:{renk};height:8px;border-radius:6px;width:{(o or 0) * 100}%"></div></div></div>')
    g += baslik_b('Haftanın sınavları') + ''.join(
        f'<span style="display:inline-block;border:1px solid #ccc;border-radius:8px;padding:5px 9px;margin:0 6px 6px 0;background:#fff">{s}</span>'
        for s in ['◔ Sınav 13 · 30/60', '○ Sınav 14', '○ Sınav 15', '○ Sınav 16', '○ Sınav 17', '○ Sınav 18'])
    g += baslik_b('Plan görevleri', 'Plan ekranındaki kutularla aynı') + '<div style="background:#fff;border-radius:18px;padding:6px 10px">' + ''.join(
        f'<div style="display:flex;gap:10px;padding:7px 0"><span style="font-size:17px;color:{G_YESIL if i == 0 else GRI}">{"☑" if i == 0 else "☐"}</span><div><div style="color:{YAZI}">{e(t)}</div>'
        f'{"<div style=color:" + SOLUK + ";font-size:12.5px>Biten sınav: 0 / 6</div>" if t.startswith("Sınav") else ""}</div></div>' for i, t in enumerate(w3['g'])) + '</div>'
    g += baslik_b('Geciken işler') + f'<div style="background:#fff;border-radius:18px;border:2px solid {ALTIN};padding:6px 0">' + satir('Sınav 13 · 31–60. sorular', 45, 0, 'Pazartesi gününden · bugün telafide') + '</div>'
    g += baslik_b('Önceki haftalardan kalan', 'Günlük rotaya karışmaz; istediğin zaman buradan aç')
    g += f'<div style="background:#fff;border-radius:18px;padding:14px;display:flex;justify-content:space-between"><b style="color:{YAZI}">5 madde okunmadı · 2 sınav bitmedi</b><span>⌄</span></div>'
    return tel(g, 'Günlük rota', sag='⚙')


def yanlislar():
    # bugünün konusundan gerçek bir hazır sınav sorusu (örnek olarak yanlış cevaplanmış gösterilir)
    sk = json.loads((C / 'soru_konu.json').read_text(encoding='utf-8'))
    dizin = [k['id'] for k in agac['konular']]
    hedef = sal[0][0]
    q = None
    for ni, n in enumerate(sk['n']):
        if n in (13, 14, 15, 16, 17, 18) or n >= 91: continue
        for i, x in enumerate(sk['s'][ni]):
            if x >= 0 and dizin[x] == hedef:
                qs = json.loads((C / f'sinav_{n:03d}.json').read_text(encoding='utf-8'))
                if qs[i].get('x'): q = (n, i, qs[i]); break
        if q: break
    n, i, s = q
    harf = 'ABCDE'
    yanlis = (s['c'] + 1) % len(s['s'])
    sec = ''.join(
        f'<div style="display:flex;gap:6px;border-radius:10px;padding:9px;margin-bottom:6px;background:{"#2E7D4F29" if k == s["c"] else ("#A8402F24" if k == yanlis else "#173F330d")}">'
        f'<b>{harf[k]})</b><span style="flex:1">{e(o)}</span>{"<span style=color:" + G_YESIL + ">✔</span>" if k == s["c"] else ("<span style=color:#A8402F>✖</span>" if k == yanlis else "")}</div>'
        for k, o in enumerate(s['s']))
    g = (f'<div style="font-weight:800;color:{YESIL};font-size:15px">1 / 2 yanlışın açıklamasına bakıldı</div><div style="color:{SOLUK};font-size:12.5px">Bir sorunun üstüne dokun: doğru cevap ve açıklama açılır.</div>'
         + baslik_b(e(ad(hedef)), '2 yanlış') +
         f'<div style="background:#fff;border-radius:18px;padding:12px 14px"><div style="font-weight:600;color:{YAZI}">{e(s["q"][:120])}…</div>'
         f'<div style="color:{G_YESIL};font-size:12.5px">Hazır sınav {n}, soru {i + 1} · açıklamasına bakıldı</div><div style="height:8px"></div>'
         f'<div style="line-height:1.4">{e(s["q"])}</div><div style="height:10px"></div>{sec}'
         f'<div style="font-weight:800;color:{G_YESIL};margin-top:6px">Doğru cevap: {harf[s["c"]]}) {e(s["s"][s["c"]])}</div>'
         f'<div style="margin-top:6px;line-height:1.4">Açıklama: {e(s["x"])}</div><div style="color:{YESIL};margin-top:6px">⎈ Konuyu aç</div></div>'
         f'<div style="background:#fff;border-radius:18px;border:2px solid {TURUNCU};padding:12px 14px;margin-top:8px"><div style="font-weight:600;color:{YAZI}">İkinci yanlış soru…</div>'
         f'<div style="color:{TURUNCU};font-size:12.5px">Madde testi · açmak için dokun</div></div>'
         f'<div style="background:{YESIL};color:#fff;border-radius:22px;text-align:center;padding:11px;margin-top:12px">↻ Yanlışlarım: yeniden çöz</div>')
    return tel(g, 'Bugünün yanlışları')


def gunsonu():
    t = lambda d, b: f'<div style="width:140px;background:#fff;border-radius:18px;padding:12px"><div style="font-size:22px;font-weight:800;color:{YESIL}">{d}</div><div style="color:{SOLUK};font-size:12.5px">{b}</div></div>'
    g = (f'<div style="font-size:18px;font-weight:800;color:{YESIL}">22 Aralık Salı</div><div style="display:flex;flex-wrap:wrap;gap:8px;margin-top:10px">'
         + t(f'%{round(oran * 100)}', 'rota') + t('1', 'okunan madde') + t('4', 'çözülen soru · 2 doğru') + t('2', 'tekrar edilen kart') + '</div>'
         + baslik_b('Yanlışların konuları') + etiket(f'{e(ad(sal[0][0]))} · 2', '#A8402F')
         + baslik_b('Yarına kalanlar', 'Bu hafta içinde telafi payıyla geri gelir')
         + '<div style="background:#fff;border-radius:18px;padding:8px 12px">' + ''.join(
             f'<div style="padding:4px 0">• {ADIM[a]}: {e(b)} ({sure(d * (1 - tt))})</div>' for a, b, d, tt in [x[:4] for x in telafi] + isler if tt < 1 and a != 6) + '</div>'
         + baslik_b('Kısa not', 'Bugün ne zorladı, yarın neye dikkat edeceksin?')
         + '<div style="background:#fff;border:1px solid #999;border-radius:14px;padding:12px;min-height:44px;color:#444">Kaza namazı sıralamasını yarın yeniden oku.</div>'
         + f'<div style="background:{YESIL};color:#fff;border-radius:22px;text-align:center;padding:13px;margin-top:14px">🌙 Günü kapat</div>')
    return tel(g, 'Gün sonu')


lab = lambda t: f'<div style="text-align:center;font-weight:800;margin-bottom:6px;font-size:14px">{t}</div>'
sayfa = lambda a, b: f'<div style="display:flex;gap:28px;justify-content:center;align-items:flex-start"><div>{a}</div><div>{b}</div></div>'
html = f'''<html><head><meta charset="utf-8"><style>*{{box-sizing:border-box}}body{{font-family:"DejaVu Sans","Noto Color Emoji",sans-serif;margin:0;color:#1e2430}}.s{{page-break-before:always}}</style></head><body>
<div style="padding:20px 30px"><h2 style="margin:0 0 4px">Rehber MBSTS · Akıllı günlük çalışma (B aşaması)</h2>
<div style="font-size:13px;margin-bottom:12px">Önizleme 3. haftanın salı gününü (22 Aralık 2026) gösterir. Günün konuları, maddeleri, sınavları ve süreler uygulamadaki hesapla aynıdır; <b>ilerleme durumu örnektir</b>
(pazartesinin sınavının ikinci yarısı geciken iş, salı: 1 madde okundu, 4 konu sorusu çözüldü). Uygulamada her şey senin kayıtlarından kendiliğinden hesaplanır. Yazı tipi telefondakinden farklıdır.</div>
{sayfa(lab("1 · Bugün sekmesi: en üstte günlük rota kartı") + bugun_sekmesi(), lab("2 · Günlük rota: özet, telafi, 1–2. adımlar") + gun1())}</div>
<div class="s" style="padding:20px 30px">{sayfa(lab("3 · Günlük rota: 3–6. adımlar") + gun2(), lab("4 · Hafta görünümü") + hafta())}</div>
<div class="s" style="padding:20px 30px">{sayfa(lab("5 · Yanlış analizi: doğru cevap ve açıklama") + yanlislar(), lab("6 · Gün sonu değerlendirmesi") + gunsonu())}</div>
</body></html>'''
(out / 'gunluk_rota.html').write_text(html, encoding='utf-8')


async def main():
    async with async_playwright() as p:
        b = await p.chromium.launch(executable_path='/usr/bin/google-chrome', args=['--allow-file-access-from-files'])
        pg = await b.new_page()
        await pg.goto((out / 'gunluk_rota.html').as_uri())
        await pg.wait_for_timeout(500)
        await pg.pdf(path=str(out / 'Rehber MBSTS Gunluk Rota Onizleme.pdf'), format='A4', landscape=False, print_background=True, scale=0.62)
        await b.close()

asyncio.run(main())
print(out / 'Rehber MBSTS Gunluk Rota Onizleme.pdf')
