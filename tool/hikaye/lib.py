# Hikâye görselleri için küçük çizim kitaplığı (PIL + Noto Color Emoji). 960x640 PNG üretir.
from PIL import Image, ImageDraw, ImageFont
W, H = 960, 640
SANS = '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'
EMO = '/usr/share/fonts/truetype/noto/NotoColorEmoji.ttf'
_f = {}
def font(s):
    if s not in _f: _f[s] = ImageFont.truetype(SANS, s)
    return _f[s]
_emo = ImageFont.truetype(EMO, 109)
_cache = {}
def emoji_img(ch):
    if ch in _cache: return _cache[ch]
    im = Image.new('RGBA', (136, 128), (0, 0, 0, 0))
    ImageDraw.Draw(im).text((0, 0), ch, font=_emo, embedded_color=True)
    bb = im.getbbox()
    if bb: im = im.crop(bb)
    _cache[ch] = im
    return im

class Sahne:
    def __init__(self, ust='#FFF7E0', alt='#F2D9A8', zemin=None):
        self.im = Image.new('RGBA', (W, H))
        d = ImageDraw.Draw(self.im)
        a = tuple(int(ust[i:i+2], 16) for i in (1, 3, 5)); b = tuple(int(alt[i:i+2], 16) for i in (1, 3, 5))
        for y in range(H):
            t = y / H
            d.line([(0, y), (W, y)], fill=tuple(int(a[k] + (b[k] - a[k]) * t) for k in range(3)) + (255,))
        if zemin: d.rectangle([0, 470, W, H], fill=zemin)
        self.d = d
    def e(self, ch, x, y, h=120, flip=False):  # emoji, merkez x,y; yükseklik h
        im = emoji_img(ch); r = h / im.height
        im = im.resize((max(1, int(im.width * r)), h), Image.LANCZOS)
        if flip: im = im.transpose(Image.FLIP_LEFT_RIGHT)
        self.im.alpha_composite(im, (int(x - im.width / 2), int(y - h / 2)))
    def t(self, s, x, y, size=30, renk='#1B1B1B', ort=True, arka=None, kenar=None):
        f = font(size); bb = self.d.textbbox((0, 0), s, font=f); w = bb[2] - bb[0]; h = bb[3] - bb[1]
        px = x - w / 2 if ort else x
        if arka:
            self.d.rounded_rectangle([px - 12, y - h / 2 - 9, px + w + 12, y + h / 2 + 11], 12, fill=arka, outline=kenar, width=3)
        self.d.text((px - bb[0], y - h / 2 - bb[1]), s, font=f, fill=renk)
    def kutu(self, x0, y0, x1, y1, dolgu='#FFFFFF', kenar='#333', r=18, w=4):
        self.d.rounded_rectangle([x0, y0, x1, y1], r, fill=dolgu, outline=kenar, width=w)
    def ok(self, x0, y0, x1, y1, renk='#333', w=8):
        import math
        self.d.line([(x0, y0), (x1, y1)], fill=renk, width=w)
        a = math.atan2(y1 - y0, x1 - x0)
        for s in (2.6, -2.6):
            self.d.line([(x1, y1), (x1 + 24 * math.cos(a + s), y1 + 24 * math.sin(a + s))], fill=renk, width=w)
    def baslik(self, s, renk):
        self.d.rectangle([0, 0, W, 78], fill=renk)
        self.t(s, W / 2, 40, 36, '#FFFFFF')
    def kaydet(self, yol):
        self.im.convert('RGB').save(yol, optimize=True)
