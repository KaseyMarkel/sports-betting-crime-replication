#!/usr/bin/env bash
# Run every analysis script from the repo root; logs go to results/
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p output results
for f in analysis/0*.R; do
  echo "== $f"
  Rscript "$f" 2>&1 | grep -v "NOTE\|singleton" | tee "results/$(basename "$f" .R).txt"
done
