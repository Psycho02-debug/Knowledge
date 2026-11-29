#!/bin/bash
# После git push: ждёт сборку GitHub Pages для текущего коммита (до ~4 мин) и
# сверяет версию sw.js на сайте с локальной. Код выхода 1 — выкладка не прошла.
PWA="$(cd "$(dirname "$0")/.." && pwd)"
SHA=$(git -C "$PWA" rev-parse --short=7 HEAD)
WANT=$(head -1 "$PWA/sw.js")
for i in $(seq 1 16); do
  R=$(curl -s "https://api.github.com/repos/Psycho02-debug/Knowledge/actions/runs?per_page=1" | python3 -I -c "import json,sys; d=json.load(sys.stdin)['workflow_runs'][0]; print(d['head_sha'][:7], d['status'], d['conclusion'])")
  echo "$R"
  case "$R" in
    "$SHA completed success") break ;;
    "$SHA completed"*) echo "Сборка упала: пустой коммит «Повторная публикация», пуш и снова dev/deploy-check.sh"; exit 1 ;;
  esac
  sleep 15
done
GOT=$(curl -s "https://psycho02-debug.github.io/Knowledge/sw.js?nocache=$(date +%s)" | head -1)
echo "на сайте: $GOT"
[ "$GOT" = "$WANT" ] && echo "Выкладка прошла" || { echo "Версия не совпала (ожидалась: $WANT). Очередь — https://www.githubstatus.com"; exit 1; }
