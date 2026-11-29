#!/bin/bash
# Поднимает версию кэша в первой строке sw.js: zapominalka-vN → vN+1. Печатает новую.
set -e
SW="$(cd "$(dirname "$0")/.." && pwd)/sw.js"
N=$(head -1 "$SW" | sed -E "s/.*zapominalka-v([0-9]+).*/\1/")
sed -i '' -E "1s/zapominalka-v$N/zapominalka-v$((N+1))/" "$SW"
head -1 "$SW"
