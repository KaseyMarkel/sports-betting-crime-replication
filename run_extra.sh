#!/usr/bin/env bash
# Round-2 analyses that need external data in data_ext/ (see README, Reproduce)
set -euo pipefail
cd "$(dirname "$0")"
export R_LIBS_USER="${R_LIBS_USER:-$PWD/Rlib}"
for f in analysis/1[0-5]*.R; do
  echo "== $f"; Rscript "$f" 2>&1 | grep -v "NOTE\|singleton" > "results/$(basename "${f%.R}").txt"
done
python3 analysis/08_figures.py
