#!/usr/bin/env python3
"""Gemini'nin ürettiği 3x3 görsel ızgarasını dokuz karta böler ve assets/dil_resim/<anahtar>.jpg olarak kaydeder.

Kullanım:
  python3 tool/resim_kes.py <set-id> <izgara.jpg|png>      # ör. r-f6 izgara.png (sıra: soldan sağa, yukarıdan aşağı)
  python3 tool/resim_kes.py --tek <anahtar> <resim>          # tek bir kartın görselini koy
Sonra: python3 tool/build_content.py
"""
import pathlib, sys
from PIL import Image, ImageChops, ImageFilter

ROOT = pathlib.Path(__file__).resolve().parents[1]
OUT = ROOT / 'assets/dil_resim'
BOY = 640


def set_anahtarlari(set_id):
    keys, cur = [], None
    for ln in (ROOT / 'content/resimli.txt').read_text(encoding='utf-8').splitlines():
        ln = ln.strip()
        if ln.startswith('@set '):
            cur = ln[5:].split('|')[0].strip()
        elif ln and not ln.startswith('#') and cur == set_id:
            keys.append(ln.split('|')[0].strip())
    if len(keys) != 9:
        raise SystemExit(f'{set_id}: 9 anahtar bulunamadı ({len(keys)})')
    return keys


def bantlar(profil, n=3):
    """Profilde (0..1) arka plan olmayan n bandı bulur; bulamazsa eşit böler."""
    L = len(profil)
    esik = 0.08
    seg, bas = [], None
    for i, v in enumerate(profil + [0]):
        if v > esik and bas is None:
            bas = i
        elif v <= esik and bas is not None:
            if i - bas > L * 0.12:
                seg.append((bas, i))
            bas = None
    if len(seg) == n:
        return seg
    return [(round(L * k / n), round(L * (k + 1) / n)) for k in range(n)]


def kare(im):
    w, h = im.size
    m = min(w, h)
    im = im.crop(((w - m) // 2, (h - m) // 2, (w - m) // 2 + m, (h - m) // 2 + m))
    ic = round(m * 0.035)  # Gemini'nin kendi çerçevesini kırp
    return im.crop((ic, ic, m - ic, m - ic)).resize((BOY, BOY), Image.LANCZOS)


def bol(yol):
    im = Image.open(yol).convert('RGB')
    w, h = im.size
    kose = [im.getpixel(p) for p in [(2, 2), (w - 3, 2), (2, h - 3), (w - 3, h - 3)]]
    zemin = tuple(sorted(c[i] for c in kose)[1] for i in range(3))
    fark = ImageChops.difference(im, Image.new('RGB', im.size, zemin)).convert('L').filter(ImageFilter.MedianFilter(5))
    maske = fark.point(lambda v: 255 if v > 28 else 0)
    px = maske.load()
    adim = max(1, min(w, h) // 400)
    kol = [sum(1 for y in range(0, h, adim) if px[x, y]) / (h / adim) for x in range(w)]
    sat = [sum(1 for x in range(0, w, adim) if px[x, y]) / (w / adim) for y in range(h)]
    return [im.crop((x0, y0, x1, y1)) for (y0, y1) in bantlar(sat) for (x0, x1) in bantlar(kol)]


def main(a):
    OUT.mkdir(parents=True, exist_ok=True)
    if len(a) == 3 and a[0] == '--tek':
        kare(Image.open(a[2]).convert('RGB')).save(OUT / f'{a[1]}.jpg', quality=88)
        print('kaydedildi:', a[1])
        return
    if len(a) != 2:
        raise SystemExit(__doc__)
    keys = set_anahtarlari(a[0])
    for k, p in zip(keys, bol(a[1])):
        kare(p).save(OUT / f'{k}.jpg', quality=88)
    print('kaydedildi:', ', '.join(keys))


if __name__ == '__main__':
    main(sys.argv[1:])
