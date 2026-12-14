"""Dil bölümü hikâyeleri: content/dil_hikaye.txt + content/dil_hikaye_sozluk.txt → assets/content/dil_hikaye.json

Her cümle her dilde kelimelere bölünür; her kelimenin Türkçesi (ve varsa açıklaması, resmi) sözlükten bulunur.
Arapçada sözlükte bütün hâli yoksa ön ekler (وَ، فَ، بِ، لِ، كَ، الْ، سَ) ve iyelik/zamir ekleri ayrılarak aranır.
Karşılığı bulunamayan kelime hata sayılır: hiçbir kelime açıklamasız kalmaz.

Tek başına: python3 tool/dil_hikaye.py --eksik   # sözlükte olmayan kelimeleri listeler
"""
import json, pathlib, re, sys

ROOT = pathlib.Path(__file__).resolve().parents[1]
DILLER = ('bs', 'en', 'ar')
HAREKE = re.compile('[ً-ْٰـ]')
NOKTALAMA = '.,!?;:"«»„“”()…—،؛؟'

AR_ON = [  # uzun önce
    ('وال', ['و', 'ال']), ('فال', ['ف', 'ال']), ('بال', ['ب', 'ال']), ('كال', ['ك', 'ال']), ('لل', ['ل', 'ال']),
    ('ال', ['ال']), ('و', ['و']), ('ف', ['ف']), ('ب', ['ب']), ('ل', ['ل']), ('س', ['س']),
]
AR_SON = ['هما', 'كما', 'هم', 'هن', 'كم', 'نا', 'ها', 'ني', 'ه', 'ك', 'ي']
AR_ON_ANLAM = {'و': 've', 'ف': 'de / sonra', 'ب': 'ile, -de, -e', 'ل': 'için, -e, -in', 'ك': 'gibi', 'ال': 'belirlilik takısı (İng. the)', 'س': '-ecek (gelecek zaman)'}
AR_SON_ANLAM = {'ي': 'benim (-ım)', 'ني': 'beni, bana', 'نا': 'bizim / bize / bizi', 'ك': 'senin / sana / seni', 'ه': 'onun / ona / onu (eril)', 'ها': 'onun / ona / onu (dişil)',
                'هم': 'onların / onları', 'هن': 'onların (kadınlar)', 'كم': 'sizin / sizi', 'هما': 'ikisinin', 'كما': 'ikinizin'}


def ar_norm(s):
    return HAREKE.sub('', s)


def temizle(w):
    return w.strip(NOKTALAMA + "'’")


def anahtar(dil, w):
    w = temizle(w)
    return ar_norm(w) if dil == 'ar' else w.lower()


def parse_hikayeler(path=ROOT / 'content/dil_hikaye.txt'):
    out, cur, sent = [], None, {}

    def bitir():
        nonlocal sent
        if sent:
            eksik = [d for d in ('tr',) + DILLER if d not in sent]
            if eksik:
                raise SystemExit(f'dil_hikaye: {cur["id"]}: cümlede eksik dil {eksik}: {sent}')
            cur['c'].append(sent)
            sent = {}

    for no, ln in enumerate(path.read_text(encoding='utf-8').splitlines(), 1):
        s = ln.strip()
        if s.startswith('#'):
            continue
        if not s:
            if cur:
                bitir()
            continue
        if s.startswith('@hikaye '):
            if cur:
                bitir()
            p = [x.strip() for x in s[8:].split('|')]
            cur = {'id': p[0], 'ic': p[1], 'kapak': p[2], 't': {}, 'c': []}
            out.append(cur)
        elif s.startswith('= '):
            p = [x.strip() for x in s[2:].split('|')]
            cur['t'] = dict(zip(('tr',) + DILLER, p))
        elif s[:3] in ('tr:', 'bs:', 'en:', 'ar:'):
            sent[s[:2]] = s[3:].strip()
        else:
            raise SystemExit(f'dil_hikaye.txt:{no}: anlaşılmayan satır: {s}')
    if cur:
        bitir()
    return out


def parse_sozluk(path=ROOT / 'content/dil_hikaye_sozluk.txt'):
    """## dil başlıkları altında: kelime = Türkçe anlam | açıklama | @kart (Türkçe kart kelimesi)"""
    lex, dil = {d: {} for d in DILLER}, None
    if not path.exists():
        return lex
    for no, ln in enumerate(path.read_text(encoding='utf-8').splitlines(), 1):
        s = ln.strip()
        if s.startswith('## '):
            dil = s[3:].strip()
            continue
        if not s or s.startswith('#'):
            continue
        if '=' not in s:
            raise SystemExit(f'dil_hikaye_sozluk.txt:{no}: "=" yok: {s}')
        k, v = s.split('=', 1)
        parca = [x.strip() for x in v.split('|')]
        kart = next((x[1:].strip() for x in parca[1:] if x.startswith('@')), '')
        aciklama = next((x for x in parca[1:] if x and not x.startswith('@')), '')
        for kk in k.split(','):
            kk = anahtar(dil, kk.strip())
            if kk in lex[dil]:
                raise SystemExit(f'dil_hikaye_sozluk.txt:{no}: {dil} "{kk}" iki kez')
            lex[dil][kk] = {'g': parca[0], 'n': aciklama, 'k': kart}
    return lex


def _kes(token, n):
    """Harekeli kelimeyi n harfte (harekeler harfe bağlı kalarak) böler."""
    say, i = 0, 0
    while i < len(token) and say < n:
        i += 1
        if not HAREKE.match(token[i - 1]):
            say += 1
        while i < len(token) and HAREKE.match(token[i]):
            i += 1
    return token[:i], token[i:]


def ar_coz(tok, lex):
    """Arapça kelime: [(parça (harekeli), anlam, sözlük kaydı ya da None)] ya da None (bulunamadı)."""
    gor = temizle(tok)

    def govde(kn, gg):
        adaylar = [kn] + ([kn[:-1]] if kn.endswith('ا') and len(kn) > 2 else [])
        for a in adaylar:
            if a in lex:
                return [(gg, lex[a]['g'], lex[a])]
        for son in AR_SON:
            if kn.endswith(son) and len(kn) - len(son) >= 2:
                b = kn[:-len(son)]
                for a in [b] + ([b[:-1] + 'ة'] if b.endswith('ت') else []):
                    if a in lex:
                        g1, g2 = _kes(gg, len(b))
                        return [(g1, lex[a]['g'], lex[a]), (g2, AR_SON_ANLAM[son], None)]
        return None

    k = ar_norm(gor)
    r = govde(k, gor)
    if r:
        return r
    for on, parcalar in AR_ON:
        if not k.startswith(on) or len(k) - len(on) < 2:
            continue
        bas, kalan_g = _kes(gor, len(on))
        kalan = k[len(on):]
        ek = (bas, ' + '.join(AR_ON_ANLAM[x] for x in parcalar), None)
        for aday in ([kalan, 'ال' + kalan] if on.endswith('ال') or on == 'لل' else [kalan]):
            r = govde(aday, kalan_g)
            if r:
                return [ek] + r
    return None


def build(kartlar, errors):
    """kartlar: {Türkçe kart kelimesi: görsel yolu}. Hikâye JSON'u döndürür."""
    hik = parse_hikayeler()
    lex = parse_sozluk()
    eksik = {d: {} for d in DILLER}
    out = []
    for h in hik:
        kapak = ''
        ozel = next((ROOT / f'assets/dil_resim/h_{h["id"]}.{u}' for u in ('webp', 'png', 'jpg') if (ROOT / f'assets/dil_resim/h_{h["id"]}.{u}').exists()), None)
        if ozel:
            kapak = str(ozel.relative_to(ROOT))
        elif h['kapak'] in kartlar:
            kapak = kartlar[h['kapak']]
        else:
            errors.append(f'dil_hikaye {h["id"]}: kapak kartı yok: {h["kapak"]}')
        cumleler = []
        for c in h['c']:
            cc = {'tr': c['tr']}
            for d in DILLER:
                kel = []
                for tok in c[d].split():
                    if not temizle(tok):
                        kel.append({'w': tok})
                        continue
                    if d == 'ar':
                        r = ar_coz(tok, lex['ar'])
                    else:
                        k = anahtar(d, tok)
                        r = [(temizle(tok), lex[d][k]['g'], lex[d][k])] if k in lex[d] else None
                    if r is None:
                        eksik[d].setdefault(anahtar(d, tok), c[d])
                        kel.append({'w': tok})
                        continue
                    ana = next((x[2] for x in r if x[2]), {})
                    gor = kartlar.get(ana.get('k', ''), '') if ana.get('k') else ''
                    if ana.get('k') and not gor:
                        errors.append(f'dil_hikaye sözlük: {d} "{tok}": kart kelimesi yok: {ana["k"]}')
                    item = {'w': tok, 'g': ' + '.join(x[1] for x in r) if len(r) > 1 else r[0][1]}
                    if len(r) > 1:
                        item['p'] = [[x[0], x[1]] for x in r]
                    if ana.get('n'):
                        item['n'] = ana['n']
                    if gor:
                        item['r'] = gor
                    kel.append(item)
                cc[d] = {'m': c[d], 'k': kel}
            cumleler.append(cc)
        out.append({'id': h['id'], 'ic': h['ic'], 't': h['t'], 'g': kapak, 'c': cumleler})
    for d in DILLER:
        for k, ornek in eksik[d].items():
            errors.append(f'dil_hikaye sözlük ({d}): "{k}" yok — örn. {ornek}')
    return out, eksik


if __name__ == '__main__':
    gs = json.loads((ROOT / 'assets/content/dil.json').read_text(encoding='utf-8'))['gs']
    kart = {}
    for s in gs:
        for k, w in zip(s['k'], s['w']):
            p = next((f'assets/dil_resim/{k}.{u}' for u in ('webp', 'png', 'jpg') if (ROOT / f'assets/dil_resim/{k}.{u}').exists()), '')
            kart.setdefault(w, p)
    hatalar = []
    _, eksik = build(kart, hatalar)
    if '--eksik' in sys.argv:
        for d in DILLER:
            print(f'## {d} ({len(eksik[d])})')
            for k, o in eksik[d].items():
                print(f'{k}\t{o}')
    else:
        print('\n'.join(hatalar) or 'tamam')
