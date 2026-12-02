#!/bin/bash
# Живая карта index.html по меткам §… — всегда совпадает с кодом (документы
# могут отстать, эта карта — нет). Быстрее, чем читать ARCHITECTURE §3.
#   dev/map.sh               — все метки: строка начала, число строк, описание
#   dev/map.sh js-flashcards — функции области (часть имени метки) с номерами строк
#   dev/map.sh stepFlashcard — где функция: строка, область, первая строка комментария над ней
#   dev/map.sh -s state      — поля state с комментарием над каждым (§js-state)
set -e
PWA="$(cd "$(dirname "$0")/.." && pwd)"
python3 -I - "$PWA/index.html" "$@" <<'PY'
import re, sys
path, args = sys.argv[1], sys.argv[2:]
lines = open(path, encoding='utf-8').read().split('\n')
labels = []
for i, l in enumerate(lines):
    m = re.match(r'\s*(?:/\*|//) (§(?:css|js)-[a-z0-9-]+)\s*(?:—\s*(.*?))?\s*(?:\*/)?$', l)
    if m:
        labels.append((i, m.group(1), (m.group(2) or '').strip()))
func_re = re.compile(r'^\s*(?:async )?function (\w+)\s*\(|^\s{8}(?:const|let) (\w+)\s*=\s*(?:async\s*)?(?:function\b|\([^)]*\)\s*=>)')
funcs = []
for i, l in enumerate(lines):
    m = func_re.match(l)
    if m:
        funcs.append((i, m.group(1) or m.group(2)))

def region_of(i, kind='§js'):
    r = None
    for li, lab, _ in labels:
        if li <= i and lab.startswith(kind):
            r = lab
    return r

def comment_above(i):
    out = []
    j = i - 1
    while j >= 0 and re.match(r'\s*//', lines[j]) and not re.match(r'\s*// §', lines[j]):
        out.append(lines[j].strip()[2:].strip())
        j -= 1
    return ' '.join(reversed(out))

if not args:
    for n, (li, lab, desc) in enumerate(labels):
        end = labels[n + 1][0] if n + 1 < len(labels) else len(lines)
        print(f'{li + 1:>6} {end - li:>5}  {lab:<34} {desc}')
    print(f'\n{len(labels)} меток, {len(funcs)} функций, {len(lines)} строк. '
          'Метка — начало области, конец — следующая метка той же кучи (css/js).')
    sys.exit()

q = args[0]
if q == '-s':
    start = next(li for li, lab, _ in labels if lab == '§js-state')
    i = next(k for k in range(start, len(lines)) if re.match(r'\s*let state = \{', lines[k]))
    depth, buf = 0, []
    for k in range(i, len(lines)):
        l = lines[k]
        m = re.match(r'^ {12}(\w+):', l)
        if depth == 1 and m:
            c = ' '.join(buf)
            print(f'{k + 1:>6}  {m.group(1):<28} {c[:160]}')
        if depth == 1:
            s = l.strip()
            buf = buf + [s[2:].strip()] if s.startswith('//') else []
        depth += l.count('{') - l.count('}')
        if depth <= 0 and k > i:
            break
    sys.exit()

hits = [x for x in labels if q in x[1]]
if hits and not re.match(r'^[a-z]+[A-Z]', q):
    for li, lab, desc in hits:
        n = labels.index((li, lab, desc))
        nxt = [x[0] for x in labels[n + 1:] if x[1][:4] == lab[:4]]
        end = nxt[0] if nxt else len(lines)
        print(f'== {lab} (строки {li + 1}–{end}) {desc}')
        for fi, name in funcs:
            if li <= fi < end:
                c = comment_above(fi)
                print(f'{fi + 1:>6}  {name:<40} {c[:110]}')
    sys.exit()

found = False
for fi, name in funcs:
    if name == q or (q.lower() in name.lower() and len(q) >= 4):
        found = True
        c = comment_above(fi)
        print(f'{fi + 1:>6}  {name:<40} {region_of(fi)}  {c[:140]}')
if not found:
    print('Не найдено ни метки, ни функции. Все метки: dev/map.sh')
PY
