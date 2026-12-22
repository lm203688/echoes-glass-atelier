#!/usr/bin/env bash
set -e
cd "$(dirname "$0")/.."
mkdir -p tools/cand
run() {
  name=$1; shift
  python3 tools/level_search.py "$@" --out "tools/cand/$name.json" > "tools/cand/$name.log" 2>&1 &
}
run prism_6_3 m --grid 6 --mirrors 3 --prisms 1 --filters 0 --lanterns 3 --walls 3 --sources 1 --min-par 5 --tries 150000 --max-found 20 --seed 21
run prism_6_4 --grid 6 --mirrors 4 --prisms 1 --filters 0 --lanterns 3 --walls 4 --sources 1 --min-par 6 --tries 200000 --max-found 20 --seed 22
run prism_7_4 --grid 7 --mirrors 4 --prisms 1 --filters 0 --lanterns 3 --walls 6 --sources 1 --min-par 6 --tries 250000 --max-found 20 --seed 23
run prism_7_5 --grid 7 --mirrors 5 --prisms 1 --filters 0 --lanterns 3 --walls 7 --sources 1 --min-par 7 --tries 300000 --max-found 20 --seed 24
run dual_7_4 --grid 7 --mirrors 4 --prisms 2 --filters 0 --lanterns 4 --walls 6 --sources 2 --min-par 7 --tries 300000 --max-found 20 --seed 25
run dual_7_5 --grid 7 --mirrors 5 --prisms 2 --filters 0 --lanterns 4 --walls 8 --sources 2 --min-par 8 --tries 400000 --max-found 20 --seed 26
wait
for f in tools/cand/*.log; do echo "== $f"; tail -2 "$f"; done
