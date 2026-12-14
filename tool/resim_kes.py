#!/usr/bin/env python3
"""Gemini'nin ürettiği çıkartma (sticker) görsellerini kartlara böler, beyaz arka planı siler
ve assets/dil_resim/<anahtar>.webp olarak kaydeder (arka plansız).

Kullanım:
  python3 tool/resim_kes.py --sayfa <ilk-kart-no> <sayfa.jpg> [--atla 14,15] [--onizle cikti.png]
        # 20'li (4 sütun x 5 satır) sayfa: kartlar uygulamadaki sırayla numaralı (Kart 1 … 1085).
        # Çizimler soldan sağa, yukarıdan aşağı okunur; satır sayısı/sütun sayısı kendiliğinden bulunur.
        # --atla: fazladan çizilmiş resimlerin okuma sırasındaki numarası (1'den başlar), atlanır.
        # --ata 224:5  → 224. karta sayfadaki 5. çizim konur (yanlış sıradaki çizimi düzeltmek için)
        # --bos 225    → bu kartlar görselsiz kalır (çizim hatalı; yeniden istenecek)
  python3 tool/resim_kes.py --hikaye <resim> [--onizle x.png]   # hikâye kapakları: çizimler sırayla content/dil_hikaye.txt'deki hikâyelere (h_<id>)
  python3 tool/resim_kes.py --kartlar 8,225,228 <resim> [--onizle x.png]   # dağınık kartlar: çizimler okuma sırasıyla bu kartlara
  python3 tool/resim_kes.py <görsel-no|set-id> <gorsel.jpg|png>   # 9'lu (3x3) görsel, ör. 12 gorsel.png ya da r-f6 gorsel.png
  python3 tool/resim_kes.py --tek <anahtar> <resim>         # tek bir kartın görselini koy
  python3 tool/resim_kes.py --liste [ilk] [son]              # kart numarası → anahtar → Türkçe
Sonra: python3 tool/build_content.py
"""
import json, pathlib, sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy import ndimage

ROOT = pathlib.Path(__file__).resolve().parents[1]
OUT = ROOT / 'assets/dil_resim'
BOY = 512          # 9'lu görsellerde kart boyu
SAYFA_EN_BUYUK = 360  # sayfa modunda kart en fazla bu boyda (büyütme yapılmaz)


def kartlar():
    """Uygulamadaki kart sırası: [(no, anahtar, türkçe)]; Görsel istemleri listesiyle aynı sıra."""
    gs = json.loads((ROOT / 'assets/content/dil.json').read_text(encoding='utf-8'))['gs']
    out = []
    for s in gs:
        for k, w in zip(s['k'], s['w']):
            out.append((len(out) + 1, k, w))
    return out


def set_anahtarlari(set_id):
    if set_id.lstrip('g').isdigit():
        gs = json.loads((ROOT / 'assets/content/dil.json').read_text(encoding='utf-8'))['gs']
        no = int(set_id.lstrip('g'))
        if not 1 <= no <= len(gs):
            raise SystemExit(f'görsel numarası 1–{len(gs)} olmalı')
        return gs[no - 1]['k']
    keys, cur = [], None
    for ln in (ROOT / 'content/resimli.txt').read_text(encoding='utf-8').splitlines():
        ln = ln.strip()
        if ln.startswith('@set '):
            cur = ln[5:].split('|')[0].strip()
        elif ln and not ln.startswith('#') and cur == set_id:
            keys.append(ln.split('|')[0].strip())
    if not keys:
        raise SystemExit(f'{set_id}: anahtar bulunamadı')
    return keys


def zemin_maskesi(a, esik=None):
    """Kenara bağlı, zemin rengine yakın pikseller (arka plan) True.

    Çıkartmaların beyaz kenarını, dışındaki ince gri kesim çizgisi zeminden ayırır; bu yüzden
    yalnız zemine çok yakın (açık, renksiz) pikseller 4-komşulukla doldurulur.
    """
    kose = np.array([a[2, 2], a[2, -3], a[-3, 2], a[-3, -3]], dtype=float)
    zemin = np.median(kose, axis=0)
    if esik is None:
        yakin = np.abs(a.astype(float) - zemin).max(axis=2) < 26
    else:
        mn, mx = a.min(axis=2).astype(int), a.max(axis=2).astype(int)
        yakin = (mn >= esik) & (mx - mn <= 10)
    etiket, _ = ndimage.label(yakin)
    kenar = set(np.unique(np.concatenate([etiket[0], etiket[-1], etiket[:, 0], etiket[:, -1]]))) - {0}
    arka = np.isin(etiket, list(kenar))
    # zeminde kalan JPEG benekleri (küçük adacıklar) da arka plan
    on_et, n = ndimage.label(~arka)
    if n:
        alan = ndimage.sum(np.ones_like(on_et), on_et, index=np.arange(1, n + 1))
        kucuk = np.where(alan < 40)[0] + 1
        arka |= np.isin(on_et, kucuk)
    return arka


def bantlar(dolu, n=3):
    """Doluluk profilinden n bant; bulunamazsa eşit böler."""
    L = len(dolu)
    seg, bas = [], None
    for i, v in enumerate(list(dolu) + [False]):
        if v and bas is None:
            bas = i
        elif not v and bas is not None:
            seg.append([bas, i])
            bas = None
    seg = [s for s in seg if s[1] - s[0] > L * 0.005]  # yalnız kırıntıları at; küçük nesneler komşusuyla birleşir
    while len(seg) > n:  # en yakın iki parçayı birleştir
        j = min(range(len(seg) - 1), key=lambda k: seg[k + 1][0] - seg[k][1])
        seg[j] = [seg[j][0], seg[j + 1][1]]
        del seg[j + 1]
    if len(seg) == n:
        return [(s[0], s[1]) for s in seg]
    return [(round(L * k / n), round(L * (k + 1) / n)) for k in range(n)]


def kart(rgb, arka, boy=BOY, buyutme=True, en_az=0):
    """Bir hücreyi kare, arka plansız resme çevirir."""
    on = ~arka
    ys, xs = np.where(on)
    if len(xs) == 0:
        raise SystemExit('boş hücre')
    y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    alfa = np.where(on[y0:y1, x0:x1], 255, 0).astype(np.uint8)
    # kenarı yumuşat: zemine değen kenar pikselleri yarı saydam
    kenar = on[y0:y1, x0:x1] & ~ndimage.binary_erosion(on[y0:y1, x0:x1])
    alfa[kenar] = 170
    rgba = np.dstack([rgb[y0:y1, x0:x1], alfa])
    im = Image.fromarray(rgba, 'RGBA')
    m = max(im.size)
    pay = max(round(m * 0.06), (en_az - m) // 2)  # çok küçük çizim küçük kalsın ("az" gibi)
    tuval = Image.new('RGBA', (m + 2 * pay, m + 2 * pay), (255, 255, 255, 0))
    tuval.paste(im, (pay + (m - im.width) // 2, pay + (m - im.height) // 2))
    hedef = boy if buyutme else min(boy, tuval.width)
    return tuval if tuval.width == hedef else tuval.resize((hedef, hedef), Image.LANCZOS)


def bol(yol, adet=9):
    a = np.array(Image.open(yol).convert('RGB'))
    arka = zemin_maskesi(a)
    on = ~arka
    satir_sayisi = (adet + 2) // 3
    satirlar = bantlar(on.mean(axis=1) > 0.004, satir_sayisi)
    hucreler = []
    for si, (y0, y1) in enumerate(satirlar):
        n = min(3, adet - 3 * si)
        kol = bantlar(on[y0:y1].mean(axis=0) > 0.004, n)
        for (x0, x1) in kol:
            hucreler.append(kart(a[y0:y1, x0:x1], arka[y0:y1, x0:x1]))
    return hucreler


def sayfa_cizimleri(a, arka):
    """Sayfadaki çizimleri okuma sırasıyla döndürür: [(y0,y1,x0,x1, maske)]."""
    on = ~arka
    # satırlar: yatay doluluk profilindeki boşluklar
    dolu = on.mean(axis=1) > 0.002
    seg, bas = [], None
    for i, v in enumerate(list(dolu) + [False]):
        if v and bas is None:
            bas = i
        elif not v and bas is not None:
            seg.append([bas, i])
            bas = None
    birlesik = []
    for s in seg:  # 10 px'ten dar boşluk aynı satır
        if birlesik and s[0] - birlesik[-1][1] < 10:
            birlesik[-1][1] = s[1]
        else:
            birlesik.append(s)
    satirlar = [s for s in birlesik if s[1] - s[0] > 25]
    etiket, n = ndimage.label(on, structure=np.ones((3, 3)))
    nesneler = ndimage.find_objects(etiket)
    cizimler = []
    for (sy0, sy1) in satirlar:
        parcalar = []
        for i, sl in enumerate(nesneler):
            if sl is None:
                continue
            cy = (sl[0].start + sl[0].stop) / 2
            if sy0 <= cy < sy1:
                parcalar.append([sl[1].start, sl[1].stop, sl[0].start, sl[0].stop, [i + 1]])
        parcalar.sort()
        grup = []
        for p in parcalar:  # yan yana (≤12 px) ya da üst üste binen parçalar tek çizim
            if grup and p[0] - grup[-1][1] <= 12:
                g = grup[-1]
                g[1] = max(g[1], p[1]); g[2] = min(g[2], p[2]); g[3] = max(g[3], p[3]); g[4] += p[4]
            else:
                grup.append(p)
        for x0, x1, y0, y1, ids in grup:
            m = np.isin(etiket[y0:y1, x0:x1], ids)
            cizimler.append((y0, y1, x0, x1, m))
    return cizimler, [len([c for c in cizimler if sy0 <= (c[0] + c[1]) / 2 < sy1]) for sy0, sy1 in satirlar]


def sayfa(ilk, yol, atla=(), onizle=None, ata=None, bos=(), nolar=None, liste=None):
    liste = liste or kartlar()
    a = np.array(Image.open(yol).convert('RGB'))
    arka = zemin_maskesi(a, esik=247)
    cizimler, satir_sayilari = sayfa_cizimleri(a, arka)
    secili = [c for i, c in enumerate(cizimler, 1) if i not in atla]
    kalan = liste[ilk - 1:] if nolar is None else [liste[n - 1] for n in nolar]
    adet = min(20 if nolar is None else len(nolar), len(kalan))
    print(f'{yol}: {len(cizimler)} çizim, satırlar {satir_sayilari}; kart ' + (f'{ilk}–{ilk + adet - 1}' if nolar is None else ','.join(map(str, nolar))))
    if len(secili) != adet:
        print(f'  UYARI: {len(secili)} çizim var, {adet} kart bekleniyordu (fazlaysa --atla ile çıkar)')
    eslesme = dict(zip([no for no, _, _ in kalan[:adet]], secili))
    for no, ci in (ata or {}).items():
        eslesme[no] = cizimler[ci - 1]
    sonuc = []
    for no, k, w in kalan[:adet]:
        if no in bos or no not in eslesme:
            for eski in OUT.glob(f'{k}.*'):
                if not onizle:
                    eski.unlink()
            print(f'  görselsiz bırakıldı: {no} {w}')
            continue
        y0, y1, x0, x1, m = eslesme[no]
        im = kart(a[y0:y1, x0:x1], ~m, boy=SAYFA_EN_BUYUK, buyutme=False, en_az=160)
        sonuc.append((no, k, w, im))
    if onizle:
        onizleme(sonuc, onizle)
        return
    OUT.mkdir(parents=True, exist_ok=True)
    for no, k, w, im in sonuc:
        for eski in OUT.glob(f'{k}.*'):
            eski.unlink()
        im.save(OUT / f'{k}.webp', quality=90, method=6)
    print('  kaydedildi:', ', '.join(f'{no}:{k}' for no, k, _, _ in sonuc))


def onizleme(sonuc, yol):
    """Kontrol için: kesilen kartlar krem zeminde, kart no + Türkçe ile."""
    hucre, yazi = 230, 34
    kol = 5
    sat = (len(sonuc) + kol - 1) // kol
    tuval = Image.new('RGB', (kol * hucre, sat * (hucre + yazi)), (255, 248, 232))
    d = ImageDraw.Draw(tuval)
    try:
        f = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf', 15)
    except OSError:
        f = ImageFont.load_default()
    for i, (no, k, w, im) in enumerate(sonuc):
        x, y = (i % kol) * hucre, (i // kol) * (hucre + yazi)
        t = im.copy()
        t.thumbnail((hucre - 10, hucre - 10))
        tuval.paste(t, (x + (hucre - t.width) // 2, y + 4), t)
        d.text((x + 6, y + hucre), f'{no} {w}'[:28], fill=(120, 30, 20), font=f)
        d.rectangle([x, y, x + hucre - 1, y + hucre + yazi - 1], outline=(200, 180, 150))
    tuval.save(yol)


def main(a):
    OUT.mkdir(parents=True, exist_ok=True)
    if a and a[0] == '--liste':
        bas = int(a[1]) if len(a) > 1 else 1
        son = int(a[2]) if len(a) > 2 else 10 ** 6
        for no, k, w in kartlar():
            if bas <= no <= son:
                print(no, k, w, sep=' | ')
        return
    if a and a[0] == '--hikaye':
        sys.path.insert(0, str(ROOT / 'tool'))
        import dil_hikaye
        hl = dil_hikaye.parse_hikayeler()
        liste = [(i + 1, f'h_{h["id"]}', h['t'].get('tr', h['id'])) for i, h in enumerate(hl)]
        onizle = a[3] if len(a) > 3 and a[2] == '--onizle' else None
        sayfa(1, a[1], onizle=onizle, nolar=[n for n, _, _ in liste], liste=liste)
        return
    if a and a[0] == '--kartlar':
        nolar = [int(x) for x in a[1].split(',') if x]
        onizle = a[4] if len(a) > 4 and a[3] == '--onizle' else None
        sayfa(nolar[0], a[2], onizle=onizle, nolar=nolar)
        return
    if a and a[0] == '--sayfa':
        if len(a) < 3:
            raise SystemExit(__doc__)
        atla, onizle, ata, bos = (), None, {}, set()
        rest = a[3:]
        while rest:
            if rest[0] == '--atla':
                atla = {int(x) for x in rest[1].split(',') if x}
            elif rest[0] == '--ata':
                ata = {int(x.split(':')[0]): int(x.split(':')[1]) for x in rest[1].split(',') if x}
            elif rest[0] == '--bos':
                bos = {int(x) for x in rest[1].split(',') if x}
            elif rest[0] == '--onizle':
                onizle = rest[1]
            else:
                raise SystemExit(__doc__)
            rest = rest[2:]
        sayfa(int(a[1]), a[2], atla, onizle, ata, bos)
        return
    if len(a) == 3 and a[0] == '--tek':
        for eski in OUT.glob(f'{a[1]}.*'):
            eski.unlink()
        r = np.array(Image.open(a[2]).convert('RGB'))
        kart(r, zemin_maskesi(r)).save(OUT / f'{a[1]}.webp', quality=90, method=6)
        print('kaydedildi:', a[1])
        return
    if len(a) != 2:
        raise SystemExit(__doc__)
    keys = set_anahtarlari(a[0])
    for k, im in zip(keys, bol(a[1], len(keys))):
        for eski in OUT.glob(f'{k}.*'):
            eski.unlink()
        im.save(OUT / f'{k}.webp', quality=90, method=6)
    print('kaydedildi:', ', '.join(keys))


if __name__ == '__main__':
    main(sys.argv[1:])
