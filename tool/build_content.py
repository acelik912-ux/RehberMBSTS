"""content/*.txt dosyalarını assets/content/*.json'a çevirir ve bağlantıları doğrular.

Madde biçimi:
@@ id | Başlık | Grup | diğer ad 1; diğer ad 2 | 2023,2024
= tek cümlelik özet
gövde satırları ... ([[id]] veya [[id|yazı]] bağlantı)
@img sema/dosya.png

Bir dosyada alan değiştirmek için:  @area tefsir
Sorular (content/sorular.txt):
?? alan | ilgili-madde-id
Soru metni
A) ...
*B) doğru şık
= açıklama
"""
import json
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
SRC = ROOT / 'content'
OUT = ROOT / 'assets' / 'content'
AREAS = {'hadis', 'fikih', 'kelam', 'kuran', 'tefsir', 'siyer', 'mezhep', 'dinler'}
FILES = ['hadis', 'kelam', 'fikih', 'kuran', 'siyer']
LINK = re.compile(r'\[\[([^\]|]+)(?:\|([^\]]+))?\]\]')


def parse(name):
    area = name
    entries = []
    cur = None
    for raw in (SRC / f'{name}.txt').read_text(encoding='utf-8').split('\n'):
        line = raw.rstrip()
        if line.startswith('@area '):
            area = line.split()[1]
            continue
        if line.startswith('@@ '):
            parts = [p.strip() for p in line[3:].split('|')]
            parts += [''] * (5 - len(parts))
            cur = {'id': parts[0], 't': parts[1], 'a': area, 'g': parts[2] or 'Diğer',
                   'k': [x.strip() for x in parts[3].split(';') if x.strip()],
                   'y': [int(x) for x in re.split(r'[ ,]+', parts[4]) if x.strip()],
                   'o': '', 'b': [], 'img': []}
            entries.append(cur)
            continue
        if cur is None:
            continue
        if line.startswith('= ') and not cur['o'] and not cur['b']:
            cur['o'] = line[2:].strip()
        elif line.startswith('@img '):
            cur['img'].append('assets/' + line[5:].strip())
        else:
            cur['b'].append(line)
    for e in entries:
        e['b'] = '\n'.join(e['b']).strip('\n')
        if not e['img']:
            del e['img']
    return entries


def parse_questions():
    p = SRC / 'sorular.txt'
    out = []
    if not p.exists():
        return out
    for block in re.split(r'\n\s*\n', p.read_text(encoding='utf-8').strip()):
        lines = [l for l in block.strip().split('\n') if l.strip()]
        head = lines[0][3:].split('|')
        q = {'a': head[0].strip(), 'e': head[1].strip() if len(head) > 1 else '', 'q': '', 's': [], 'c': -1, 'x': ''}
        text = []
        for l in lines[1:]:
            m = re.match(r'^(\*?)([A-E])\) (.*)$', l)
            if m:
                if m.group(1):
                    q['c'] = len(q['s'])
                q['s'].append(m.group(3).strip())
            elif l.startswith('= '):
                q['x'] = l[2:].strip()
            else:
                text.append(l.strip())
        q['q'] = '\n'.join(text)  # öncüllü sorularda satırlar korunur
        out.append(q)
    return out


DAGILIM = {'fikih': 20, 'kuran': 7, 'tefsir': 7, 'kelam': 7, 'hadis': 7, 'siyer': 7, 'mezhep': 3, 'dinler': 2}


def parse_sinavlar(allent, errors):
    """content/sinav/sNNN.txt (sorular.txt ile aynı biçim) -> assets/content/sinav_NNN.json + sinavlar.json.
    Her sınav: 60 soru, alan dağılımı ÖSYM gibi, 5 şık, tek doğru, açıklama zorunlu."""
    d = ROOT / 'content/sinav'
    nos = []
    if not d.exists():
        return nos
    for f in sorted(d.glob('s*.txt')):
        m = re.match(r's(\d+)\.txt$', f.name)
        if not m:
            continue
        n = int(m.group(1))
        qs = []
        for block in re.split(r'\n\s*\n', f.read_text(encoding='utf-8').strip()):
            lines = [l for l in block.strip().split('\n') if l.strip()]
            if not lines or not lines[0].startswith('?? '):
                errors.append(f'sınav {n}: blok başlığı yok: {block[:40]}')
                continue
            head = lines[0][3:].split('|')
            q = {'a': head[0].strip(), 'e': head[1].strip() if len(head) > 1 else '', 'q': '', 's': [], 'c': -1, 'x': ''}
            text, ncorrect = [], 0
            for l in lines[1:]:
                mm = re.match(r'^(\*?)([A-E])\) (.*)$', l)
                if mm:
                    if mm.group(1):
                        q['c'] = len(q['s'])
                        ncorrect += 1
                    if mm.group(2) != 'ABCDE'[len(q['s'])]:
                        errors.append(f'sınav {n}: şık sırası bozuk: {q["q"][:40]}')
                    q['s'].append(mm.group(3).strip())
                elif l.startswith('= '):
                    q['x'] = l[2:].strip()
                else:
                    text.append(l.strip())
            q['q'] = '\n'.join(text)  # öncüllü sorularda satırlar korunur
            where = f'sınav {n} s{len(qs) + 1}'
            if len(q['s']) != 5 or ncorrect != 1:
                errors.append(f'{where}: 5 şık ve tek doğru olmalı')
            if len(q['x']) < 25:
                errors.append(f'{where}: açıklama yok/kısa')
            if q['a'] not in AREAS:
                errors.append(f'{where}: alan {q["a"]}')
            if q['e'] and q['e'] not in allent:
                errors.append(f'{where}: madde yok {q["e"]}')
            if len(set(x.lower() for x in q['s'])) != len(q['s']):
                errors.append(f'{where}: aynı şık iki kez')
            qs.append(q)
        if len(qs) != 60:
            errors.append(f'sınav {n}: {len(qs)} soru (60 olmalı)')
        cnt = {}
        for q in qs:
            cnt[q['a']] = cnt.get(q['a'], 0) + 1
        if cnt != DAGILIM:
            errors.append(f'sınav {n}: dağılım {cnt}')
        if len(set(q['q'] for q in qs)) != len(qs):
            errors.append(f'sınav {n}: yinelenen soru metni')
        (OUT / f'sinav_{n:03d}.json').write_text(json.dumps(qs, ensure_ascii=False, separators=(',', ':')), encoding='utf-8')
        nos.append(n)
    return nos


def parse_saray(allent, errors):
    """content/saray.txt -> assets/content/saray.json (duraklar + turlar)."""
    duraklar, turlar, cur = [], [], None
    for raw in (ROOT / 'content/saray.txt').read_text(encoding='utf-8').splitlines():
        ln = raw.strip()
        if not ln or ln.startswith('#'):
            continue
        if ln.startswith('@durak '):
            n, ic, t, d = [x.strip() for x in ln[7:].split('|', 3)]
            duraklar.append({'n': int(n), 'ic': ic, 't': t, 'd': d})
        elif ln.startswith('@tur '):
            i, t, a, ic, role, e = [x.strip() for x in ln[5:].split('|', 5)]
            if e not in allent:
                errors.append(f'saray turu maddesi yok: {i} -> {e}')
            if a not in AREAS:
                errors.append(f'saray turu alanı: {i} -> {a}')
            cur = {'id': i, 't': t, 'a': a, 'ic': ic, 'r': role, 'e': e, 'o': []}
            turlar.append(cur)
        else:
            n, info, eid, sahne = [x.strip() for x in ln.split('|', 3)]
            if cur is None or not n.isdigit() or not 1 <= int(n) <= len(duraklar):
                errors.append(f'saray satırı hatalı: {ln[:50]}')
                continue
            if eid not in allent:
                errors.append(f'saray maddesi yok: {cur["id"]} -> {eid}')
            cur['o'].append({'n': int(n), 'b': info, 'e': eid, 's': sahne})
    return {'d': duraklar, 'r': turlar}


RESIM_STIL = (
    "Create ONE square image (1:1) with NINE separate small sticker-style illustrations for a children's picture dictionary, "
    "arranged in 3 rows of 3 with plenty of empty space between them.\n"
    "Background: plain pure white (#FFFFFF) everywhere. No scenery, no ground, no frames, no panels, no borders, no shadows on the background: "
    "each illustration is a cut-out sticker showing only the boy and the one or two objects needed for the action.\n"
    "Style: warm, soft children's-book illustration, clean dark outlines, gentle shading, bright but soft colors.\n"
    "Main character in every illustration (always the same boy): about 7 years old, short brown hair, brown eyes, orange T-shirt, blue jeans, brown shoes.\n"
    "IMPORTANT: no text, no letters, no numbers, no captions and no watermark anywhere in the image.\n"
    "Illustrations in reading order (left to right, top to bottom):\n"
)


def parse_dil():
    """content/dil.txt -> assets/content/dil.json (bölümler, gruplar, üç dilli satırlar)."""
    bolumler, gruplar, cur = [], [], None
    for raw in (ROOT / 'content/dil.txt').read_text(encoding='utf-8').splitlines():
        ln = raw.strip()
        if not ln or ln.startswith('#'):
            continue
        if ln.startswith('@bolum '):
            i, t, d = [x.strip() for x in ln[7:].split('|', 2)]
            bolumler.append({'id': i, 't': t, 'd': d})
        elif ln.startswith('@grup '):
            i, b, t, ic, st = [x.strip() for x in ln[6:].split('|', 4)]
            if b not in [x['id'] for x in bolumler]:
                raise SystemExit('dil grubunun bölümü yok: ' + ln[:40])
            cur = {'id': i, 'b': b, 't': t, 'ic': ic, 's': st, 'c': []}
            gruplar.append(cur)
        else:
            f = [x.strip() for x in ln.split('|')]
            if len(f) != 9 or not all(f):
                raise SystemExit('dil satırı 9 alan olmalı: ' + ln[:50])
            em, tr, bs, bo, en, eo, ar, ao, k = f
            cur['c'].append({'id': f"{cur['id']}-{len(cur['c']) + 1}", 'e': em, 't': tr, 'bs': bs, 'bo': bo, 'en': en, 'eo': eo, 'ar': ar, 'ao': ao, 'k': k})
    # Günlük kelime havuzu (content/kelime.txt): her tema bir grup, bölüm C.
    sys.path.insert(0, str(ROOT / 'tool'))
    from translit import bs_oku
    bolumler.append({'id': 'C', 't': 'C · Günlük kelime havuzu', 'd': 'Tema tema günlük kelimeler: üç dil alt alta, bs okunuşu ve görseller.'})
    tema = None
    for raw in (ROOT / 'content/kelime.txt').read_text(encoding='utf-8').splitlines():
        ln = raw.strip()
        if not ln or ln.startswith('#'):
            continue
        if ln.startswith('@tema '):
            i, t, ic, nt = [x.strip() for x in ln[6:].split('|', 3)]
            tema = {'id': i, 'b': 'C', 't': t, 'ic': ic, 's': nt, 'c': []}
            gruplar.append(tema)
        else:
            f = [x.strip() for x in ln.split('|')]
            if len(f) not in (7, 8) or not all(f[:7]):
                raise SystemExit('kelime satırı 7-8 alan olmalı: ' + ln[:50])
            em, tr, bs, en, eo, ar, ao = f[:7]
            k = f[7] if len(f) == 8 else ''
            tema['c'].append({'id': f"{tema['id']}-{len(tema['c']) + 1}", 'e': em, 't': tr, 'bs': bs, 'bo': bs_oku(bs), 'en': en, 'eo': eo, 'ar': ar, 'ao': ao, 'k': k})
    # Resimli kelime kartları (content/resimli.txt): bölüm R; görsel varsa assets/dil_resim/<anahtar>.webp|png|jpg
    bolumler.append({'id': 'R', 't': 'R · Resimli kelime kartları', 'd': 'Önce fiiller ve bağlaçlar: her kartta resim, Türkçe ve üç dil. Fiillerde "·" sonrası sözlük biçimidir.'})
    rset = None
    anahtarlar = set()
    for raw in (ROOT / 'content/resimli.txt').read_text(encoding='utf-8').splitlines():
        ln = raw.strip()
        if not ln or ln.startswith('#'):
            continue
        if ln.startswith('@set '):
            i, t, ic, nt = [x.strip() for x in ln[5:].split('|', 3)]
            rset = {'id': i, 'b': 'R', 't': t, 'ic': ic, 's': nt, 'c': [], 'sahne': []}
            gruplar.append(rset)
            continue
        f = [x.strip() for x in ln.split('|')]
        if len(f) != 10 or not all(f):
            raise SystemExit('resimli satırı 10 alan olmalı: ' + ln[:50])
        key, em, tr, bs, en, eo, ar, ao, k, sahne = f
        if key in anahtarlar or not re.fullmatch(r'[a-z0-9]+', key):
            raise SystemExit('resimli anahtar hatalı/tekrar: ' + key)
        anahtarlar.add(key)
        resim = next((f'assets/dil_resim/{key}.{u}' for u in ('webp', 'png', 'jpg') if (ROOT / f'assets/dil_resim/{key}.{u}').exists()), '')
        rset['c'].append({'id': f"{rset['id']}-{len(rset['c']) + 1}", 'e': em, 't': tr, 'bs': bs, 'bo': bs_oku(bs), 'en': en, 'eo': eo, 'ar': ar, 'ao': ao, 'k': k,
                          'r': key, 'g': resim})
        rset['sahne'].append(sahne)
    for g in gruplar:
        if g['b'] != 'R':
            continue
        sahneler = g.pop('sahne')
        if len(sahneler) != 9:
            raise SystemExit(f"resimli set 9 kart olmalı: {g['id']}")
        g['p'] = RESIM_STIL + '\n'.join(f'{i + 1}. {x}' for i, x in enumerate(sahneler))
    return {'b': bolumler, 'g': gruplar, 'gs': gorsel_setleri(gruplar)}


SAYI = {1: 'ONE', 2: 'TWO', 3: 'THREE', 4: 'FOUR', 5: 'FIVE', 6: 'SIX', 7: 'SEVEN', 8: 'EIGHT', 9: 'NINE'}
ISTEM_GENEL = (
    "Create ONE square image (1:1) with {N} separate small sticker-style illustrations for a children's picture dictionary, "
    "arranged in rows of 3 with plenty of empty space between them.\n"
    "Background: plain pure white (#FFFFFF) everywhere. No scenery, no ground, no frames, no panels, no borders, no shadows on the background: "
    "each illustration is a cut-out sticker.\n"
    "Style: warm, soft children's-book illustration, clean dark outlines, gentle shading, bright but soft colors.\n"
    "When a person is needed, use the same boy: about 7 years old, short brown hair, brown eyes, orange T-shirt, blue jeans, brown shoes.\n"
    "Each item below gives a MEANING (an English word, phrase or sentence, sometimes with a short Turkish scene note). "
    "Draw one clear, simple picture of that meaning: the object itself, the boy acting it out, or a tiny symbolic scene. "
    "For countries draw the national flag, for numbers draw that many objects, for colors draw objects in that color.\n"
    "IMPORTANT: never write the words; no text, no letters, no numbers, no captions and no watermark anywhere in the image.\n"
    "Items in reading order (left to right, top to bottom):\n"
)


def _anlam_anahtari(en):
    s = en.split(' · ')[-1] if ' · ' in en else en
    return re.sub(r'\s+', ' ', s.lower().strip(' .!?'))


def gorsel_setleri(gruplar):
    """Bütün dil kartlarına görsel anahtarı verir (aynı anlam tek görsel) ve 9'arlı Gemini istem setleri üretir."""
    setler, anahtar = [], {}
    for g in gruplar:
        if g['b'] != 'R':
            continue
        for c in g['c']:
            anahtar.setdefault(_anlam_anahtari(c['en']), c['r'])
        setler.append({'t': g['t'], 'k': [c['r'] for c in g['c']], 'w': [c['t'].split(' · ')[0] for c in g['c']], 'p': g['p']})
    bekleyen = []  # (anahtar, Türkçe, istem satırı, grup başlığı)
    for g in gruplar:
        if g['b'] == 'R':
            continue
        for c in g['c']:
            cumle = g['b'] in 'AK'
            a = ('S:' if cumle else '') + _anlam_anahtari(c['en'])
            if a not in anahtar:
                anahtar[a] = c['id'].replace('-', '_')
                en, k = c['en'], c.get('k', '')
                if cumle:
                    satir = f'a small scene for the sentence "{en}" ({k})'
                elif g['id'] == 'c-ulke':
                    satir = f'{en} (its flag, or a famous landmark for a city)'
                elif g['id'] == 'c-sayilar':
                    satir = f'the number {en} (that many objects)'
                elif g['id'] in ('c-gunler', 'c-zaman'):
                    satir = f'{en} (a simple symbolic scene, no letters or numbers)'
                else:
                    satir = en + (f' ({k})' if k else '')
                bekleyen.append((anahtar[a], c['t'], satir, g['t']))
            c['r'] = anahtar[a]
            yol = next((f'assets/dil_resim/{c["r"]}.{u}' for u in ('webp', 'png', 'jpg') if (ROOT / f'assets/dil_resim/{c["r"]}.{u}').exists()), '')
            c['g'] = yol
    for i in range(0, len(bekleyen), 9):
        parca = bekleyen[i:i + 9]
        basliklar = list(dict.fromkeys(x[3] for x in parca))
        setler.append({
            't': ' + '.join(basliklar),
            'k': [x[0] for x in parca],
            'w': [x[1] for x in parca],
            'p': ISTEM_GENEL.replace('{N}', SAYI[len(parca)]) + '\n'.join(f'{j + 1}. {x[2]}' for j, x in enumerate(parca)),
        })
    for no, st in enumerate(setler, 1):
        st['no'] = no
    return setler


def parse_tahta(allent, errors):
    """content/tahta.txt -> assets/content/tahta.json (beyaz tahta: tahta > konu > terim)."""
    tahtalar = []
    tahta = konu = None
    for raw in (ROOT / 'content/tahta.txt').read_text(encoding='utf-8').splitlines():
        ln = raw.strip()
        if not ln or ln.startswith('# ') or ln == '#':
            continue
        if ln.startswith('=='):
            f = [x.strip() for x in ln[2:].split('|')]
            tahta = {'id': f[0], 't': f[1], 'c': f[2], 'k': []}
            tahtalar.append(tahta)
        elif ln.startswith('##'):
            f = [x.strip() for x in ln[2:].split('|')]
            konu = {'id': f[0], 't': f[1], 'ic': f[2], 'c': f[3], 'x': []}
            tahta['k'].append(konu)
        else:
            f = [x.strip() for x in ln.split('|')]
            if len(f) not in (4, 5) or not all(f[:4]):
                errors.append('tahta satırı 4-5 alan olmalı: ' + ln[:50])
                continue
            m = f[4] if len(f) == 5 else ''
            if m and m not in allent:
                errors.append(f'tahta: madde yok {m} ({f[0]})')
            konu['x'].append({'t': f[0], 'a': f[1], 'n': f[2], 'o': f[3], 'm': m})
    return {'b': tahtalar}


def terim_norm(s):
    """Dart'taki TerimSozluk.norm ile birebir aynı olmalı."""
    s = s.replace('İ', 'i').replace('I', 'ı').lower()
    for a, b in (('â', 'a'), ('î', 'i'), ('û', 'u'), ('ı', 'i'), ('ş', 's'), ('ğ', 'g'), ('ü', 'u'), ('ö', 'o'), ('ç', 'c')):
        s = s.replace(a, b)
    return ''.join(c for c in s if c.isalnum())


def build_terim(tahta, errors):
    """Fıkıh terim sözlüğü: tahtadaki fıkıh terimleri + content/terim_ornek.txt. Anahtar: terim_norm."""
    sozluk = {}
    for b in tahta['b']:
        if b['id'] != 'fikih':
            continue
        for k in b['k']:
            for x in k['x']:
                sozluk[terim_norm(x['t'])] = [x['t'], x['a'], x['o']]
    n = 0
    for raw in (ROOT / 'content/terim_ornek.txt').read_text(encoding='utf-8').splitlines():
        ln = raw.strip()
        if not ln or ln.startswith('#'):
            continue
        f = [x.strip() for x in ln.split('|')]
        if len(f) != 3 or not all(f):
            errors.append('terim_ornek 3 alan olmalı: ' + ln[:50])
            continue
        adlar = [a.strip() for a in f[0].split(';') if a.strip()]
        for a in adlar:
            sozluk.setdefault(terim_norm(a), [adlar[0], f[1], f[2]])
        n += 1
    print(f'terim sözlüğü: {len(sozluk)} anahtar ({n} satır dosyadan)')
    return sozluk


def parse_vhki(errors):
    """content/vhki.txt -> assets/content/vhki.json (bölümler ve bloklar)."""
    bol, cur, ornek = [], None, None
    nq = 0
    for raw in (ROOT / 'content/vhki.txt').read_text(encoding='utf-8').splitlines():
        ln = raw.rstrip()
        if not ln.strip():
            continue
        if ln.startswith('# '):
            f = [x.strip() for x in ln[2:].split('|')]
            if len(f) == 4 and f[3].startswith('#') and len(f[3]) == 7:
                cur = {'id': f[0], 't': f[1], 'ic': f[2], 'c': f[3], 'b': [], 'img': []}
                bol.append(cur)
            continue  # diğer '# ' satırları açıklama
        if cur is None:
            continue
        if ln.startswith('@img '):
            image = 'assets/' + ln[5:].strip()
            if not (ROOT / image).exists():
                errors.append(f'vhki görseli yok: {image}')
            cur['img'].append(image)
            continue
        if ln.startswith('>'):
            if ornek is None:
                errors.append('vhki: ">" satırı örnek başlığından önce: ' + ln[:40])
            else:
                ornek['l'].append(ln[1:].strip() if len(ln) > 1 else '')
            continue
        ornek = None
        if ln.startswith('p: '):
            cur['b'].append({'k': 'p', 'x': ln[3:].strip()})
        elif ln.startswith('h: '):
            cur['b'].append({'k': 'h', 'x': ln[3:].strip()})
        elif ln.startswith('- '):
            cur['b'].append({'k': 'b', 'x': ln[2:].strip()})
        elif ln.startswith('! '):
            cur['b'].append({'k': 'n', 'x': ln[2:].strip()})
        elif ln.startswith(('th: ', 't: ')):
            k = 'th' if ln.startswith('th: ') else 't'
            cur['b'].append({'k': k, 'r': [x.strip() for x in ln[len(k) + 2:].split('|')]})
        elif ln.startswith('e: '):
            ornek = {'k': 'e', 'x': ln[3:].strip(), 'l': []}
            cur['b'].append(ornek)
        elif ln.startswith('q: '):
            f = [x.strip() for x in ln[3:].split('|', 1)]
            if len(f) != 2 or not all(f):
                errors.append('vhki soru: ' + ln[:50])
            else:
                cur['b'].append({'k': 'q', 's': f[0], 'a': f[1]})
                nq += 1
        else:
            errors.append('vhki satırı tanınmadı: ' + ln[:50])
    for b in bol:
        if not b['b']:
            errors.append('vhki bölümü boş: ' + b['id'])
    print(f'vhki: {len(bol)} bölüm, {nq} kart, {sum(len(b.get("img", [])) for b in bol)} görsel')
    return bol


def parse_hikaye(tahta, errors):
    """content/hikaye.txt -> {tahta-id: [bölüm]}; {{Terim}} işaretleri tahtadaki terimlerle doğrulanır."""
    import re
    terimler = {b['id']: {x['t'] for k in b['k'] for x in k['x']} for b in tahta['b']}
    out, bolum, kullanilan, tid = {}, None, {}, None
    for raw in (ROOT / 'content/hikaye.txt').read_text(encoding='utf-8').splitlines():
        ln = raw.strip()
        if not ln or ln.startswith('# ') or ln == '#':
            continue
        if ln.startswith('=='):
            tid = ln[2:].strip()
            out[tid] = []
            kullanilan[tid] = set()
        elif ln.startswith('###'):
            f = [x.strip() for x in ln[3:].split('|')]
            if len(f) != 4:
                errors.append('hikaye bölümü 4 alan olmalı: ' + ln[:40])
                continue
            bolum = {'id': f[0], 't': f[1], 'c': f[2], 'h': f[3], 'p': []}
            out[tid].append(bolum)
            if not (ROOT / f'assets/hikaye/{f[0]}.png').exists():
                errors.append(f'hikaye görseli yok: assets/hikaye/{f[0]}.png')
        else:
            for m in re.findall(r'\{\{(.+?)\}\}', ln):
                if m not in terimler.get(tid, ()):
                    errors.append(f'hikaye: {tid} tahtasında terim yok: {m}')
                kullanilan[tid].add(m)
            bolum['p'].append(ln)
    for t, ks in terimler.items():
        eksik = sorted(ks - kullanilan.get(t, set()))
        print(f'hikaye {t}: {len(kullanilan.get(t, ()))}/{len(ks)} terim kullanıldı' + (f'; yok: {", ".join(eksik)}' if eksik else ''))
    return out


def parse_kaynaklar(allent, errors):
    """content/kaynaklar.txt -> assets/content/kaynaklar.json (MBSTS kaynak eserleri ve ilgili maddeler)."""
    out, cur = [], None
    p = ROOT / 'content/kaynaklar.txt'
    if not p.exists():
        return out
    for raw in p.read_text(encoding='utf-8').splitlines():
        ln = raw.strip()
        if not ln or ln.startswith('#'):
            continue
        if ln.startswith('@eser '):
            f = [x.strip() for x in ln[6:].split('|')]
            if len(f) != 5:
                errors.append(f'kaynak satırı 5 alan olmalı: {ln[:50]}')
                continue
            alanlar = [a.strip() for a in f[4].split(',') if a.strip()]
            for a in alanlar:
                if a not in AREAS:
                    errors.append(f'kaynak alanı geçersiz: {f[0]} -> {a}')
            cur = {'id': f[0], 't': f[1], 'y': f[2], 'ic': f[3], 'a': alanlar, 'd': '', 'o': [], 'e': []}
            out.append(cur)
        elif cur is None:
            errors.append(f'kaynak: @eser olmadan satır: {ln[:40]}')
        elif ln.startswith(': '):
            cur['d'] = ln[2:].strip()
        elif ln.startswith('- '):
            cur['o'].append(ln[2:].strip())
        elif ln.startswith('= '):
            for i in [x.strip() for x in ln[2:].split(',') if x.strip()]:
                if i not in allent:
                    errors.append(f'kaynak maddesi yok: {cur["id"]} -> {i}')
                cur['e'].append(i)
        else:
            errors.append(f'kaynak satırı tanınmadı: {ln[:40]}')
    return out


def parse_plan(allent, errors, sinavlar):
    """content/plan.txt -> assets/content/plan.json (haftalık çalışma planı)."""
    import datetime
    out, cur = [], None
    p = ROOT / 'content/plan.txt'
    if not p.exists():
        return out
    for raw in p.read_text(encoding='utf-8').splitlines():
        ln = raw.strip()
        if not ln or (ln.startswith('#') and not ln.startswith('# sinav')):
            continue
        if ln.startswith('@hafta '):
            f = [x.strip() for x in ln[7:].split('|')]
            if len(f) != 3:
                errors.append(f'plan satırı 3 alan olmalı: {ln[:40]}')
                continue
            try:
                d = datetime.date.fromisoformat(f[1])
            except ValueError:
                errors.append(f'plan tarihi hatalı: {ln[:40]}')
                continue
            if d.weekday() != 0:
                errors.append(f'plan haftası pazartesi başlamalı: {f[1]}')
            if out and (int(f[0]) != out[-1]['n'] + 1 or d != datetime.date.fromisoformat(out[-1]['d']) + datetime.timedelta(days=7)):
                errors.append(f'plan haftaları ardışık değil: {f[0]}')
            cur = {'n': int(f[0]), 'd': f[1], 't': f[2], 'x': '', 'g': [], 'e': [], 's': []}
            out.append(cur)
        elif cur is None:
            errors.append(f'plan: @hafta olmadan satır: {ln[:40]}')
        elif ln.startswith(': '):
            cur['x'] = ln[2:].strip()
        elif ln.startswith('- '):
            cur['g'].append(ln[2:].strip())
        elif ln.startswith('= '):
            for i in [x.strip() for x in ln[2:].split(',') if x.strip()]:
                if i not in allent:
                    errors.append(f'plan maddesi yok: hafta {cur["n"]} -> {i}')
                cur['e'].append(i)
        elif ln.startswith('# sinav '):
            a, b = [int(x) for x in ln[8:].split('-')]
            cur['s'] = list(range(a, b + 1))
            for n in cur['s']:
                if n not in sinavlar:
                    errors.append(f'plan sınavı yok: hafta {cur["n"]} -> {n}')
        else:
            errors.append(f'plan satırı tanınmadı: {ln[:40]}')
    tum = [n for h in out for n in h['s']]
    if len(tum) != len(set(tum)):
        errors.append('plan: aynı sınav birden çok haftada')
    return out


TABLO_ALAN = {'fikih': 'Fıkıh', 'hadis': 'Hadis', 'kelam': 'Kelam', 'kuran': "Kur'an-ı Kerim", 'tefsir': 'Tefsir', 'siyer': 'Siyer', 'mezhep': 'Mezhepler', 'dinler': 'Dinler Tarihi'}
TABLO_SIRA = ['fikih', 'kuran', 'tefsir', 'kelam', 'hadis', 'siyer', 'mezhep', 'dinler']


def parse_tablolar(allent, qs, tahta, errors):
    """Tablolar bölümü: (1) uygulamanın kendi bilgilerinden alan tabloları, (2) content/tablolar/*.txt (DKAB ÖABT tabloları).
    Çıktı: [{id,t,ic,a,k,n:[not],s:[{t,c:[sütun],r:[{n,i,c:[hücre],e}]}]}]"""
    out = []
    def duz(t):
        # [[id|yazı]] / [[id]] bağlantılarını ve **kalın** işaretlerini düz yazıya çevir
        t = LINK.sub(lambda m: m.group(2) or (allent[m.group(1)]['t'] if m.group(1) in allent else m.group(1)), t)
        return t.replace('**', '').replace('__', '')
    # 1) Bizim bilgiler: her alan için konu özetleri + terimler + soru-cevap
    files = {}
    for e in allent.values():
        files.setdefault(e['a'], []).append(e)
    boards = {b['id']: b for b in tahta['b']}
    for a in TABLO_SIRA:
        bolumler = []
        gruplar = {}
        for e in files.get(a, []):
            gruplar.setdefault(e.get('g') or 'Diğer', []).append(e)
        n = 0
        for g, es in gruplar.items():
            rows = []
            for e in es:
                n += 1
                rows.append({'n': n, 'i': e.get('ic', '📘'), 'c': [e['t'], duz(e.get('o', '')), duz(e.get('ih', ''))], 'e': e['id']})
            bolumler.append({'t': f'Konular · {g}', 'c': ['Konu', 'Özet', 'Hafıza ipucu'], 'r': rows})
        b = boards.get(a)
        if b:
            for k in b['k']:
                rows = []
                for x in k['x']:
                    n += 1
                    rows.append({'n': n, 'i': k.get('ic', '🔤'), 'c': [duz(x['t']), duz(x['a']), duz(x.get('n', '')), duz(x.get('o', ''))], 'e': x.get('m', '') if x.get('m', '') in allent else ''})
                bolumler.append({'t': 'Terimler · ' + re.sub(r'^\d+\s*·\s*', '', k['t']), 'c': ['Terim', 'Anlamı', 'Ne işe yarar?', 'Örnek'], 'r': rows})
        rows = []
        for q in qs:
            if q['a'] != a:
                continue
            n += 1
            ic = allent[q['e']].get('ic', '❓') if q.get('e') in allent else '❓'
            rows.append({'n': n, 'i': ic, 'c': [duz(q['q']), duz(q['s'][q['c']]), duz(q.get('x', ''))], 'e': q.get('e', '') or ''})
        if rows:
            bolumler.append({'t': 'Soru – cevap', 'c': ['Soru', 'Cevap', 'Açıklama'], 'r': rows})
        if bolumler:
            ic = {'fikih': '⚖️', 'kuran': '📖', 'tefsir': '📘', 'kelam': '☝️', 'hadis': '📜', 'siyer': '🌙', 'mezhep': '🧭', 'dinler': '🌍'}[a]
            out.append({'id': 'bizim-' + a, 't': TABLO_ALAN[a], 'ic': ic, 'a': a, 'k': 'bizim', 'n': [], 's': bolumler})
    # 2) DKAB ÖABT tabloları (görsellerden yazıya aktarılan)
    for p in sorted((ROOT / 'content/tablolar').glob('*.txt')):
        cur, bol, cols = None, None, ['Konu', 'Cevap']
        for no, raw in enumerate(p.read_text(encoding='utf-8').splitlines(), 1):
            ln = raw.strip()
            yer = f'{p.name}:{no}'
            if not ln or ln.startswith('#') and not ln.startswith('## '):
                continue
            if ln.startswith('@tablo '):
                f = [x.strip() for x in ln[7:].split('|')]
                if len(f) not in (4, 5) or (f[3] not in AREAS and f[3] != 'oabt') or (len(f) == 5 and f[4] not in ('bizim', 'dkab')):
                    errors.append(f'tablo başlığı hatalı: {yer}')
                    continue
                cur = {'id': f[0], 't': f[1], 'ic': f[2], 'a': f[3], 'k': f[4] if len(f) == 5 else 'dkab', 'n': [], 's': []}
                out.append(cur)
                bol = None
            elif cur is None:
                errors.append(f'tablo: @tablo olmadan satır: {yer}')
            elif ln.startswith('> '):
                cur['n'].append(ln[2:].strip())
            elif ln.startswith('!sutun '):
                cols = [x.strip() for x in ln[7:].split('|')]
                if bol is not None and not bol['r']:
                    bol['c'] = cols
            elif ln.startswith('## '):
                bol = {'t': ln[3:].strip(), 'c': cols, 'r': []}
                cur['s'].append(bol)
            else:
                f = [x.strip() for x in ln.split(' | ')]
                if bol is None:
                    bol = {'t': '', 'c': cols, 'r': []}
                    cur['s'].append(bol)
                if len(f) != len(bol['c']) + 2 or not f[0].isdigit() or not all(f):
                    errors.append(f'tablo satırı hatalı ({len(f) - 2}/{len(bol["c"])} hücre): {yer}')
                    continue
                if any(r['n'] == int(f[0]) for b in cur['s'] for r in b['r']):
                    errors.append(f'tablo satır no tekrar: {yer}')
                bol['r'].append({'n': int(f[0]), 'i': f[1], 'c': f[2:], 'e': ''})
    ids = [t['id'] for t in out]
    if len(ids) != len(set(ids)):
        errors.append('tablo id tekrarı')
    for t in out:
        if not any(b['r'] for b in t['s']):
            errors.append(f'boş tablo: {t["id"]}')
    return out


BAG_TUR = {'kisi': 'Kişi', 'mezhep': 'Mezhep / fırka', 'din': 'Din', 'eser': 'Eser', 'kavram': 'Kavram', 'olay': 'Olay / yer'}


def bag_norm(s):
    """Bağlantı eşleşmesi için: Türkçe/Arapça işaretleri sadeleştir, kesme ve tireyi boşluk yap."""
    m = {'â': 'a', 'Â': 'a', 'î': 'i', 'Î': 'i', 'û': 'u', 'Û': 'u', 'ı': 'i', 'İ': 'i', 'I': 'i', 'ş': 's', 'Ş': 's',
         'ç': 'c', 'Ç': 'c', 'ğ': 'g', 'Ğ': 'g', 'ö': 'o', 'Ö': 'o', 'ü': 'u', 'Ü': 'u', 'é': 'e', 'É': 'e'}
    out = ''.join(' ' if c in "'’ʿʾ‘-–—" else m.get(c, c.lower()) for c in s)
    return ' ' + re.sub(r'[^a-z0-9]+', ' ', out).strip() + ' '


def parse_baglantilar(allent, qs, tablolar, sinav_nolar, errors):
    """content/baglantilar.txt -> baglantilar.json: her kişi/eser/mezhep/kavramın geçtiği bütün yerler ve birlikte geçtiği diğerleri."""
    p = ROOT / 'content/baglantilar.txt'
    if not p.exists():
        return {'v': [], 'y': []}
    varlik = []
    for no, raw in enumerate(p.read_text(encoding='utf-8').splitlines(), 1):
        ln = raw.strip()
        if not ln or ln.startswith('#') or ln.startswith('## '):
            continue
        haric = []
        if ' ! ' in ln:
            ln, h = ln.split(' ! ', 1)
            haric = [x.strip() for x in h.split(';') if x.strip()]
        f = [x.strip() for x in ln.split('|')]
        if len(f) < 2 or f[0] not in BAG_TUR:
            errors.append(f'baglantilar.txt:{no} hatalı satır')
            continue
        adlar = [f[1]] + ([x.strip() for x in f[2].split(';') if x.strip()] if len(f) > 2 else [])
        varlik.append({'ad': f[1], 'tur': f[0], 'adlar': adlar, 'haric': haric})
    # Yerler: (anahtar, metin). Anahtar türleri: m:id, t:tablo:bölüm:satır, q:index, s:sınav:index
    yerler = []
    for e in allent.values():
        govde = e.get('b', '')
        if isinstance(govde, list):
            govde = ' '.join(map(str, govde))
        yerler.append(('m:' + e['id'], e['t'] + ' ' + ' '.join(e.get('k', [])) + ' ' + e.get('o', '') + ' ' + str(govde)))
    for t in tablolar:
        for bi, b in enumerate(t['s']):
            for ri, r in enumerate(b['r']):
                yerler.append((f"t:{t['id']}:{bi}:{ri}", ' '.join(r['c'])))
    for i, q in enumerate(qs):
        yerler.append((f'q:{i}', q['q'] + ' ' + q['s'][q['c']] + ' ' + q.get('x', '')))
    for n in sinav_nolar:
        for i, q in enumerate(json.loads((OUT / f'sinav_{n:03d}.json').read_text(encoding='utf-8'))):
            yerler.append((f's:{n}:{i}', q['q'] + ' ' + q['s'][q['c']] + ' ' + q.get('x', '')))
    normal = [(k, bag_norm(t)) for k, t in yerler]
    basliklar = {bag_norm(e['t']).strip(): e['id'] for e in allent.values()}
    for e in allent.values():
        for k in e.get('k', []):
            basliklar.setdefault(bag_norm(k).strip(), e['id'])
    sonuc = []
    for v in varlik:
        kalip = re.compile('|'.join(r'(?<= )' + re.escape(bag_norm(a).strip()) + r'(?= )' for a in sorted(v['adlar'], key=len, reverse=True)))
        hr = [bag_norm(h) for h in v['haric']]
        bulunan = []
        for k, t in normal:
            for h in hr:
                t = t.replace(h, ' ')
            if kalip.search(t):
                bulunan.append(k)
        madde = next((basliklar[bag_norm(a).strip()] for a in v['adlar'] if bag_norm(a).strip() in basliklar), '')
        if madde and 'm:' + madde not in bulunan:
            bulunan.insert(0, 'm:' + madde)
        kaynak = {k.split(':')[0] + (':' + k.split(':')[1] if k.startswith('t:') else '') for k in bulunan}
        if len(bulunan) < 2 or len(kaynak) < 2:
            continue
        sonuc.append({'id': re.sub(r'[^a-z0-9]+', '-', bag_norm(v['ad']).strip()), 'ad': v['ad'], 'tur': v['tur'], 'e': madde, 'y': bulunan})
    # Birlikte geçenler (sınav soruları hariç, çünkü çok geniş): ortak yer sayısı
    yer_varlik = {}
    for i, v in enumerate(sonuc):
        for k in v['y']:
            if not k.startswith('s:'):
                yer_varlik.setdefault(k, []).append(i)
    for i, v in enumerate(sonuc):
        say = {}
        for k in v['y']:
            for j in yer_varlik.get(k, []):
                if j != i:
                    say[j] = say.get(j, 0) + 1
        v['b'] = [[sonuc[j]['id'], c] for j, c in sorted(say.items(), key=lambda x: (-x[1], sonuc[x[0]]['ad']))[:14]]
    ids = [v['id'] for v in sonuc]
    if len(ids) != len(set(ids)):
        errors.append('bağlantı id tekrarı')
    print(f'bağlantı haritası: {len(sonuc)}/{len(varlik)} varlık, {sum(len(v["y"]) for v in sonuc)} yer')
    return sonuc


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    allent = {}
    files = []
    errors = []
    for f in FILES:
        ents = parse(f)
        for e in ents:
            if e['id'] in allent:
                errors.append(f'tekrarlanan id: {e["id"]}')
            if e['a'] not in AREAS:
                errors.append(f'geçersiz alan: {e["id"]} {e["a"]}')
            e['_f'] = f
            allent[e['id']] = e
        files.append(f'{f}.json')
    icons = {}
    for ln in (ROOT / 'content/ikonlar.txt').read_text(encoding='utf-8').splitlines():
        if not ln.strip() or ln.startswith('#'):
            continue
        parts = [x.strip() for x in ln.split('|')]
        if len(parts) != 3 or parts[0] not in allent:
            errors.append(f'ikon satırı hatalı: {ln}')
            continue
        icons[parts[0]] = parts[1:]
    for e in allent.values():
        if e['id'] in icons:
            e['ic'], e['ih'] = icons[e['id']]
        else:
            errors.append(f'ikonu yok: {e["id"]}')
    byfile = {}
    for e in allent.values():
        byfile.setdefault(e.pop('_f'), []).append(e)
    for f in FILES:
        ents = byfile.get(f, [])
        (OUT / f'{f}.json').write_text(json.dumps(ents, ensure_ascii=False, indent=2), encoding='utf-8')
    for e in allent.values():
        for m in LINK.finditer(e['b'] + ' ' + e['o']):
            if not m.group(1).strip().startswith('http') and m.group(1).strip() not in allent:
                errors.append(f'kırık bağlantı: {e["id"]} -> {m.group(1)}')
        for i in e.get('img', []):
            if not (ROOT / i).exists():
                errors.append(f'eksik görsel: {e["id"]} -> {i}')
    qs = parse_questions()
    for q in qs:
        if q['c'] < 0 or len(q['s']) < 2:
            errors.append(f'soru hatalı: {q["q"][:50]}')
        if q['e'] and q['e'] not in allent:
            errors.append(f'soru maddesi yok: {q["e"]}')
        if q['a'] not in AREAS:
            errors.append(f'soru alanı: {q["a"]}')
    sinav_nolar = parse_sinavlar(allent, errors)
    (OUT / 'sinavlar.json').write_text(json.dumps(sinav_nolar), encoding='utf-8')
    (OUT / 'plan.json').write_text(json.dumps(parse_plan(allent, errors, set(sinav_nolar)), ensure_ascii=False, separators=(',', ':')), encoding='utf-8')
    (OUT / 'saray.json').write_text(json.dumps(parse_saray(allent, errors), ensure_ascii=False, separators=(',', ':')), encoding='utf-8')
    tahta = parse_tahta(allent, errors)
    (OUT / 'tahta.json').write_text(json.dumps(tahta, ensure_ascii=False, separators=(',', ':')), encoding='utf-8')
    (OUT / 'terim.json').write_text(json.dumps(build_terim(tahta, errors), ensure_ascii=False, separators=(',', ':')), encoding='utf-8')
    (OUT / 'hikaye.json').write_text(json.dumps(parse_hikaye(tahta, errors), ensure_ascii=False, separators=(',', ':')), encoding='utf-8')
    (OUT / 'vhki.json').write_text(json.dumps(parse_vhki(errors), ensure_ascii=False, indent=2), encoding='utf-8')
    tablolar = parse_tablolar(allent, qs, tahta, errors)
    (OUT / 'tablolar.json').write_text(json.dumps(tablolar, ensure_ascii=False, separators=(',', ':')), encoding='utf-8')
    (OUT / 'baglantilar.json').write_text(json.dumps(parse_baglantilar(allent, qs, tablolar, sinav_nolar, errors), ensure_ascii=False, separators=(',', ':')), encoding='utf-8')
    (OUT / 'kaynaklar.json').write_text(json.dumps(parse_kaynaklar(allent, errors), ensure_ascii=False, separators=(',', ':')), encoding='utf-8')
    dil = parse_dil()
    (OUT / 'dil.json').write_text(json.dumps(dil, ensure_ascii=False, separators=(',', ':')), encoding='utf-8')
    # Dil hikâyeleri: kelime kelime Türkçesi + kart resimleri (Türkçe kart kelimesi → görsel yolu)
    sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
    import dil_hikaye
    kart_resim = {}
    for gset in dil['gs']:
        for k, w in zip(gset['k'], gset['w']):
            yol = next((f'assets/dil_resim/{k}.{u}' for u in ('webp', 'png', 'jpg') if (ROOT / f'assets/dil_resim/{k}.{u}').exists()), '')
            if yol:
                kart_resim.setdefault(w, yol)
    hikayeler, _ = dil_hikaye.build(kart_resim, errors)
    (OUT / 'dil_hikaye.json').write_text(json.dumps(hikayeler, ensure_ascii=False, separators=(',', ':')), encoding='utf-8')
    (OUT / 'sorular.json').write_text(json.dumps(qs, ensure_ascii=False, separators=(',', ':')), encoding='utf-8')
    (OUT / 'index.json').write_text(json.dumps({'files': files, 'questions': 'sorular.json', 'saray': 'saray.json', 'maskeler': 'maskeler.json'}, ensure_ascii=False), encoding='utf-8')
    # Konu ağacı: alt konular, bağlar, soru→konu eşlemesi, aynı bilgi kümeleri, karışan kavramlar (tool/konu_analiz.py)
    import konu_analiz
    konu_analiz.build(allent, errors)
    by = {}
    for e in allent.values():
        by[e['a']] = by.get(e['a'], 0) + 1
    print(f'{len(allent)} madde, {len(qs)} soru', by)
    if errors:
        print('\n'.join(errors))
        sys.exit(1)


if __name__ == '__main__':
    main()
