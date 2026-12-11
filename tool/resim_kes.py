#!/usr/bin/env python3
"""Gemini'nin ürettiği 9 çıkartmalı (3 satır x 3) görseli dokuz karta böler, beyaz arka planı siler
ve assets/dil_resim/<anahtar>.png olarak kaydeder (arka plansız).

Kullanım:
  python3 tool/resim_kes.py <görsel-no|set-id> <gorsel.jpg|png>   # ör. 12 gorsel.png  ya da  r-f6 gorsel.png
                                                                  # (sıra: soldan sağa, yukarıdan aşağı; numaralar uygulamadaki "Görsel istemleri" listesindeki gibi)
  python3 tool/resim_kes.py --tek <anahtar> <resim>         # tek bir kartın görselini koy
Sonra: python3 tool/build_content.py
"""
import pathlib, sys

import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = pathlib.Path(__file__).resolve().parents[1]
OUT = ROOT / 'assets/dil_resim'
BOY = 512


def set_anahtarlari(set_id):
    if set_id.lstrip('g').isdigit():
        import json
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


def zemin_maskesi(a):
    """Kenara bağlı, zemin rengine yakın pikseller (arka plan) True."""
    kose = np.array([a[2, 2], a[2, -3], a[-3, 2], a[-3, -3]], dtype=float)
    zemin = np.median(kose, axis=0)
    yakin = np.abs(a.astype(float) - zemin).max(axis=2) < 26
    etiket, _ = ndimage.label(yakin)
    kenar = set(np.unique(np.concatenate([etiket[0], etiket[-1], etiket[:, 0], etiket[:, -1]]))) - {0}
    return np.isin(etiket, list(kenar))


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


def kart(rgb, arka):
    """Bir hücreyi kare, arka plansız PNG'ye çevirir."""
    on = ~arka
    ys, xs = np.where(on)
    if len(xs) == 0:
        raise SystemExit('boş hücre')
    y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    rgba = np.dstack([rgb[y0:y1, x0:x1], np.where(on[y0:y1, x0:x1], 255, 0).astype(np.uint8)])
    im = Image.fromarray(rgba, 'RGBA')
    m = max(im.size)
    pay = round(m * 0.06)
    tuval = Image.new('RGBA', (m + 2 * pay, m + 2 * pay), (0, 0, 0, 0))
    tuval.paste(im, (pay + (m - im.width) // 2, pay + (m - im.height) // 2))
    return tuval.resize((BOY, BOY), Image.LANCZOS)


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


def main(a):
    OUT.mkdir(parents=True, exist_ok=True)
    if len(a) == 3 and a[0] == '--tek':
        r = np.array(Image.open(a[2]).convert('RGB'))
        kart(r, zemin_maskesi(r)).save(OUT / f'{a[1]}.png', optimize=True)
        print('kaydedildi:', a[1])
        return
    if len(a) != 2:
        raise SystemExit(__doc__)
    keys = set_anahtarlari(a[0])
    for k, im in zip(keys, bol(a[1], len(keys))):
        for eski in OUT.glob(f'{k}.*'):
            eski.unlink()
        im.save(OUT / f'{k}.png', optimize=True)
    print('kaydedildi:', ', '.join(keys))


if __name__ == '__main__':
    main(sys.argv[1:])
