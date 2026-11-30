# Hikâye görsellerini üretir: python3 tool/hikaye/ciz.py  ->  assets/hikaye/*.png
# Basit (idare eder) çizimler; daha güzel hâlleri için tool/hikaye/gemini_istemleri.md kullanılabilir.
import os, sys
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
OUT = os.path.join(os.path.dirname(__file__), '..', '..', 'assets', 'hikaye')
os.makedirs(OUT, exist_ok=True)

def kart(s, cx, cy, w, h, emo, ad, alt=None, renk='#0F5C63', no=None, es=64):
    s.kutu(cx - w / 2, cy - h / 2, cx + w / 2, cy + h / 2, '#FFFFFF', renk, 20, 5)
    s.e(emo, cx, cy - h / 2 + 14 + es / 2, es)
    s.t(ad, cx, cy + h / 2 - (46 if alt else 28), 26, renk)
    if alt: s.t(alt, cx, cy + h / 2 - 20, 20, '#444')
    if no: 
        s.d.ellipse([cx - w / 2 - 8, cy - h / 2 - 8, cx - w / 2 + 34, cy - h / 2 + 34], fill=renk)
        s.t(str(no), cx - w / 2 + 13, cy - h / 2 + 13, 24, '#FFFFFF')

def izgara(s, kartlar, renk, cols=3, ok=True, y0=100, kh=170, ust=None):
    n = len(kartlar); rows = (n + cols - 1) // cols
    cw = (W - 40) / cols; ch = (H - y0 - 20) / rows
    ch = min(ch, kh + 40)
    for i, k in enumerate(kartlar):
        r, c = divmod(i, cols)
        cx = 20 + cw * (c + 0.5); cy = y0 + 10 + ch * (r + 0.5)
        kart(s, cx, cy, cw - 34, ch - 24, k[0], k[1], k[2] if len(k) > 2 else None, renk, i + 1, es=min(70, int(ch - 100)))
        if ok and c < cols - 1 and i < n - 1:
            s.ok(cx + cw / 2 - 20, cy, cx + cw / 2 + 4, cy, renk, 6)

def sahne(ad, baslik, renk, ust='#FFF7E0', alt='#F2D9A8'):
    s = Sahne(ust, alt); s.baslik(baslik, renk); return s

# ---------------- FIKIH
def f1():
    s = sahne('f1', 'Yedi basamaklı merdiven', '#0F5C63', '#E8F4F5', '#CFE6E8')
    ad = [('Haram', '#B3261E', '⛔'), ('Mekruh', '#D9622B', '🌫️'), ('Mübah', '#C9A227', '🟡'), ('Müstehap', '#7CB342', '🌼'),
          ('Sünnet', '#43A047', '🌹'), ('Vâcip', '#2E7D32', '🔶'), ('Farz', '#1B5E20', '⭐')]
    for i, (n, c, e) in enumerate(ad):
        x = 40 + i * 130; h = 90 + i * 62
        s.kutu(x, 620 - h, x + 124, 620, c, '#FFFFFF', 8, 3)
        s.t(n, x + 62, 620 - 26, 24 if len(n) < 8 else 20, '#FFFFFF')
        s.e(e, x + 62, 620 - h - 34, 54)
    s.e('🧔', 150, 140, 110); s.t('Selim', 150, 215, 24, '#0F5C63')
    s.t('yukarısı sevap', 560, 120, 26, '#1B5E20'); s.t('aşağısı sakınılacak', 250, 330, 24, '#B3261E')
    s.kaydet(f'{OUT}/f1.png')

def f2():
    s = sahne('f2', 'Delil masası', '#0F5C63', '#FFF4DC', '#EBD2A0')
    s.kutu(150, 210, 810, 270, '#8B5A2B', '#5A3A18', 14, 4)
    for x, n, e in ((190, "Kur'an", '📖'), (370, 'Sünnet', '🌙'), (580, 'İcmâ', '🤝'), (740, 'Kıyas', '⚖️')):
        s.d.rectangle([x - 14, 270, x + 14, 420], fill='#6B4423')
        s.e(e, x, 160, 70); s.t(n, x, 330, 24, '#FFFFFF')
    s.t('Dört ayaklı masa: dört ana delil', W / 2, 118, 26, '#5A3A18')
    for i, (n, e) in enumerate((('İstihsân', '✨'), ('İstislâh', '🏘️'), ('İstishâb', '🧼'), ('Örf', '🛒'))):
        cx = 150 + i * 220
        s.e('🪑', cx, 520, 110); s.e(e, cx, 440, 60); s.t(n, cx, 600, 24, '#0F5C63')
    s.kaydet(f'{OUT}/f2.png')

def f3():
    s = sahne('f3', 'Çeşmenin başında', '#1E88A8', '#E3F6FB', '#BDE3F0')
    izgara(s, [('💧', 'Mutlak su', 'abdestin aracı'), ('♻️', 'Müstemel su', 'tekrar olmaz'), ('🦠', 'Hades · Necâset', 'manevî / maddî kir'),
               ('🚿', 'Abdest', 'dört uzuv'), ('🛁', 'Gusül', 'bütün beden'), ('🏜️', 'Teyemmüm', 'su yoksa toprak'),
               ('🧦', 'Mest', '24 saat / 72 saat'), ('🌸', 'Hayız · Nifas', 'süre ve hüküm'), ('🩹', 'Sâhib-i özür', 'her vakit abdest')], '#1E88A8')
    s.kaydet(f'{OUT}/f3.png')

def f4():
    s = Sahne('#BFE3F6', '#FFE9B0', '#7BAA4D'); s.baslik('Güneş saati', '#2B4C7E')
    s.d.arc([40, 380, 920, 1100], 180, 360, fill='#F0B429', width=4)
    for x, y, n in ((110, 460, 'Şürûk'), (480, 150, 'İstivâ'), (850, 460, 'Gurûb')):
        s.e('☀️', x, y, 80); s.t(n, x, y + 64, 22, '#B3261E'); s.t('✖ namaz yok', x, y + 92, 18, '#B3261E')
    s.d.rectangle([472, 330, 488, 520], fill='#6B4423'); s.e('🌿', 480, 330, 40)
    s.d.polygon([(480, 520), (700, 520), (640, 505)], fill='#33333388')
    s.t('Fey-i zevâl', 640, 560, 26, '#2B4C7E'); s.t('(gölge)', 640, 595, 20, '#2B4C7E')
    s.t('Fecr-i sâdık', 130, 560, 26, '#2B4C7E', arka='#FFFFFF', kenar='#2B4C7E'); s.t('sabah vakti, oruç başlar', 160, 600, 20, '#2B4C7E')
    s.e('🧔', 330, 480, 80)
    s.kaydet(f'{OUT}/f4.png')

def f5():
    s = sahne('f5', 'Namaz kapısı', '#2B4C7E', '#E8EEF7', '#C9D6EA')
    s.t('ALTI ŞART  (kilitler)', 250, 118, 28, '#2B4C7E'); s.t('ALTI FARZ  (direkler)', 700, 118, 28, '#2B4C7E')
    for i, n in enumerate(('Hades', 'Necâset', 'Setr-i avret', 'Kıble', 'Vakit', 'Niyet')):
        y = 175 + i * 70; s.kutu(60, y - 26, 410, y + 26, '#FFFFFF', '#2B4C7E', 14, 3); s.e('🔒', 100, y, 40); s.t(n, 250, y, 26, '#2B4C7E')
    for i, n in enumerate(('İftitah', 'Kıyam', 'Kıraat', 'Rükû', 'Secde', "Ka'de-i âhîre")):
        x = 490 + (i % 3) * 150; y = 180 + (i // 3) * 190
        s.d.rectangle([x, y, x + 120, y + 130], fill='#E6D7B5', outline='#8B7343', width=3)
        s.e('🏛️', x + 60, y + 50, 70); s.t(n, x + 60, y + 108, 17 if len(n) > 8 else 21, '#5A3A18')
    s.kutu(480, 560, 900, 620, '#FFF4DC', '#B8860B', 14, 3); s.t('Vâcipler · Tumâninet · Sehiv secdesi', 690, 590, 21, '#7A4E00')
    s.kaydet(f'{OUT}/f5.png')

def f6():
    s = sahne('f6', 'Cemaat yolu', '#2B4C7E', '#E8EEF7', '#C9D6EA')
    izgara(s, [('⏰', 'Kazâ namazı', 'vakti geçmiş'), ('🏃', 'Mesbûk-lâhik', 'geç yetişen'), ('🕌', 'Cuma', 'hutbe + 2 rekât'),
               ('🧳', 'Kasr-cem', 'yolcu namazı'), ('🕊️', 'Cenaze namazı', '4 tekbir, ayakta'), ('🌙', 'Nafile', 'bayram, tutulma')], '#2B4C7E')
    s.kaydet(f'{OUT}/f6.png')

def f7():
    s = sahne('f7', 'Ramazan sofrası', '#7A4E9A', '#F1E8F7', '#DCC8EA')
    izgara(s, [('🕰️', 'Niyet vakti', 'Hanefî: öğleden önce'), ('🍲', 'Fidye', 'yaşlı / ağır hasta'),
               ('⛓️', 'Keffâret', '60 gün peş peşe'), ('🌾', 'Fıtır sadakası', 'bayram namazından önce')], '#7A4E9A', cols=2, kh=200)
    s.kaydet(f'{OUT}/f7.png')

def f8():
    s = sahne('f8', 'Zekât terazisi', '#7A4E9A', '#F1E8F7', '#DCC8EA')
    izgara(s, [('⚖️', 'Nisap', '80,18 g altın'), ('📅', 'Havelân-ı havl', 'bir yıl geçmeli'),
               ('🌾', 'Öşür', 'ürünün onda biri'), ('🚪', 'Sekiz sınıf', 'zekâtın kapıları')], '#7A4E9A', cols=2, kh=200)
    s.kaydet(f'{OUT}/f8.png')

def f9():
    s = sahne('f9', 'Hac yolu', '#A8402F', '#FBEDE8', '#F1CFC4')
    izgara(s, [('🤍', 'İhram', 'iki beyaz bez'), ('🕋', 'Tavaf', 'Kâbe çevresi, 7 tur'), ('🏃', "Sa'y", 'Safa–Merve, 7'),
               ('⛰️', 'Vakfe', 'Arafat, 9 Zilhicce'), ('✂️', 'Tahallül', 'ihramdan çıkış'), ('🐑', 'Kurban', 'bayramda kesilir')], '#A8402F')
    s.t('İfrad · Temettu · Kıran = üç hac biçimi', W / 2, 622, 22, '#A8402F')
    s.kaydet(f'{OUT}/f9.png')

def f10():
    s = sahne('f10', 'Yuva ve miras', '#B8860B', '#FFF6DC', '#F0DDA3')
    izgara(s, [('💍', 'Nikâh', 'veli + iki şahit'), ('🎁', 'Mehir', 'kadının hakkı'), ('🚪', 'Talâk · Hul\'', 'ayrılık'),
               ('⏳', 'İddet', 'bekleme süresi'), ('👶', 'Hidâne', 'çocuğun bakımı'), ('🍰', 'Miras', 'ferâiz + asabe')], '#B8860B')
    s.kaydet(f'{OUT}/f10.png')

def f11():
    s = sahne('f11', 'Çarşı', '#3D7A3A', '#EAF5E6', '#CFE5C7')
    izgara(s, [('🏪', "Bey'", 'satış'), ('🌾', 'Selem', 'peşin para, sonra mal'), ('🧵', 'İstisnâ', 'sipariş üzerine'),
               ('🔑', 'İcâre', 'kira'), ('🚫', 'Riba', 'karşılıksız fazla'), ('🐟', 'Garar', 'belirsizlik'),
               ('🤝', 'Şirketler', 'ortaklık'), ('↩️', 'Muhayyerlik', 'dönme hakkı'), ('🚗', 'Rehin · Kefâlet', 'borç güvencesi')], '#3D7A3A')
    s.kaydet(f'{OUT}/f11.png')

def f12():
    s = sahne('f12', 'Adalet divanı', '#6B3A1E', '#F6ECE3', '#E4CDB8')
    izgara(s, [('📜', 'Had', "Kur'an'da belli"), ('🔁', 'Kısâs', 'misilleme'), ('🐪', 'Diyet', '100 deve bedeli'), ('🗣️', "Ta'zîr", 'yargıcın takdiri')], '#6B3A1E', cols=2, kh=200)
    s.kaydet(f'{OUT}/f12.png')

def f13():
    s = Sahne('#DDE7F0', '#C7D9A8', '#9BBF6A'); s.baslik('Dört yol ağzı', '#4B4B4B')
    s.d.polygon([(430, 640), (530, 640), (500, 330), (460, 330)], fill='#B79B6B'); s.d.polygon([(0, 480), (0, 540), (960, 440), (960, 400)], fill='#B79B6B')
    for x, y, n, a, e in ((150, 150, 'Hanefî', 'Ebû Hanîfe · re\'y, kıyas', '🧠'), (810, 150, 'Mâlikî', 'Mâlik · Medine ameli', '🕌'),
                          (150, 540, 'Şâfiî', 'Şâfiî · usûl, er-Risâle', '📏'), (810, 540, 'Hanbelî', 'Ahmed · hadis, Müsned', '📜')):
        s.kutu(x - 140, y - 55, x + 140, y + 55, '#FFFFFF', '#4B4B4B', 16, 4); s.e(e, x - 100, y, 60); s.t(n, x + 20, y - 18, 28, '#4B4B4B'); s.t(a, x + 20, y + 22, 17, '#555')
    s.e('🧔', 480, 360, 100)
    s.kaydet(f'{OUT}/f13.png')

# ---------------- HADIS
def h1():
    s = sahne('h1', 'Mektup ve zincir', '#A8402F', '#FBEDE8', '#F1CFC4')
    s.e('🌙', 90, 220, 90); s.t('Hadis', 90, 290, 24, '#A8402F'); s.t('söz · fiil · onay', 90, 320, 17, '#A8402F')
    zin = [('🧔', 'Sahâbî'), ('🧑', 'Tâbiûn'), ('🧑‍🏫', 'Râvi'), ('🧑', 'Râvi')]
    for i, (e, n) in enumerate(zin):
        x = 250 + i * 150; s.kutu(x - 55, 190, x + 55, 330, '#FFFFFF', '#A8402F', 18, 4); s.e(e, x, 245, 70); s.t(n, x, 308, 22, '#A8402F')
        s.ok(x - 85 if i else 150, 260, x - 58, 260, '#A8402F', 6) if i else s.ok(140, 260, 192, 260, '#A8402F', 6)
    s.e('🧒', 880, 245, 80); s.t('Yahya', 880, 305, 22, '#A8402F'); s.ok(805, 260, 840, 260, '#A8402F', 6)
    s.e('✉️', 480, 450, 100); s.t('Metin = mektubun sözü', 480, 520, 26, '#333')
    s.d.line([(190, 400), (770, 400)], fill='#A8402F', width=4); s.t('Senet = taşıyıcı halkalar', 480, 585, 26, '#A8402F')
    s.kaydet(f'{OUT}/h1.png')

def h2():
    s = sahne('h2', 'Gökten yere merdiven', '#1E88A8', '#E3F6FB', '#BDE3F0')
    for i, (n, e, c) in enumerate((('Kudsî', '☁️', '#1565C0'), ("Merfû'", '🌙', '#1E88A8'), ('Mevkûf', '🧔', '#2E8B57'), ("Maktû'", '🧑', '#6B8E23'))):
        y = 130 + i * 125; x = 90 + i * 130
        s.kutu(x, y, x + 560, y + 100, c, '#FFFFFF', 14, 4); s.e(e, x + 60, y + 50, 64); s.t(n, x + 280, y + 36, 34, '#FFFFFF')
        s.t(('Anlamı Allah\'tan', 'Peygambere ait', 'Sahâbîye ait', 'Tâbiîne ait')[i], x + 300, y + 75, 22, '#FFFFFF')
    s.kaydet(f'{OUT}/h2.png')

def h3():
    s = sahne('h3', 'Halat ve kalabalık', '#2B4C7E', '#E8EEF7', '#C9D6EA')
    satir = (('Mütevâtir', '👥👥👥👥👥👥', 'yalan birleşemeyecek çoklukta'), ('Meşhûr', '👤👤👤', 'her tabakada en az üç'), ('Azîz', '👤👤', 'bir tabakada iki'),
             ('Garîb', '👤', 'bir tabakada tek'), ('Âhâd', '🧵', 'mütevâtire ulaşmayan'))
    for i, (n, e, a) in enumerate(satir):
        y = 140 + i * 100; s.kutu(30, y - 40, 930, y + 40, '#FFFFFF', '#2B4C7E', 16, 3)
        s.t(n, 180, y - 12, 30, '#2B4C7E'); s.t(a, 180, y + 22, 18, '#555')
        for j, ch in enumerate([c for c in e if c != '️']):
            s.e(ch, 440 + j * 70, y, 56)
    s.kaydet(f'{OUT}/h3.png')

def h4():
    s = sahne('h4', 'Kalite kantarı', '#3D7A3A', '#EAF5E6', '#CFE5C7')
    izgara(s, [('🥇', 'Sahîh', 'adil · zâbıt · kopuksuz'), ('🥈', 'Hasen', 'zabtı biraz hafif'), ('🥉', 'Zayıf', 'şartı taşımayan'), ('🗑️', "Mevzû'", 'uydurma'),
               ('🤥', 'Metrûk', 'yalanla suçlanan'), ('🤨', 'Münker', 'zayıfın aykırı rivayeti'), ('↔️', 'Şâz', 'güvenilirin aykırılığı'), ('🔬', 'Muallel', 'gizli kusurlu')],
           '#3D7A3A', cols=4, ok=False, kh=250)
    s.kaydet(f'{OUT}/h4.png')

def h5():
    s = sahne('h5', 'Kopuk zincir', '#7A4E9A', '#F1E8F7', '#DCC8EA')
    kayip = {"Mu'allak": (0,), 'Mürsel': (1,), "Munkatı'": (3,), "Mu'dal": (3, 4), 'Müdellis': ()}
    ack = {"Mu'allak": 'başı kopuk', 'Mürsel': 'sahâbî atlanmış', "Munkatı'": 'ortada bir halka yok', "Mu'dal": 'ardışık iki halka yok', 'Müdellis': 'hocayı gizler'}
    for r, (n, ks) in enumerate(kayip.items()):
        y = 150 + r * 100; s.t(n, 130, y - 10, 26, '#7A4E9A'); s.t(ack[n], 130, y + 22, 17, '#555')
        for i in range(6):
            x = 300 + i * 100
            if i in ks:
                s.d.ellipse([x - 32, y - 32, x + 32, y + 32], outline='#B3261E', width=5)
                s.t('?', x, y, 30, '#B3261E')
            else:
                s.d.ellipse([x - 32, y - 32, x + 32, y + 32], fill='#FFFFFF', outline='#7A4E9A', width=5)
                s.e('🎭' if (n == 'Müdellis' and i == 3) else ('🌙' if i == 0 else '🧑'), x, y, 38)
            if i < 5 and i not in ks and i + 1 not in ks: s.d.line([(x + 32, y), (x + 68, y)], fill='#7A4E9A', width=5)
    s.kaydet(f'{OUT}/h5.png')

def h6():
    s = sahne('h6', 'Râvi sınavı', '#B8860B', '#FFF6DC', '#F0DDA3')
    izgara(s, [('⚖️', 'Adâlet', 'güvenilirlik'), ('🧠', 'Zabt', 'ezber ve yazı'), ('🔍', "Cerh-ta'dîl", 'eleştiri / övgü'), ('📒', 'Ricâl', 'râvi biyografisi'),
               ('🔬', 'İlel', 'gizli kusur'), ('📖', "Garîbü'l-hadis", 'zor kelimeler'), ('🤔', 'Muhtelifü\'l-hadis', 'çelişki gibi görünen'), ('❓', 'Esbâb-ı vürûd', 'söyleniş sebebi')],
           '#B8860B', cols=4, ok=False, kh=250)
    s.kaydet(f'{OUT}/h6.png')

def h7():
    s = sahne('h7', 'Yazıdan derlemeye', '#4B4B4B', '#F0F0F0', '#D6D6D6')
    izgara(s, [('📄', 'Sahife', 'sahâbîlerin sayfaları'), ('👴', 'Zührî', 'ilk büyük derleyici'), ('🏛️', 'Tedvîn', 'resmî derleme'), ('🗣️', 'Rivâyet', 'aktarma')],
           '#4B4B4B', cols=4, kh=300, y0=170)
    s.kaydet(f'{OUT}/h7.png')

def h8():
    s = Sahne('#F6EBD6', '#E4CFA3', '#8B5A2B'); s.baslik('Kitaplık', '#0F5C63')
    s.d.rectangle([40, 120, 920, 160], fill='#5A3A18'); s.d.rectangle([40, 380, 920, 420], fill='#5A3A18'); s.d.rectangle([40, 600, 920, 625], fill='#5A3A18')
    for i, (n, c) in enumerate((('Buhârî', '#1B5E20'), ('Müslim', '#2E7D32'), ('Ebû Dâvûd', '#1565C0'), ('Tirmizî', '#6A1B9A'), ('Nesâî', '#B71C1C'), ('İbn Mâce', '#E65100'))):
        x = 70 + i * 140; s.d.rectangle([x, 175, x + 110, 380], fill=c, outline='#FFFFFF', width=3)
        s.t(n, x + 55, 280, 16, '#FFFFFF'); s.e('📕', x + 55, 215, 40)
    for i, (n, c, a) in enumerate((("Muvatta'", '#8D6E63', 'ilk sistematik'), ('Müsned', '#455A64', 'sahâbî sırasıyla'), ('Câmi · Sünen', '#00695C', 'eser türleri'))):
        x = 100 + i * 290; s.d.rectangle([x, 440, x + 250, 600], fill=c, outline='#FFFFFF', width=3)
        s.t(n, x + 125, 500, 22, '#FFFFFF'); s.t(a, x + 125, 545, 18, '#FFFFFF')
    s.t('Sahîh: Buhârî · Müslim', 300, 100, 22, '#1B5E20')
    s.kaydet(f'{OUT}/h8.png')

for k, v in list(globals().items()):
    if k[0] in 'fh' and k[1:].isdigit() and callable(v): v()
print('tamam')
