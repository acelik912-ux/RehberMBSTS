"""Konu ağacı çıktıları: konu_agaci.json, soru_konu.json, soru_kume.json, karisan.json.

build_content.py sorular ve sınavlar yazıldıktan sonra build(allent, errors) çağırır.
Soru dosyalarına dokunmaz; yalnız kimlikle (s:<sınav>:<sıra>, q:<sıra>) işaret eden dosyalar üretir.
Benzer soru kümeleri için scikit-learn gerekir; yoksa önceki soru_kume.json korunur.
"""
import collections
import json
import os
import pathlib
import re

import konu_agaci as K

ROOT = pathlib.Path(__file__).resolve().parents[1]
OUT = ROOT / 'assets/content'

ALAN_AD = {
    'fikih': 'Fıkıh ve İlmihal', 'kuran': "Kur'an Bilgisi", 'tefsir': 'Tefsir', 'kelam': 'Akaid ve Kelam',
    'hadis': 'Hadis', 'siyer': 'Siyer ve İslam Tarihi', 'mezhep': 'Mezhepler Tarihi', 'dinler': 'Dinler Tarihi',
}
ALAN_SIRA = ['fikih', 'kuran', 'tefsir', 'kelam', 'hadis', 'siyer', 'mezhep', 'dinler']

# Otomatik sınıflamanın yanlış koyduğu ya da başka alanın konusuna ait maddeler.
MADDE_KONU = {
    'takiye': 'm-sia', 'sia-kavramlari': 'm-sia', 'beda': 'm-sia', 'imamet': 'm-sia',
    'sayi-sekilleri': None,  # yöntem, konu değil: Görsel hafıza bölümüne gider
}
# Başka alanda duran ama bu alt konuyu doğrudan anlatan maddeler (madde taşınmaz, yalnız bağlanır).
MADDE_EK = {
    'm-itikadi': ['haricilik', 'murcie', 'kaderiyye', 'cehmiyye', 'mutezile', 'usul-i-hamse', 'esarilik', 'maturidilik', 'murtekib-i-kebire'],
    'm-fikhi': ['hanefi', 'maliki', 'safii', 'hanbeli'],
    'q-sure': ['kisa-sureler'],
}

SAYI = {'bir', 'iki', 'uc', 'dort', 'bes', 'alti', 'yedi', 'sekiz', 'dokuz', 'on', 'yirmi', 'otuz', 'kirk', 'elli', 'yuz'}


def _lemma(t):
    t = re.sub(r"['’](e|a|ye|ya|de|da|te|ta|ı|i|u|ü|nın|nin|nun|nün|ın|in|un|ün)$", '', t.strip().rstrip('.'))
    t = re.sub(r'(dır|dir|dur|dür|tır|tir|tur|tür)$', '', t)
    n = K.norm(t).strip()
    return re.sub(r'^hz ', '', n)


def _terim_mi(t, n):
    if not (1 <= len(n.split()) <= 3):
        return False
    if re.search(r'\d|\b(ve|yalniz|hepsi|hicbiri)\b', n) or re.search(r'\b[IVX]+\b', t):
        return False
    return not all(w in SAYI for w in n.split())


def _karisan(qs, q_konu):
    """Doğru cevapla çeldiricinin yan yana gelme sayısından karışan kavram kümeleri."""
    import networkx as nx
    from networkx.algorithms.community import greedy_modularity_communities
    disp = collections.defaultdict(collections.Counter)
    pc = collections.Counter()
    for _, q in qs:
        c = int(q['c'])
        L = [(t, _lemma(t)) for t in q['s']]
        if not _terim_mi(*L[c]):
            continue
        for j, (t, n) in enumerate(L):
            if j == c or not _terim_mi(t, n) or n == L[c][1]:
                continue
            a, b = sorted((L[c][1], n))
            pc[(q['a'], a, b)] += 1
        for t, n in L:
            disp[n][t.strip().rstrip('.')] += 1
    G = nx.Graph()
    for (ar, a, b), w in pc.items():
        if w >= 4:
            G.add_edge((ar, a), (ar, b), weight=w)
    out = []
    for c in greedy_modularity_communities(G, weight='weight', resolution=1.3):
        if len(c) < 2:
            continue
        sub = G.subgraph(c)
        w = sum(d['weight'] for _, _, d in sub.edges(data=True))
        dugum = sorted(c, key=lambda x: -sub.degree(x, weight='weight'))
        adlar = []
        for ar, n in dugum:
            # "Haramdır" yerine "Haram": ekli biçim yalnız tek biçimse kalır
            bic = [f for f, _ in disp[n].most_common()]
            yalin = [f for f in bic if not re.search(r"(dır|dir|dur|dür|tır|tir|tur|tür)$|['’][a-zıüöç]{1,3}$", f)]
            adlar.append((yalin or bic)[0])
        ar = dugum[0][0]
        # kümenin konusu: doğru cevabı bu kavramlardan biri olan soruların en sık konusu
        # önce kavramların kendi adından; olmazsa doğru cevabı bu kavramlardan biri olan soruların en sık konusundan
        k, _, _ = K.sinifla(ar, ' '.join(adlar), adlar, 0, '')
        if not k:
            lem = {n for _, n in dugum}
            kc = collections.Counter(q_konu[kid] for kid, q in qs if q['a'] == ar and q_konu.get(kid) and _lemma(q['s'][int(q['c'])]) in lem)
            k = min(kc.items(), key=lambda kv: (-kv[1], kv[0]))[0] if kc else None  # eşitlikte sabit seçim
        out.append({'a': ar, 'w': w, 'k': adlar[:9], 'konu': k})
    # Kararlılık: önceki derlemede aynı kavram kümesinin konusu neyse o korunur (yeniden derleme bağları oynatmasın).
    eski = {}
    if (OUT / 'karisan.json').exists():
        for x in json.loads((OUT / 'karisan.json').read_text(encoding='utf-8')):
            eski[(x['a'], frozenset(x['k']))] = x['konu']
    for x in out:
        x['konu'] = eski.get((x['a'], frozenset(x['k'])), x['konu'])
    out.sort(key=lambda x: (-x['w'], x['a'], x['k']))
    return out


def _kumeler(qs):
    """Neredeyse aynı bilgiyi soran sorular: kök benzerliği + aynı cevap (alan içinde)."""
    from sklearn.feature_extraction.text import TfidfVectorizer
    from sklearn.metrics.pairwise import cosine_similarity
    import numpy as np
    stem = [K.norm(q['q']).strip() for _, q in qs]
    ans = [K.norm(q['s'][int(q['c'])]).strip() for _, q in qs]
    S = TfidfVectorizer(ngram_range=(1, 2), sublinear_tf=True).fit_transform(stem)
    A = TfidfVectorizer().fit_transform(ans)
    alan = [q['a'] for _, q in qs]
    par = list(range(len(qs)))

    def bul(x):
        while par[x] != x:
            par[x] = par[par[x]]
            x = par[x]
        return x
    for i0 in range(0, len(qs), 1000):
        ss = cosine_similarity(S[i0:i0 + 1000], S)
        aa = cosine_similarity(A[i0:i0 + 1000], A)
        for r in range(ss.shape[0]):
            i = i0 + r
            for j in np.where(((ss[r] >= 0.55) & (aa[r] >= 0.6)) | (ss[r] >= 0.85))[0]:
                if j > i and alan[i] == alan[j]:
                    par[bul(i)] = bul(int(j))
    cl = collections.defaultdict(list)
    for i in range(len(qs)):
        cl[bul(i)].append(qs[i][0])
    return sorted((v for v in cl.values() if len(v) > 1), key=lambda v: (-len(v), v[0]))


def build(allent, errors):
    qs = K.tum_sorular()
    ids = [kid for a in ALAN_SIRA for kid, _, _ in K.AGAC[a]]
    idx = {k: i for i, k in enumerate(ids)}
    ad = {kid: n for subs in K.AGAC.values() for kid, n, _ in subs}
    alan_of = {kid: a for a, subs in K.AGAC.items() for kid, _, _ in subs}

    # bağ doğrulaması
    for k in ids:
        if k not in K.BAG:
            errors.append(f'konu bağı yok: {k}')
    for k, v in K.BAG.items():
        if k not in idx:
            errors.append(f'bilinmeyen konu: {k}')
        for r in ('on', 'ilg', 'kars'):
            for x in v.get(r, []):
                if x not in idx:
                    errors.append(f'konu bağı kırık: {k} {r} -> {x}')
                if x == k:
                    errors.append(f'konu kendine bağlı: {k}')
    for a in ALAN_SIRA:
        try:
            K.sira(a)
        except ValueError as e:
            errors.append(f'ön koşul döngüsü ({a}): {e}')

    # sorular → konu
    say = collections.Counter()
    q_konu = {}
    sk = {'s': [], 'q': []}
    sinav = collections.defaultdict(list)
    dogru = collections.defaultdict(str)  # sınav no → 60 sorunun doğru şıkkı ("0".."4"); konu durumu için
    for kid, q in qs:
        k, _, _ = K.sinifla(q['a'], q['q'], q['s'], int(q['c']), q.get('x', ''))
        v = idx[k] if k else -1
        q_konu[kid] = k
        if k:
            say[k] += 1
        if kid.startswith('s:'):
            _, n, i = kid.split(':')
            sinav[int(n)].append(v)
            dogru[int(n)] += str(int(q['c']))
        else:
            sk['q'].append(v)
    nolar = sorted(sinav)
    sk['n'] = nolar
    sk['s'] = [sinav[n] for n in nolar]
    sk['c'] = [dogru[n] for n in nolar]

    # maddeler → konu
    madde = collections.defaultdict(list)
    for e in allent.values():
        if e['id'] in MADDE_KONU:
            k = MADDE_KONU[e['id']]
        else:
            txt = ' '.join([e['t']] + e.get('k', []))
            k, _, _ = K.sinifla(e['a'], txt + ' ' + e.get('g', ''), [e.get('o', '')], 0, e.get('b', '')[:400])
        if k:
            madde[k].append(e['id'])
        elif e['id'] not in MADDE_KONU:
            errors.append(f'maddenin konusu bulunamadı: {e["id"]}')
    for k, l in MADDE_EK.items():
        for m in l:
            if m not in allent:
                errors.append(f'MADDE_EK maddesi yok: {k} -> {m}')
            elif m not in madde[k]:
                madde[k].append(m)

    sonra = collections.defaultdict(list)
    for k in ids:
        for o in K.BAG.get(k, {}).get('on', []):
            sonra[o].append(k)

    konular = []
    for k in ids:
        b = K.BAG.get(k, {})
        konular.append({
            'id': k, 'a': alan_of[k], 'ad': ad[k], 'n': say[k],
            'on': b.get('on', []), 'sn': sonra[k], 'ilg': b.get('ilg', []), 'kars': b.get('kars', []),
            'm': madde[k],
        })
    agac = {'alanlar': [{'id': a, 'ad': ALAN_AD[a], 's': K.sira(a)} for a in ALAN_SIRA], 'konular': konular}
    (OUT / 'konu_agaci.json').write_text(json.dumps(agac, ensure_ascii=False, separators=(',', ':')), encoding='utf-8')
    (OUT / 'soru_konu.json').write_text(json.dumps(sk, separators=(',', ':')), encoding='utf-8')

    try:
        kume = _kumeler(qs)
        (OUT / 'soru_kume.json').write_text(json.dumps(kume, separators=(',', ':')), encoding='utf-8')
    except ImportError:
        print('uyarı: scikit-learn yok, soru_kume.json güncellenmedi')
        kume = json.loads((OUT / 'soru_kume.json').read_text(encoding='utf-8')) if (OUT / 'soru_kume.json').exists() else []
    # Karışan kavram kümeleri: topluluk bulma, Python'un rastgele dize karması yüzünden her çalıştırmada
    # eşitlikleri farklı bozabiliyor. Bu yüzden dosya varsa korunur; yalnız KARISAN_YENILE=1 ile yeniden üretilir.
    kf = OUT / 'karisan.json'
    if kf.exists() and os.environ.get('KARISAN_YENILE') != '1':
        kar = json.loads(kf.read_text(encoding='utf-8'))
    else:
        try:
            kar = _karisan(qs, q_konu)
            kf.write_text(json.dumps(kar, ensure_ascii=False, separators=(',', ':')), encoding='utf-8')
        except ImportError:
            print('uyarı: networkx yok, karisan.json güncellenmedi')
            kar = []
    for x in kar:
        if x.get('konu') and x['konu'] not in idx:
            errors.append(f'karışan kümede bilinmeyen konu: {x["konu"]}')

    gecerli = {kid for kid, _ in qs}
    for v in kume:
        for x in v:
            if x not in gecerli:
                errors.append(f'soru kümesinde geçersiz soru: {x}')
    eslesen = sum(say.values())
    print(f'konu ağacı: {len(ids)} alt konu, {eslesen}/{len(qs)} soru eşleşti, {len(kume)} aynı bilgi kümesi, {len(kar)} karışan kavram kümesi')
