#!/usr/bin/env bash
set -e
cd "$(dirname "$0")/.."
mkdir -p tools/cand
run() { name=$1; shift; python3 tools/level_search.py "$@" --out "tools/cand/$name.json" > "tools/cand/$name.log" 2>&1 & }
# Chapter IV: prism without filters
run P1 --grid 6 --mirrors 3 --prisms 1 --filters 0 --lanterns 3 --walls 3 --sources 1 --min-par 5 --tries 300000 --max-found 18 --seed 101
run P2 --grid 6 --mirrors 4 --prisms 1 --filters 0 --lanterns 3 --walls 4 --sources 1 --min-par 6 --tries 350000 --max-found 18 --seed 102
run P3 --grid 7 --mirrors 4 --prisms 1 --filters 0 --lanterns 3 --walls 6 --sources 1 --min-par 6 --tries 400000 --max-found 18 --seed 103
run P4 --grid 7 --mirrors 5 --prisms 1 --filters 0 --lanterns 3 --walls 7 --sources 1 --min-par 7 --tries 600000 --max-found 18 --seed 104
run P5 --grid 7 --mirrors 4 --prisms 2 --filters 0 --lanterns 4 --walls 6 --sources 2 --min-par 7 --tries 700000 --max-found 18 --seed 105
run P6 --grid 7 --mirrors 5 --prisms 2 --filters 0 --lanterns 4 --walls 7 --sources 2 --min-par 8 --tries 900000 --max-found 18 --seed 106
# Chapter V: one filtered prism
run F1 --grid 6 --mirrors 3 --prisms 1 --filters 1 --lanterns 3 --walls 4 --sources 1 --min-par 5 --tries 500000 --max-found 18 --seed 111
run F2 --grid 6 --mirrors 4 --prisms 1 --filters 1 --lanterns 3 --walls 5 --sources 1 --min-par 6 --tries 600000 --max-found 18 --seed 112
run F3 --grid 7 --mirrors 4 --prisms 1 --filters 1 --lanterns 3 --walls 6 --sources 1 --min-par 6 --tries 600000 --max-found 18 --seed 113
run F4 --grid 7 --mirrors 5 --prisms 1 --filters 1 --lanterns 3 --walls 7 --sources 1 --min-par 7 --tries 900000 --max-found 18 --seed 114
run F5 --grid 7 --mirrors 4 --prisms 1 --filters 2 --lanterns 3 --walls 6 --sources 1 --min-par 6 --tries 1200000 --max-found 18 --seed 115
# Chapter VI: dual light + dye
run X1 --grid 7 --mirrors 4 --prisms 2 --filters 1 --lanterns 3 --walls 6 --sources 2 --min-par 6 --tries 800000 --max-found 18 --seed 121
run X2 --grid 7 --mirrors 5 --prisms 2 --filters 1 --lanterns 4 --walls 7 --sources 2 --min-par 7 --tries 1200000 --max-found 18 --seed 122
run X3 --grid 7 --mirrors 4 --prisms 2 --filters 2 --lanterns 4 --walls 6 --sources 2 --min-par 7 --tries 1400000 --max-found 18 --seed 123
run X4 --grid 7 --mirrors 5 --prisms 2 --filters 2 --lanterns 5 --walls 8 --sources 2 --min-par 8 --tries 1800000 --max-found 18 --seed 124
wait
for f in tools/cand/*.log; do printf "%-28s " "$(basename "$f")"; tail -1 "$f"; done
