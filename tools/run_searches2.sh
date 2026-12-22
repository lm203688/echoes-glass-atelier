#!/usr/bin/env bash
set -e
cd "$(dirname "$0")/.."
mkdir -p tools/cand
run() { name=$1; shift; python3 tools/level_search.py "$@" --out "tools/cand/$name.json" > "tools/cand/$name.log" 2>&1 & }
run filter_6_1 --grid 6 --mirrors 3 --prisms 1 --filters 1 --lanterns 3 --walls 4 --sources 1 --min-par 5 --tries 250000 --max-found 18 --seed 31
run filter_6_2 --grid 6 --mirrors 3 --prisms 1 --filters 2 --lanterns 3 --walls 4 --sources 1 --min-par 5 --tries 300000 --max-found 18 --seed 32
run filter_7_1 --grid 7 --mirrors 4 --prisms 1 --filters 1 --lanterns 3 --walls 6 --sources 1 --min-par 6 --tries 300000 --max-found 18 --seed 33
run filter_7_2 --grid 7 --mirrors 5 --prisms 1 --filters 2 --lanterns 3 --walls 7 --sources 1 --min-par 7 --tries 400000 --max-found 18 --seed 34
run filter_dual_1 --grid 7 --mirrors 5 --prisms 2 --filters 1 --lanterns 4 --walls 7 --sources 2 --min-par 8 --tries 500000 --max-found 18 --seed 35
run filter_dual_2 --grid 7 --mirrors 5 --prisms 2 --filters 2 --lanterns 5 --walls 8 --sources 2 --min-par 9 --tries 600000 --max-found 18 --seed 36
wait
for f in tools/cand/filter*.log; do echo "== $f"; tail -2 "$f"; done
