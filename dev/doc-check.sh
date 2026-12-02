#!/bin/bash
# Сверяет документацию с кодом — запускать после правки index.html и перед коммитом.
#   1) имена в `…` (функции, camelCase-поля, классы .x-y, переменные --x, метки §…),
#      которых нет ни в index.html, ни в sw.js, ни в dev/;
#   2) метки §…, которые есть в коде, но не упомянуты ни в одном документе;
#   3) функции из таблицы ARCHITECTURE §3, стоящие не в своей области §js-….
# Строки, где речь о прошлом («убран», «удалён», «раньше», «было», «больше нет»,
# «вместо»), пропускаются: история имён в документах — нормально.
# Выход 1 — есть расхождения.
set -e
PWA="$(cd "$(dirname "$0")/.." && pwd)"
python3 -I - "$PWA" <<'PY'
import re, sys, os, glob
root = sys.argv[1]
src = open(os.path.join(root, 'index.html'), encoding='utf-8').read()
code = src + open(os.path.join(root, 'sw.js'), encoding='utf-8').read()
for f in glob.glob(os.path.join(root, 'dev', '*')):
    code += open(f, encoding='utf-8', errors='ignore').read()
# Встроенное в браузер и заглушки в примерах — не код приложения.
IGNORE = set('''speechSynthesis createOscillator createMediaStreamDestination contentWindow
sessionStorage setInterval getAnimations animationName visibilityState tabId bench fuzz
renderX renderXxxView showXxxModal saveXxx xxxFlipped noreply gitignore aiff force matrix'''.split())
PAST = re.compile(r'убра|удал|раньше|было|были|был |больше нет|вместо|прежн|старый|старое|старая', re.I)
docs = sorted(glob.glob(os.path.join(root, '*.md')) + glob.glob(os.path.join(root, 'docs', '*.md')))
problems = 0
for f in docs:
    rel = os.path.relpath(f, root)
    for n, line in enumerate(open(f, encoding='utf-8'), 1):
        if PAST.search(line):
            continue
        for span in re.findall(r'`([^`\n]+)`', line):
            for tok in re.findall(r'§(?:css|js)-[a-z0-9-]*[a-z0-9]|(?<![\w/])\.[a-z][\w-]{2,}|\b[a-z][a-zA-Z0-9]{3,}(?=\()|\b[a-z]+[A-Z][a-zA-Z0-9]+\b|--[a-z][\w-]+', span):
                t = tok.lstrip('.') if tok.startswith('.') else tok
                if t in IGNORE or t.lstrip('-') in IGNORE or t in ('md', 'js', 'json', 'html', 'css', 'png', 'sh', 'py', 'xlsx', 'docx', 'csv'):
                    continue
                if t.endswith('-'):
                    continue
                if t not in code:
                    print(f'{rel}:{n}: нет в коде: {tok}')
                    problems += 1

lines = src.split('\n')
labels = [(i, m.group(1)) for i, l in enumerate(lines)
          for m in [re.match(r'\s*(?:/\*|//) (§(?:css|js)-[a-z0-9-]+)', l)] if m]
alldocs = ''.join(open(f, encoding='utf-8').read() for f in docs)
for _, lab in labels:
    if lab not in alldocs:
        print(f'метка {lab} не упомянута ни в одном документе (ARCHITECTURE §3 или screens.md «Все метки»)')
        problems += 1

funcs = {}
for i, l in enumerate(lines):
    m = re.match(r'\s*(?:async )?function (\w+)\s*\(', l)
    if m:
        funcs.setdefault(m.group(1), i)
def region(i):
    r = None
    for li, lab in labels:
        if li <= i and lab.startswith('§js'):
            r = lab
    return r
arch = os.path.join(root, 'ARCHITECTURE.md')
for n, row in enumerate(open(arch, encoding='utf-8'), 1):
    m = re.match(r'\| `(§js-[a-z0-9-]+)` \|', row)
    if not m:
        continue
    for name in re.findall(r'`(\w+)`', row):
        # Строка сама называет чужую область (`withTextLines` (`§js-tokens`)) — не ошибка.
        if name in funcs and region(funcs[name]) != m.group(1) and f'`{region(funcs[name])}`' not in row:
            print(f'ARCHITECTURE.md:{n}: {name} стоит в {region(funcs[name])}, а не в {m.group(1)}')
            problems += 1
print('Документы сходятся с кодом' if not problems else f'\nРасхождений: {problems}')
sys.exit(1 if problems else 0)
PY
