#!/bin/bash
# Проверка index.html без браузера: синтаксис основного скрипта (node --check),
# баланс /* */ в стилях, отсутствие повторов меток «§».
set -e
PWA="$(cd "$(dirname "$0")/.." && pwd)"
TMP="$(mktemp -d)"
python3 -I - "$PWA/index.html" "$TMP/main.js" <<'PY'
import re, sys, collections
s = open(sys.argv[1], encoding='utf-8').read()
scripts = re.findall(r'<script>(.*?)</script>', s, re.S)
open(sys.argv[2], 'w', encoding='utf-8').write(max(scripts, key=len))
css = re.search(r'<style>(.*?)</style>', s, re.S).group(1)
assert css.count('/*') == css.count('*/'), 'В стилях не закрыт комментарий /* */'
dup = [k for k, v in collections.Counter(re.findall(r'§([a-z0-9-]+) —', s)).items() if v > 1]
assert not dup, 'Повтор меток: ' + ', '.join(dup)
PY
node --check "$TMP/main.js"
rm -rf "$TMP"
echo "index.html: скрипт и стили в порядке"
