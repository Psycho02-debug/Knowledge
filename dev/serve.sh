#!/bin/bash
# Копирует сайт в папку, которую может читать сервер (scratchpad сессии), и
# прописывает запись «pwa-dev» в ../.claude/launch.json. Записи прошлых сессий
# с несуществующими папками удаляет.
#   dev/serve.sh <scratchpad>/site [порт]   — первый раз и после каждой правки
# Дальше: preview_start {name: "pwa-dev"} → navigate http://localhost:<порт>/?v=<число>
set -e
DEST="$1"; PORT="${2:-8047}"
[ -n "$DEST" ] || { echo "Нужна папка: dev/serve.sh <scratchpad>/site [порт]"; exit 1; }
PWA="$(cd "$(dirname "$0")/.." && pwd)"
mkdir -p "$DEST"
rsync -a --delete --exclude .git --exclude graphify-out --exclude '_*' "$PWA/" "$DEST/"
python3 -I - "$PWA/../.claude/launch.json" "$DEST" "$PORT" <<'PY'
import json, os, re, sys
path, dest, port = sys.argv[1], sys.argv[2], int(sys.argv[3])
try:
    data = json.load(open(path, encoding='utf-8'))
except FileNotFoundError:
    os.makedirs(os.path.dirname(path), exist_ok=True)
    data = {"version": "0.0.1", "configurations": []}
def alive(c):
    m = re.search(r"directory='([^']+)'", ' '.join(c.get('runtimeArgs', [])))
    return not m or os.path.isdir(m.group(1))
cfgs = [c for c in data['configurations'] if c.get('name') != 'pwa-dev' and alive(c)]
cmd = ("import http.server,functools; http.server.test(HandlerClass=functools.partial("
       f"http.server.SimpleHTTPRequestHandler, directory='{dest}'), port={port}, bind='127.0.0.1')")
cfgs.append({"name": "pwa-dev", "runtimeExecutable": "python3", "runtimeArgs": ["-I", "-c", cmd], "port": port})
data['configurations'] = cfgs
json.dump(data, open(path, 'w', encoding='utf-8'), indent=2, ensure_ascii=False)
PY
echo "Скопировано в $DEST. Сервер: pwa-dev, порт $PORT. Адрес: http://localhost:$PORT/?v=$(date +%s)"
