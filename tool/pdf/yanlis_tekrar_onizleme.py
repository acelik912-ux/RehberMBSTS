# C aşaması önizlemesi: konu testi (eşleşen konu, atlama, kayıt), Yanlışlarım (konu testi kaynağı),
# günlük rotada akıllı tekrar adımı, yanlış tekrarı ekranı ve 1–3–7 gün akışı.
# Sorular gerçek (hazır sınav 20); ilerleme ve tarihler ÖRNEKTİR.
# python3 tool/pdf/yanlis_tekrar_onizleme.py /home/claude/out
import asyncio, html as H, json, pathlib, sys
from playwright.async_api import async_playwright

root = pathlib.Path(__file__).resolve().parents[2]
out = pathlib.Path(sys.argv[1]); out.mkdir(parents=True, exist_ok=True)
e = H.escape
C = root / 'assets/content'
agac = json.loads((C / 'konu_agaci.json').read_text(encoding='utf-8'))
sk = json.loads((C / 'soru_konu.json').read_text(encoding='utf-8'))
dizin = [k['id'] for k in agac['konular']]
K = {k['id']: k for k in agac['konular']}
ALAN_RENK = {'hadis': '#B9862F', 'fikih': '#A8402F', 'kelam': '#3F7A3A', 'kuran': '#2E5A93', 'tefsir': '#6A4C93', 'siyer': '#0F5C63', 'mezhep': '#7A5A3A', 'dinler': '#5B6775'}
ALAN_AD = {a['id']: a['ad'] for a in agac['alanlar']}
YESIL, KREM, ALTIN, G_YESIL, MAVI, GRI, YAZI, SOLUK, KIRMIZI = '#173F33', '#F7F1E3', '#C59A2E', '#2E7D4F', '#2F6FD0', '#8C9399', '#1E2A26', '#5E6B66', '#A8402F'
HARF = 'ABCDE'

ni = sk['n'].index(20)
s20 = json.loads((C / 'sinav_020.json').read_text(encoding='utf-8'))
secim = [(i, dizin[x]) for i, x in enumerate(sk['s'][ni]) if x >= 0 and s20[i].get('x')]
(i1, k1), (i2, k2) = secim[0], secim[3]
q1, q2 = s20[i1], s20[i2]


def tel(govde, baslik, bg='#F7F5F0', bar='#DDE9EA', fg='#1e2430'):
    return (f'<div style="width:360px;border:10px solid #222;border-radius:30px;overflow:hidden;background:{bg};font-size:14px">'
            f'<div style="background:{bar};color:{fg};padding:16px 14px;font-weight:700;font-size:18px">← {e(baslik)}</div>'
            f'<div style="padding:14px 16px 18px">{govde}</div></div>')


def secenekler(q, secilen=None):
    renk = ALAN_RENK[K[k1]['a']]
    h = ''
    for k, o in enumerate(q['s']):
        bg = '#ECEFEF'
        if secilen is not None:
            if k == q['c']: bg = '#3F7A3A40'
            elif k == secilen: bg = '#A8402F40'
        h += (f'<div style="background:{bg};border-radius:12px;padding:12px;margin-bottom:8px;display:flex;gap:12px;align-items:center">'
              f'<span style="width:26px;height:26px;border-radius:13px;background:{renk};color:#fff;font-size:12px;display:flex;align-items:center;justify-content:center">{HARF[k]}</span>'
              f'<span style="font-size:15px">{e(o)}</span></div>')
    return h


def konu_testi(q, i, konu, cevap=None):
    renk = ALAN_RENK[K[konu]['a']]
    g = (f'<div style="color:{renk};font-weight:700;font-size:12.5px">Hazır sınav 20, soru {i + 1}</div>'
         f'<div style="color:{YESIL};font-weight:600;font-size:12.5px;margin-top:4px">⎈ Eşleşen konu: {e(K[konu]["ad"])}</div>'
         f'<div style="font-size:17px;font-weight:600;line-height:1.45;margin:8px 0 14px">{e(q["q"])}</div>' + secenekler(q, cevap))
    if cevap is None:
        g += f'<div style="text-align:right;color:{YESIL};font-weight:600;margin-top:2px">⏭ Konu uyuşmuyor, atla</div>'
    else:
        g += (f'<div style="background:{renk}1a;border-radius:12px;padding:12px;margin-top:4px"><b>Doğru cevap: {HARF[q["c"]]}) {e(q["s"][q["c"]])}</b>'
              f'<div style="margin-top:4px;line-height:1.4">{e(q["x"])}</div></div>'
              f'<div style="background:#0F5C63;color:#fff;border-radius:22px;text-align:center;padding:11px;margin-top:12px">Sonraki soru</div>'
              f'<div style="font-size:12px;color:{SOLUK};margin-top:10px;border-top:1px dashed #bbb;padding-top:8px">Kaydedilen: soru s:20:{i}, cevap {HARF[cevap]}, yanlış, bugün · '
              f'sınavın kendi cevaplarına yazılmadı · Yanlışlarım\'a “Konu testi” kaynağıyla girdi · yarın yeniden sorulacak</div>')
    return tel(g, f'{K[konu]["ad"]} · 1/10')


def yanlislarim():
    alan = ALAN_AD[K[k1]['a']]
    renk = ALAN_RENK[K[k1]['a']]
    cip = lambda t, on=False: f'<span style="display:inline-block;border:1px solid #bbb;border-radius:8px;padding:5px 10px;margin:0 6px 6px 0;background:{"#CFE3DA" if on else "#fff"}">{t}</span>'
    g = ('<div style="line-height:1.4">Testte, denemede ve ÖSYM tarzı sınavlarda yanlış yaptığın ya da boş bıraktığın sorular. Yeniden çözüp doğru bilince listeden çıkar.</div><div style="height:8px"></div>'
         + cip('Hepsi · 14') + cip('Test ve deneme · 3') + cip('ÖSYM tarzı · 9') + cip('Konu testi · 2', True)
         + '<div style="background:#0F5C63;color:#fff;border-radius:22px;text-align:center;padding:10px;margin:6px 0 10px">↻ Yeniden çöz (2 soru)</div>'
         f'<div style="background:#fff;border-radius:12px;padding:12px;box-shadow:0 1px 3px #0002"><div style="color:{renk};font-weight:700;font-size:12.5px">{e(alan)} · Konu testi · Sınav 20, {i1 + 1}. soru</div>'
         f'<div style="font-size:15.5px;font-weight:600;line-height:1.4;margin:6px 0">{e(q1["q"])}</div>'
         f'<div style="color:#C62828;font-weight:600">Senin cevabın: {HARF[(q1["c"] + 1) % 5]}) {e(q1["s"][(q1["c"] + 1) % 5])}</div>'
         f'<div style="color:#2E7D32;font-weight:700">Doğru: {HARF[q1["c"]]}) {e(q1["s"][q1["c"]])}</div>'
         f'<div style="font-size:13.5px;line-height:1.4;margin-top:4px">{e(q1["x"])}</div>'
         f'<div style="text-align:right;color:#0F5C63;margin-top:6px">✓ Öğrendim, çıkar</div></div>'
         f'<div style="background:#fff;border-radius:12px;padding:12px;margin-top:8px;box-shadow:0 1px 3px #0002"><div style="color:{renk};font-weight:700;font-size:12.5px">{e(alan)} · Sınav 4 · 12. soru · konu testinde de yanlış</div>'
         f'<div style="color:{SOLUK};margin-top:4px">Aynı soru hem sınavda hem konu testinde yanlış: tek kayıt, iki kaynak birlikte yazılır.</div></div>')
    return tel(g, 'Yanlışlarım')


def rota():
    ring = lambda o: (f'<svg width="104" height="104"><circle cx="52" cy="52" r="47" fill="none" stroke="rgba(255,255,255,.2)" stroke-width="10"/>'
                      f'<circle cx="52" cy="52" r="47" fill="none" stroke="{ALTIN}" stroke-width="10" stroke-linecap="round" stroke-dasharray="{3.1416 * 94 * o} 999" transform="rotate(-90 52 52)"/>'
                      f'<text x="52" y="58" text-anchor="middle" fill="#fff" font-weight="800" font-size="24">%{round(o * 100)}</text></svg>')
    satir = lambda ik, r, t, sag, alt='': (f'<div style="display:flex;gap:10px;align-items:center;padding:7px 8px"><span style="color:{r};font-size:17px">{ik}</span>'
                                           f'<div style="flex:1;color:{YAZI}">{t}{f"<div style=font-size:12px;color:{SOLUK}>{alt}</div>" if alt else ""}</div><span style="color:{SOLUK};font-size:12.5px">{sag}</span></div>')
    k5 = (f'<div style="background:#fff;border-radius:18px;border:2px solid {MAVI};padding:14px 14px 10px;margin-bottom:10px">'
          f'<div style="display:flex;gap:12px"><span style="width:36px;height:36px;border-radius:18px;background:{MAVI}29;color:{MAVI};display:flex;align-items:center;justify-content:center;font-weight:800">5</span>'
          f'<div style="flex:1"><div style="font-weight:800;font-size:16px;color:{YAZI}">🗂️ Akıllı tekrar</div>'
          f'<div style="color:{SOLUK};font-size:13px;margin-top:3px">8 tekrar kartı · 6 yanlış sorusunun tekrarı. Yanlış sorular 1 gün sonra, yine yanlışsa 3 ve 7 gün sonra sorulur; doğru cevap döngüyü bitirir. Konular: {e(K[k1]["ad"])}, {e(K[k2]["ad"])}, Namaz.</div></div></div>'
          f'<div style="margin:10px 0 4px"><span style="background:#5E6B661f;color:{SOLUK};border-radius:20px;padding:3px 9px;font-size:12px;font-weight:700">⏱ ~13 dk</span> '
          f'<span style="background:{MAVI}1f;color:{MAVI};border-radius:20px;padding:3px 9px;font-size:12px;font-weight:700">Sürüyor</span></div>'
          + satir('◔', MAVI, '8 tekrar kartı', '3 dk') + satir('◔', MAVI, '6 yanlış sorusunun tekrarı', '5 dk')
          + f'<div style="text-align:right;margin-top:6px"><span style="background:#DCE8E2;color:{YESIL};border-radius:18px;padding:7px 14px;font-weight:700">→ Devam et</span></div></div>')
    g = (f'<div style="background:linear-gradient(135deg,{YESIL},#24584A);border-radius:22px;padding:16px;display:flex;gap:16px;align-items:center">{ring(0.46)}'
         f'<div style="color:#fff"><div style="color:{KREM};font-size:17px;font-weight:800">23 Aralık Çarşamba</div><div style="color:rgba(247,241,227,.7);font-size:12.5px">3. hafta</div>'
         f'<div style="margin-top:8px;font-weight:600">Tamamlanan: 1 sa 17 dk</div><div style="font-weight:600">Kalan: 1 sa 31 dk</div><div style="color:rgba(247,241,227,.7);font-size:12.5px">Hedef: 3 sa</div></div></div>'
         f'<div style="margin:18px 4px 8px;font-size:17px;font-weight:800;color:{YESIL}">Bugünün adımları</div>'
         f'<div style="background:#fff;border-radius:18px;padding:12px 14px;margin-bottom:10px;color:{SOLUK}">1–4. adımlar …</div>' + k5)
    return tel(g, 'Günlük rota', bg=KREM, bar=YESIL, fg='#fff')


def tekrar_ekrani():
    renk = ALAN_RENK[K[k2]['a']]
    g = (f'<div style="color:{renk};font-weight:700;font-size:12.5px">Hazır sınav 20, soru {i2 + 1}</div>'
         f'<div style="color:{YESIL};font-weight:600;font-size:12.5px;margin-top:4px">⎈ Eşleşen konu: {e(K[k2]["ad"])}</div>'
         f'<div style="font-size:17px;font-weight:600;line-height:1.45;margin:8px 0 14px">{e(q2["q"])}</div>' + secenekler(q2, q2['c'])
         + f'<div style="background:{renk}1a;border-radius:12px;padding:12px;margin-top:4px"><b>Doğru!</b><div style="margin-top:4px;line-height:1.4">{e(q2["x"])}</div></div>'
         f'<div style="font-size:12px;color:{SOLUK};margin-top:10px;border-top:1px dashed #bbb;padding-top:8px">Zamanı gelen tekrar doğru çözüldü → bu sorunun tekrar döngüsü tamamlandı. Atlama düğmesi tekrar ekranında yok.</div>')
    return tel(g, 'Yanlış tekrarı · 2/6')


def akis():
    gun = lambda t, alt, r: (f'<div style="flex:1;background:#fff;border:2px solid {r};border-radius:14px;padding:10px;text-align:center">'
                             f'<div style="font-weight:800;color:{r}">{t}</div><div style="font-size:12px;color:{SOLUK};margin-top:4px">{alt}</div></div>')
    ok = f'<div style="align-self:center;font-size:20px;color:{GRI}">→</div>'
    satir1 = (gun('1. gün', 'Konu testinde yanlış<br>plan: yarın', KIRMIZI) + ok + gun('2. gün', 'Tekrar: yine yanlış<br>→ 3 gün sonra', KIRMIZI) + ok
              + gun('5. gün', 'Tekrar: yine yanlış<br>→ 7 gün sonra', KIRMIZI) + ok + gun('12. gün', 'Tekrar: doğru<br>→ döngü tamam', G_YESIL))
    satir2 = (gun('1. gün', 'Sınavda boş bırakıldı<br>plan: yarın', KIRMIZI) + ok + gun('2. gün', 'Tekrar: doğru<br>→ döngü tamam', G_YESIL))
    return (f'<div style="width:760px"><h3 style="margin:0 0 6px;color:{YESIL}">Yanlış tekrarı: örnek akış</h3>'
            f'<div style="font-size:13px;margin-bottom:10px;line-height:1.45">Yanlış ya da boş bırakılan her soru (hazır sınav, konu testi, madde testi, deneme) bir tekrar planı açar. '
            f'Plan günü gelince soru günlük rotanın 5. adımında yeniden sorulur. Zamanı gelmeden aynı soruyu bilerek çözmek planı değiştirmez; aynı soru için ikinci plan açılmaz. '
            f'Döngüsü biten soru yeniden yanlış yapılırsa aynı kayıtta yeni döngü başlar. Uygulamayla gelen birikmiş yanlışlar ilk açılışta günde en fazla 15 tane olacak şekilde sıraya girer.</div>'
            f'<div style="font-weight:700;margin:6px 0">Örnek 1 · üç kez yanlış, sonra doğru</div><div style="display:flex;gap:8px">{satir1}</div>'
            f'<div style="font-weight:700;margin:14px 0 6px">Örnek 2 · ilk tekrarda doğru</div><div style="display:flex;gap:8px;width:380px">{satir2}</div>'
            f'<table style="margin-top:16px;border-collapse:collapse;font-size:13px;width:100%"><tr style="background:{YESIL};color:#fff"><th style="padding:6px;text-align:left">Durum</th><th style="padding:6px;text-align:left">Zamanı gelince doğru</th><th style="padding:6px;text-align:left">Zamanı gelince yanlış</th></tr>'
            f'<tr><td style="padding:6px;border-bottom:1px solid #ddd">İlk yanlıştan sonra (1 gün)</td><td style="padding:6px;border-bottom:1px solid #ddd">Döngü tamam</td><td style="padding:6px;border-bottom:1px solid #ddd">3 gün sonra</td></tr>'
            f'<tr><td style="padding:6px;border-bottom:1px solid #ddd">3 günlük aralıkta</td><td style="padding:6px;border-bottom:1px solid #ddd">Döngü tamam</td><td style="padding:6px;border-bottom:1px solid #ddd">7 gün sonra</td></tr>'
            f'<tr><td style="padding:6px">7 günlük aralıkta</td><td style="padding:6px">Döngü tamam</td><td style="padding:6px">7 gün sonra (yine)</td></tr></table></div>')


lab = lambda t: f'<div style="text-align:center;font-weight:800;margin-bottom:6px;font-size:14px">{t}</div>'
sayfa = lambda a, b: f'<div style="display:flex;gap:28px;justify-content:center;align-items:flex-start"><div>{a}</div><div>{b}</div></div>'
html = f'''<html><head><meta charset="utf-8"><style>*{{box-sizing:border-box}}body{{font-family:"DejaVu Sans","Noto Color Emoji",sans-serif;margin:0;color:#1e2430}}.s{{page-break-before:always}}</style></head><body>
<div style="padding:20px 30px"><h2 style="margin:0 0 4px">Rehber MBSTS · Konu soruları ve akıllı yanlış tekrarı (C aşaması)</h2>
<div style="font-size:13px;margin-bottom:12px">Sorular gerçek (hazır sınav 20, konu eşlemesi uygulamadaki gibi); cevaplar, sayılar ve tarihler <b>örnektir</b>. HTML taslak; telefondaki yazı tipi ve boyutlar biraz farklıdır.</div>
{sayfa(lab("1 · Konu testi: eşleşen konu ve atlama düğmesi") + konu_testi(q1, i1, k1), lab("2 · Yanlış cevap: doğru cevap, açıklama, kayıt") + konu_testi(q1, i1, k1, (q1["c"] + 1) % 5))}</div>
<div class="s" style="padding:20px 30px">{sayfa(lab("3 · Yanlışlarım: “Konu testi” kaynağı, tek kayıt") + yanlislarim(), lab("4 · Günlük rota: 5. adımda bugünün yanlış tekrarları") + rota())}</div>
<div class="s" style="padding:20px 30px">{sayfa(lab("5 · Yanlış tekrarı ekranı") + tekrar_ekrani(), "")}<div style="height:24px"></div><div style="display:flex;justify-content:center">{akis()}</div></div>
</body></html>'''
(out / 'yanlis_tekrar.html').write_text(html, encoding='utf-8')


async def main():
    async with async_playwright() as p:
        b = await p.chromium.launch(executable_path='/usr/bin/google-chrome', args=['--allow-file-access-from-files'])
        pg = await b.new_page()
        await pg.goto((out / 'yanlis_tekrar.html').as_uri())
        await pg.wait_for_timeout(500)
        await pg.pdf(path=str(out / 'Rehber MBSTS Yanlis Tekrari Onizleme.pdf'), format='A4', print_background=True, scale=0.62)
        await b.close()

asyncio.run(main())
print(out / 'Rehber MBSTS Yanlis Tekrari Onizleme.pdf')
