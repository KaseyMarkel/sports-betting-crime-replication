#!/usr/bin/env bash
# Run every analysis script from the repo root; logs and CSVs go to results/, figures to figures/
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p output results figures
for f in analysis/0*.R; do
  echo "== $f"
  Rscript "$f" 2>&1 | grep -v "NOTE\|singleton" | tee "results/$(basename "$f" .R).txt"
done
echo "== analysis/08_figures.py"
python3 analysis/08_figures.py
