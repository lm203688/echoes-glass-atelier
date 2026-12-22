#!/usr/bin/env bash
set -e
cd "$(dirname "$0")/.."
mkdir -p tools/cand
run() { name=$1; shift; python3 tools/level_search.py "$@" --out "tools/cand/$name.json" > "tools/cand/$name.log" 2>&1 & }
run filter_6_1b --grid 6 --mirrors 4 --prisms 1 --filters 1 --lanterns 3 --walls 5 --sources 1 --min-par 6 --tries 500000 --max-found 15 --seed 41
run filter_7_1b --grid 7 --mirrors 5 --prisms 1 --filters 1 --lanterns 3 --walls 8 --sources 1 --min-par 7 --tries 700000 --max-found 15 --seed 42
run filter_7_2b --grid 7 --mirrors 4 --prisms 1 --filters 2 --lanterns 3 --walls 6 --sources 1 --min-par 6 --tries 700000 --max-found 15 --seed 43
run filter_dual_3l --grid 7 --mirrors 4 --prisms 2 --filters 1 --lanterns 3 --walls 6 --sources 2 --min-par 6 --tries 700000 --max-found 18 --seed 44
run filter_dual_4l --grid 7 --mirrors 5 --prisms 2 --filters 1 --lanterns 4 --walls 7 --sources 2 --min-par 7 --tries 900000 --max-found 18 --seed 45
run filter_dual_2f --grid 7 --mirrors 4 --prisms 2 --filters 2 --lanterns 4 --walls 6 --sources 2 --min-par 7 --tries 900000 --max-found 18 --seed 46
wait
for f in tools/cand/filter_6_1b.log tools/cand/filter_7_1b.log tools/cand/filter_7_2b.log tools/cand/filter_dual_*.log; do echo "== $f"; tail -2 "$f"; done
