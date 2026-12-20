# 8 ana alanın 3B görsellerinin uygulamadaki yerleri: alan listesi, alan sayfası, alana göre test, kapalı şema.
# python3 tool/pdf/alan_gorsel_onizleme.py /home/claude/out
import asyncio, html as H, json, pathlib, sys
from playwright.async_api import async_playwright

root = pathlib.Path(__file__).resolve().parents[2]
out = pathlib.Path(sys.argv[1]); out.mkdir(parents=True, exist_ok=True)
e = H.escape
C = root / 'assets/content'
ALAN = [  # content.dart sırası
    ('hadis', 'Hadis', 7, '#B9862F'), ('fikih', 'Fıkıh ve İlmihal', 20, '#A8402F'), ('kelam', 'Akaid ve Kelam', 7, '#3F7A3A'),
    ('kuran', "Kur'an Bilgisi", 7, '#2E5A93'), ('tefsir', 'Tefsir', 7, '#6A4C93'), ('siyer', 'Siyer ve İslam Tarihi', 7, '#0F5C63'),
    ('mezhep', 'Mezhepler Tarihi', 3, '#7A5A3A'), ('dinler', 'Dinler Tarihi', 2, '#5B6775'),
]
DOSYA = {a: (root / f'assets/categories/{"mezhepler" if a == "mezhep" else a}.png').as_uri() for a, *_ in ALAN}
ent = {}
for f in ['fikih', 'hadis', 'kelam', 'kuran', 'siyer']:
    for x in json.loads((C / f'{f}.json').read_text(encoding='utf-8')):
        ent.setdefault(x['a'], []).append(x)
sorular = json.loads((C / 'sorular.json').read_text(encoding='utf-8'))
mask = json.loads((C / 'maskeler.json').read_text(encoding='utf-8'))
semalar = list(mask.values())

css = '''<style>body{font-family:"DejaVu Sans","Noto Color Emoji",sans-serif;margin:0;color:#1e2430;font-size:12px}
.tel{width:380px;height:780px;background:#F7F5F0;border-radius:22px;border:8px solid #222;overflow:hidden;page-break-inside:avoid}
.bar{padding:14px 14px 8px;font-weight:800;font-size:18px}.ic{padding:0 12px}
.tile{background:#fff;border-radius:12px;display:flex;align-items:center;margin-bottom:8px;overflow:hidden;box-shadow:0 1px 2px #0002;height:80px}
.tile .s{width:8px;height:80px}.tile img{width:64px;height:64px;object-fit:contain;margin:0 10px 0 8px}
.tile b{font-size:15px}.tile small{display:block;font-size:11px;margin:2px 0 5px}.pb{height:5px;border-radius:4px}
.lt{display:flex;align-items:center;gap:12px;padding:6px 4px}.lt b{display:block;font-size:14px;font-weight:500}.lt small{color:#555}
.card{background:#fff;border-radius:12px;padding:6px 8px;margin-bottom:6px;box-shadow:0 1px 2px #0002}
.baslik{margin:12px 0 0;border-radius:16px;padding:6px 14px 6px 4px;display:flex;align-items:center;gap:8px}
.grp{font-size:11px;letter-spacing:1px;font-weight:800;margin:14px 4px 4px}
.mad{background:#fff;border-radius:10px;padding:8px 10px;margin-bottom:5px;font-size:12px}
.sayfa{page-break-before:always}</style>'''


def tel(baslik, icerik, renk=None):
    st = f'background:{renk};color:#fff' if renk else ''
    return f'<div class="tel"><div class="bar" style="{st}">{e(baslik)}</div><div class="ic">{icerik}</div></div>'


liste = '<div style="font-size:20px;font-weight:800;margin:4px 2px 10px">Alanlar</div>'
for a, ad, n, r in ALAN:
    m = len(ent.get(a, []))
    liste += (f'<div class="tile"><div class="s" style="background:{r}"></div><img src="{DOSYA[a]}"><div style="flex:1">'
              f'<b>{e(ad)}</b><small>{n} soru · {m} madde · 0 okundu</small><div class="pb" style="background:{r}20"></div></div>'
              '<span style="margin-right:8px">›</span></div>')

fk = ent['fikih']
gruplar = {}
for x in fk:
    gruplar.setdefault(x['g'], []).append(x)
alan = (f'<div class="baslik" style="background:#A8402F14"><img src="{DOSYA["fikih"]}" style="width:112px;height:112px;object-fit:contain">'
        f'<div><div style="font-size:16px;font-weight:800;color:#A8402F">Sınavda 20 soru</div><div style="font-size:13px;margin-top:4px">{len(fk)} madde · {len(gruplar)} bölüm</div></div></div>')
for g, l in list(gruplar.items())[:2]:
    alan += f'<div class="grp" style="color:#A8402F">{e(g.upper())}</div>' + ''.join(f'<div class="mad"><b>{e(x["t"])}</b></div>' for x in l[:4])

test = '<div style="font-weight:800;margin:6px 4px 6px">Alana göre test</div>'
for a, ad, n, r in ALAN:
    k = sum(1 for q in sorular if q['a'] == a)
    if k:
        test += f'<div class="lt"><img src="{DOSYA[a]}" style="width:48px;height:48px;object-fit:contain"><div><b>{e(ad)}</b><small>{k} soru</small></div></div>'

ad_of = {a: ad for a, ad, *_ in ALAN}
sema = '<div style="font-size:13px;line-height:1.4;margin:4px 2px 10px">Şemadaki terimler kapalı gelir. Kutuyu aklından söyle, sonra aç.</div>'
for s in semalar[:8]:
    a = s.get('a') or s.get('area') or 'hadis'
    sema += (f'<div class="card" style="display:flex;gap:10px;align-items:center"><img src="{DOSYA.get(a, DOSYA["hadis"])}" style="width:44px;height:44px;object-fit:contain">'
             f'<div style="flex:1"><b style="font-size:13px">{e(s.get("t") or s.get("title") or "")}</b><div style="font-size:11px;color:#555">{e(ad_of.get(a, ""))} · {len(s.get("m") or [])} kutu · 0 bildim</div></div>›</div>')

esle = ''.join(f'<div style="text-align:center;width:120px"><img src="{DOSYA[a]}" style="width:110px;height:110px;object-fit:contain"><div style="font-weight:700">{e(ad)}</div>'
               f'<div style="font-size:10px;color:#666">{"mezhepler" if a == "mezhep" else a}.png</div></div>' for a, ad, *_ in ALAN)

html = f'''<html><head><meta charset="utf-8">{css}</head><body>
<div style="padding:22px 30px">
<h2 style="margin:0 0 6px">Rehber MBSTS · 8 ana alanın 3B görselleri</h2>
<div style="font-size:12.5px;margin-bottom:10px">Görseller kırpılmadan, oranları ve şeffaf zeminleri korunarak gösteriliyor. Ekranlar uygulamanın gerçek verisiyle çizildi; telefonda yazı tipine göre biraz değişebilir.</div>
<div style="display:flex;flex-wrap:wrap;gap:10px;justify-content:center;margin-bottom:14px">{esle}</div>
<div style="display:flex;gap:30px;justify-content:center">
<div><div style="text-align:center;font-weight:800;margin-bottom:6px">1 · Konular sekmesi: alan listesi</div>{tel("Konular", liste)}</div>
<div><div style="text-align:center;font-weight:800;margin-bottom:6px">2 · Alan sayfası: Fıkıh ve İlmihal</div>{tel("Fıkıh ve İlmihal", alan, "#A8402F")}</div>
</div></div>
<div class="sayfa" style="padding:22px 30px"><div style="display:flex;gap:30px;justify-content:center">
<div><div style="text-align:center;font-weight:800;margin-bottom:6px">3 · Sınav › Alana göre test</div>{tel("Testler", test)}</div>
<div><div style="text-align:center;font-weight:800;margin-bottom:6px">4 · Hafıza › Kapalı şema</div>{tel("Kapalı şema", sema)}</div>
</div></div></body></html>'''
(out / 'alan_gorsel_onizleme.html').write_text(html, encoding='utf-8')


async def main():
    async with async_playwright() as p:
        b = await p.chromium.launch(executable_path='/usr/bin/google-chrome', args=['--allow-file-access-from-files'])
        pg = await b.new_page()
        await pg.goto((out / 'alan_gorsel_onizleme.html').as_uri())
        await pg.wait_for_timeout(500)
        await pg.pdf(path=str(out / 'Rehber MBSTS Alan Gorselleri.pdf'), format='A4', landscape=True, print_background=True, scale=0.62)
        await b.close()

asyncio.run(main())
print(out / 'Rehber MBSTS Alan Gorselleri.pdf')
