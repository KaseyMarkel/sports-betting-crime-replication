# Does legal online sports betting raise property crime? A replication

This repository replicates and stress-tests:

> Mao, K., Ananthakrishnan, U. M., Agarwal, S., & Nagin, D. *The Impact of Online Sports Betting on Crime in the USA.* Replication package: [OSF jc7fu](https://doi.org/10.17605/OSF.IO/JC7FU).

The paper uses a staggered difference-in-differences design on 215 cities (2018–2024). It reports that legalizing online sports betting raised property crime by 74 per 100k per quarter (+13%), driven by larceny and auto theft.

## Summary

- **The published estimates reproduce exactly** from the authors' data and code, so there is no coding error.
- **The estimate survives standard robustness checks:**
  - regional × quarter fixed effects
  - population weights
  - Poisson and log models
  - leave-one-state-out
  - state-level randomization inference
- **Most of it goes away under two stronger tests:**
  1. **Pre-existing trend.** In the authors' longer 2014–2024 panel, the treated states' property crime was already rising relative to the controls for five years before legalization. The main sample has only 4 pre-treatment quarters, too few to detect this. Projecting the trend forward cuts property crime from 66 to about 20 (SE 30) and larceny from 39 to about 7. Neither is distinguishable from zero.
  2. **States that legalized later.** States launching in 2021–2024 (AZ, CT, NY, MA, OH, NC and others) are excluded from the paper. With a heterogeneity-robust estimator (Sun–Abraham), they show no effect: property −0.6 (SE 8.8).
- A small auto-theft effect (about 10 per 100k per quarter, SE 7) cannot be ruled out. It is sensitive to Colorado, and treatment timing overlaps with COVID and the 2021–23 car-theft wave.

Full tables and the remaining issues are in **[FINDINGS.md](FINDINGS.md)**. Raw outputs are in [`results/`](results/).

## Reproduce

Requirements: R (≥ 4.2) with `data.table` and `fixest`.

```bash
./get_data.sh          # downloads the authors' OSF package into ./osf (~20 MB)
./run_all.sh           # runs analysis/01–06, writes logs to results/
```

| Script | What it does |
|---|---|
| `01_replicate_table3.R` | Reproduces the paper's Table 3 exactly |
| `02_inspect.R` | Outlier cities, denominators, sports-city coding |
| `03_robustness.R` | Alternative specifications and leave-one-state-out |
| `04_placebo_late_states.R` | Fake launch dates for later legalizers, using pre-launch data only |
| `05_late_cohort_RI_longpre.R` | Out-of-sample late cohort, randomization inference, 2014+ event study |
| `06_trend_adjusted.R` | Imputation estimator with linear trends, state-block bootstrap |

Scripts 05 and 06 take several minutes (permutations and bootstrap).

## Note

This repository contains no data. All inputs come from the authors' public OSF package, and the analysis code is MIT-licensed. This is an independent reanalysis and has not been reviewed by the original authors.
