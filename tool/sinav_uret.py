#!/usr/bin/env python3
"""content/sinav_kaynak/NNN.txt (kısa yazım) -> content/sinav/sNNN.txt (şıklar karıştırılmış, doğru işaretli).
Kaynak biçimi (bloklar boş satırla ayrılır):
  ?? alan
  Soru metni
  + doğru şık
  - yanlış şık (4 tane)
  = açıklama
Şık sırası sınav no + soru sırasına bağlı sabit tohumla karıştırılır; doğru şık harfleri dengeli dağıtılır."""
import random, re, sys
from pathlib import Path
ROOT = Path(__file__).resolve().parent.parent
ONCUL = ['Yalnız I', 'Yalnız II', 'Yalnız III', 'Yalnız IV', 'I ve II', 'I ve III', 'I ve IV', 'II ve III', 'II ve IV', 'III ve IV', 'I, II ve III', 'I, II ve IV', 'I, III ve IV', 'II, III ve IV', 'I, II, III ve IV']
def main():
    for f in sorted((ROOT / 'content/sinav_kaynak').glob('*.txt')):
        n = int(f.stem)
        out = []
        blocks = [b for b in re.split(r'\n\s*\n', f.read_text(encoding='utf-8').strip()) if b.strip()]
        # doğru şık konumları: 60 soruda her harf 12 kez, karışık sırada
        pos = [i % 5 for i in range(len(blocks))]
        random.Random(n * 7919).shuffle(pos)
        for bi, b in enumerate(blocks):
            lines = [l.rstrip() for l in b.strip().split('\n') if l.strip()]
            alan = lines[0][3:].strip()
            q, dogru, yanlis, x = [], None, [], ''
            for l in lines[1:]:
                if l.startswith('+ '): dogru = l[2:].strip()
                elif l.startswith('- '): yanlis.append(l[2:].strip())
                elif l.startswith('= '): x = l[2:].strip()
                else: q.append(l.strip())
            assert dogru and len(yanlis) == 4, f'{n}/{bi+1}: şık sayısı'
            random.Random(n * 100 + bi).shuffle(yanlis)
            opts = yanlis[:pos[bi]] + [dogru] + yanlis[pos[bi]:]
            # Öncüllü sorularda şıklar ÖSYM'deki gibi sabit sırada durur (Yalnız I, Yalnız II, ... I, II ve III).
            if all(o in ONCUL for o in opts):
                opts.sort(key=ONCUL.index)
                pos[bi] = opts.index(dogru)
            out.append(f'?? {alan}\n' + '\n'.join(q) + '\n' + '\n'.join(('*' if i == pos[bi] else '') + 'ABCDE'[i] + ') ' + o for i, o in enumerate(opts)) + f'\n= {x}')
        (ROOT / f'content/sinav/s{n:03d}.txt').write_text('\n\n'.join(out) + '\n', encoding='utf-8')
main()
