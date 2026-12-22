#!/usr/bin/env bash
set -e
cd "$(dirname "$0")/.."
mkdir -p tools/cand2
run() { name=$1; shift; python3 tools/level_search.py "$@" --out "tools/cand2/$name.json" > "tools/cand2/$name.log" 2>&1 & }
run F1 --grid 6 --mirrors 3 --prisms 1 --filters 1 --lanterns 3 --walls 4 --sources 1 --min-par 5 --tries 800000 --max-found 12 --seed 201
run F2 --grid 6 --mirrors 4 --prisms 1 --filters 1 --lanterns 3 --walls 5 --sources 1 --min-par 6 --tries 1000000 --max-found 12 --seed 202
run F3 --grid 7 --mirrors 4 --prisms 1 --filters 1 --lanterns 3 --walls 6 --sources 1 --min-par 6 --tries 1000000 --max-found 12 --seed 203
run F4 --grid 7 --mirrors 5 --prisms 1 --filters 1 --lanterns 3 --walls 7 --sources 1 --min-par 7 --tries 1600000 --max-found 12 --seed 204
run F5 --grid 7 --mirrors 4 --prisms 1 --filters 2 --lanterns 3 --walls 6 --sources 1 --min-par 6 --tries 1800000 --max-found 12 --seed 205
run F5b --grid 7 --mirrors 5 --prisms 1 --filters 2 --lanterns 3 --walls 7 --sources 1 --min-par 7 --tries 2200000 --max-found 12 --seed 206
run X1 --grid 7 --mirrors 4 --prisms 2 --filters 1 --lanterns 3 --walls 6 --sources 2 --min-par 6 --tries 1500000 --max-found 12 --seed 207
run X2 --grid 7 --mirrors 5 --prisms 2 --filters 1 --lanterns 4 --walls 7 --sources 2 --min-par 7 --tries 2400000 --max-found 12 --seed 208
run X3 --grid 7 --mirrors 4 --prisms 2 --filters 2 --lanterns 4 --walls 6 --sources 2 --min-par 7 --tries 2400000 --max-found 12 --seed 209
run X4 --grid 7 --mirrors 4 --prisms 2 --filters 1 --lanterns 4 --walls 6 --sources 2 --min-par 7 --tries 2400000 --max-found 12 --seed 210
wait
for f in tools/cand2/*.log; do printf "%-16s " "$(basename "$f")"; tail -1 "$f"; done
