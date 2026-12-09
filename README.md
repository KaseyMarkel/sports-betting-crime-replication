# Did legal online sports betting raise property crime? A replication

Since the Supreme Court struck down the federal ban in 2018, most US states have legalized online sports betting. A
recent working paper argues this caused a large rise in theft:

> Mao, K., Ananthakrishnan, U. M., Agarwal, S., & Nagin, D. *The Impact of Online Sports Betting on Crime in the
> USA.* Replication package: [OSF jc7fu](https://doi.org/10.17605/OSF.IO/JC7FU).

The paper compares 215 cities in states that launched online betting in 2019–2021 with cities in states that never
did, using a difference-in-differences design. It reports that legalization raised property crime by **74 per
100,000 people per quarter, about 13%**, mostly through larceny and auto theft. Its proposed mechanism is that
gambling losses push some bettors into theft.

This repository reproduces the paper from the authors' own data and code, then tests whether the effect is caused
by betting or by something else that differs between the states. Everything can be rebuilt with two commands
([Reproduce](#reproduce)).

## Summary

![how the estimate changes](figures/fig1_estimates_summary.png)

*Figure 1. Estimated effect of legalization (dot) with 95% confidence interval (line), in crimes per 100k people per
quarter. Blue: numbers published in the paper and its appendix. Orange: this reanalysis.*

- **The published numbers reproduce exactly.** The authors' code and data give Table 3 to the last digit, so there
  is no coding error ([section 2](#2-the-published-numbers-reproduce-exactly)).
- **The effect survives the usual robustness checks**: regional time effects, population weights, count models,
  dropping any one state, and shuffling launch dates across states ([section 3](#3-the-usual-robustness-checks-pass)).
- **The treated states were already pulling away from the controls before legalization.** The main sample has only
  one year of data before launch. The authors' own 2014–2024 panel shows the gap narrowing steadily from 2014,
  mainly because crime in the control states (half of them in Texas) fell faster. Extending that pre-existing trend
  cuts the property-crime effect from 66 to about 20 (SE 30) and the larceny effect from 39 to about 7
  ([section 4](#4-the-trend-was-already-there)).
- **States that legalized later show no effect.** The paper leaves out the nine states that launched in 2021Q3–2024.
  Using a method built for staggered rollouts, their effect on property crime is −0.6 (SE 8.8)
  ([section 5](#5-the-states-that-legalized-later-show-no-effect)).
- **What remains is a possible auto-theft effect of about 10 per 100k per quarter (SE 7).** It is driven by Colorado
  and peaks in 2022–23, the years of the national surge in car thefts. The "sports city" result rests on three
  cities ([section 6](#6-auto-theft-and-the-sports-city-result)).
- **Nothing is corrected for multiple comparisons, and many tests go unreported.** The authors' code runs about 340
  regressions; the paper reports 53. After a family-wise correction across the nine main outcomes, auto theft, the
  paper's featured result, is no longer significant (Holm p = 0.22). Unreported interactions show the "effect" is
  *larger* in high-income cities and *smaller* in high-poverty ones, the opposite of what a financial-distress
  mechanism predicts ([section 7](#7-multiple-comparisons-and-unreported-tests)).

**Bottom line:** the +13% headline mostly reflects which states legalized, not what legalization did. The data cannot
rule out a small effect on auto theft, but they do not establish one.

## 1. The design and the sample

![sample map](figures/fig2_sample_map.png)

*Figure 2. Cities in each state (numbers) by group. Blue and orange make up the paper's main sample. Green states
legalized later. The paper drops them, but they serve here as an independent test.*

| Group | States | Cities |
|---|---|---|
| Treated: online betting launched 2019Q1–2021Q1 | CO, IL, IN, MI, NH, OR, PA, RI, TN, VA | 79 |
| Control: never legalized online betting | CA, GA, HI, ID, MN, MO, MS, ND, NE, SD, TX, UT, WA, WI | 136 |
| Later legalizers (not in the paper's sample) | AR, AZ, CT, KY, MA, NC, NY, OH, WY | 98 |

Two features matter later:
- **The groups are lopsided.** 64 of the 79 treated cities are in four states (CO, MI, OR, VA). Half the controls
  (67) are in Texas.
- **Launch dates coincide with COVID.** Colorado and Illinois launched in 2020Q2, the first COVID quarter,
  Tennessee in 2020Q4, and Michigan and Virginia in 2021Q1. For most treated cities, "after legalization" is also
  "after COVID".

The outcome is reported crimes per 100k residents per quarter, from the Real-Time Crime Index (2018–2024), with city
and quarter fixed effects and standard errors clustered by state.

## 2. The published numbers reproduce exactly

| | Property | Auto theft | Larceny | Burglary |
|---|---|---|---|---|
| Paper, Table 3 | 73.9 (22.8) | 23.8 (10.4) | 42.5 (12.9) | 7.58 (4.16) |
| This replication | 73.9 (22.8) | 23.8 (10.4) | 42.5 (12.9) | 7.58 (4.16) |

![paper event study](figures/fig3_paper_event_study.png)

*Figure 3. The paper's event study (its Figure 1), reproduced: the treated–control gap in each quarter relative to
the quarter before launch (−1), with 95% confidence bands.*

One detail is visible here. In the year before launch the treated group **falls** relative to the controls (property
crime: +33 at −5, 0 at −1). That puts the reference quarter at a local low, which inflates every post-launch
coefficient measured against it. The paper's pre-trend test (quarters −5 to −2 jointly zero) does not reject,
because four noisy quarters have little power.

## 3. The usual robustness checks pass

![standard robustness](figures/fig4_standard_robustness.png)

*Figure 4. Left and middle: the estimate under alternative specifications. Right: property and auto-theft estimates
after dropping each state in turn.*

| Specification | Property | Auto theft | Larceny | Burglary |
|---|---|---|---|---|
| Paper baseline | 73.9 (22.8) | 23.8 (10.4) | 42.5 (12.9) | 7.6 (4.2) |
| + unemployment rate | 69.1 (24.7) | 22.8 (11.1) | 39.3 (13.2) | 7.0 (4.6) |
| Census division × quarter effects | 82.8 (33.1) | 27.2 (15.4) | 41.6 (15.9) | 13.9 (5.3) |
| Population-weighted | 84.0 (29.4) | 29.2 (14.2) | 47.7 (14.9) | 7.2 (7.4) |
| Poisson on counts (log points) | 0.10 (0.03) | 0.17 (0.06) | 0.08 (0.02) | 0.05 (0.06) |
| Drop Colorado | 49.7 (16.8) | 12.4 (4.9) | 33.7 (13.6) | 3.6 (3.9) |
| Drop Texas | 76.4 (25.8) | 21.3 (10.1) | 46.8 (16.3) | 8.2 (4.6) |
| Drop Colorado + division × quarter | 42.4 (12.7) | 7.1 (12.3) | 28.1 (6.8) | 7.2 (3.9) |

With only 10 treated states, clustered standard errors can be too optimistic. Shuffling the launch dates across the
24 states 2,000 times, though, still leaves the real estimate in the tail:

![randomization inference](figures/fig5_randomization_inference.png)

*Figure 5. Gray: estimates when launch dates are randomly reassigned across states. Blue line: the actual estimate,
with the share of shuffled estimates at least as large (two-sided).*

So within the paper's window the treated and control states really do diverge, and the divergence is not a
statistical fluke. The question is whether betting caused it.

## 4. The trend was already there

The main sample starts in 2018, so every treated city has just four quarters before launch. The authors also built a
longer panel (their "Panel 2") that links the crime index to FBI records back to 2014. It covers 75 treated cities
in the same ten states.

![raw trends](figures/fig6_raw_trends.png)

*Figure 6. Average crime rates by group, 2014–2024 (thin lines: quarterly; thick lines: four-quarter averages).
Gray band: the period when the paper's treated states launched.*

In the raw data the gap between treated and control states shrinks throughout 2014–2019, years before any launch.
Most of that comes from property crime **falling faster in the control states**. After 2020, auto theft rises
sharply in all three groups.

![long pre-trend](figures/fig7_long_pretrend.png)

*Figure 7. Event study on the 2014–2024 panel (blue, 95% bands; the endpoints −20 and +15 pool all earlier or later
quarters). Orange dashed: a straight line fitted to the pre-launch quarters and extended. Gray: the four
pre-launch quarters the paper uses.*

Viewed over five years, the post-launch rise continues a line that started long before launch. The paper's
four-quarter window shows only the small dip just before launch, so it cannot see this trend. (The authors' appendix
shows this panel too, but its pre-trend test still covers only quarters −5 to −2.)

To estimate the effect net of that trend, I use an imputation estimator (Borusyak, Jaravel & Spiess). It fits a model
on all untreated observations (controls, plus treated cities before launch), predicts what treated cities would
have had after launch, and averages the difference over the paper's 0–15 quarter horizon. Standard errors come from
a block bootstrap that resamples whole states (300 draws).

| Outcome | Parallel trends (the paper's assumption) | Extend treated-group linear trend | Extend each city's linear trend |
|---|---|---|---|
| Property | 65.6 (38.1) | 21.4 (30.7) | 18.6 (30.1) |
| Auto theft | 15.3 (8.3) | 10.1 (7.3) | 9.6 (6.7) |
| Larceny | 39.0 (23.1) | 8.0 (22.6) | 6.1 (21.1) |
| Burglary | 11.3 (8.0) | 3.3 (6.1) | 2.9 (5.8) |

![trend adjusted path](figures/fig8_trend_adjusted_path.png)

*Figure 8. Observed minus predicted crime for treated cities after launch, assuming parallel trends (blue) or
extending the pre-launch trend (orange).*

Once the trend is extended, larceny and burglary are close to zero and property crime falls by two thirds. Auto theft
moves least, but its excess is a single hump 7–10 quarters after launch (2022–23 in calendar time) that returns to
the trend line by the end.

## 5. The states that legalized later show no effect

If online betting raises theft, the nine states that launched between 2021Q3 and 2024 should show it too. The paper
drops them so that every treated city has the same event window. That makes them a clean out-of-sample test.

![late legalizers](figures/fig9_late_legalizers.png)

*Figure 9. Event studies for the paper's treated states (blue, two-way fixed effects as in the paper) and the later
legalizers (green, the Sun–Abraham estimator, which handles staggered launch dates). 95% bands.*

| Later legalizers vs never-legalized | Property | Auto theft | Larceny | Burglary |
|---|---|---|---|---|
| Sun–Abraham average effect | −0.6 (8.8) | 5.3 (4.5) | −1.7 (5.0) | −4.2 (2.7) |
| Naive two-way fixed effects | 45.6 (21.4) | 11.9 (7.7) | 32.0 (17.7) | 1.6 (3.8) |

The later states climb relative to the controls **before** they launch, then stay flat afterward. The naive
estimator, the paper's method, turns that pre-launch climb into a spurious "effect" of 46. Calendar time matters,
not launch time: most of the later states' climb happens in 2021–23, the same years the paper's treated states rise.

Two more checks point the same way:

| Test | Property | Auto theft | Larceny | Burglary |
|---|---|---|---|---|
| Later legalizers, pre-launch data only, fake launch in 2020Q2 | 3.2 (19.1) | 1.5 (5.2) | 10.7 (13.6) | −9.0 (5.4) |
| Later legalizers, pre-launch data only, fake launch in 2021Q1 | 9.3 (13.8) | 3.6 (4.7) | 7.0 (10.9) | −1.3 (4.3) |
| Paper's treated states vs later legalizers (instead of never-legalized) | 55.1 (26.0) | 19.7 (11.5) | 23.7 (12.7) | 11.8 (6.2) |

The fake-launch placebos are small, which favors the paper. Later legalizers did not diverge sharply from the
controls in 2020–21. Comparing the paper's treated states against the later legalizers instead of against Texas-heavy
controls shrinks every estimate and leaves none significant at 5% except property crime (p = 0.048). The caveat is
that the later states have shorter post-launch windows: 4 quarters (North Carolina) to 14 (Arizona).

## 6. Auto theft and the "sports city" result

Auto theft is the outcome that survives best, at about 10 per 100k per quarter after trend adjustment. Three things
make it hard to read as a betting effect:
- **Colorado drives it.** Dropping Colorado halves the paper's estimate (23.8 → 12.4). Dropping it and adding
  regional time effects leaves 7.1 (SE 12.3).
- **Its timing matches the national car-theft wave.** The excess over trend peaks in 2022–23, when thefts of
  easily stolen Kia and Hyundai models surged across many US cities, independent of betting laws.
- **The paper's heterogeneity result rests on three cities.** It reports an extra +110 auto thefts per 100k in
  "high sports culture" cities. In the main sample those are three treated cities and three controls:

![sports cities](figures/fig10_sports_cities.png)

*Figure 10. Auto theft in the six cities the paper codes as "high sports culture" (four-quarter averages). Blue:
treated (dot marks the betting launch). Orange: control.*

Denver's auto theft more than doubled starting in 2020. Kansas City, Dallas and Seattle, none of which had legal
online betting, also roughly doubled about a year later. Dropping Denver alone halves the interaction (110 → 56).

## 7. Multiple comparisons and unreported tests

The paper tests many outcomes and subgroups and reports each at its own unadjusted p-value. It never mentions any
correction for multiple comparisons (Bonferroni, Holm, false discovery rate, or a permutation-based method). The
authors' analysis script (`modeling_main.Rmd`) also runs more tests than the paper reports:

| Family | Reported in the paper | Run by the authors' code |
|---|---|---|
| Main outcomes (4 property + 5 violent) | 9 | 9 |
| Heterogeneity interactions | 12 (4 property outcomes × college, young, sports) | 45 (9 outcomes × 5 moderators, adding household income and poverty) |
| Arrest regressions | 32 (4 property crimes × 4 age–sex groups × 2 models) | 288 (18 offense types × 4 groups × 4 models) |

I reproduced every one of these (the reported coefficients match the paper exactly) and applied standard corrections
within each family:

![multiple testing](figures/fig11_multiple_testing.png)

*Figure 11. Left: p-values for the nine main outcomes, as published (blue) and after correcting for testing nine
outcomes. Holm (green) controls the chance of any false positive. Westfall–Young (orange) does the same using 1,000
reshufflings of launch dates across states, which allows for correlation between outcomes and for having only 10
treated states. Right: the 12 reported heterogeneity tests, corrected for the 45 the code runs. Vertical line:
p = 0.05.*

| Main outcome | Estimate (SE) | Published p | Holm (9) | Benjamini–Hochberg (9) | Westfall–Young (9) |
|---|---|---|---|---|---|
| Property | 73.9 (22.8) | 0.004 | 0.029 | 0.016 | 0.084 |
| Larceny | 42.5 (12.9) | 0.003 | 0.028 | 0.016 | 0.077 |
| Auto theft | 23.8 (10.4) | 0.031 | 0.22 | 0.094 | 0.32 |
| Burglary | 7.6 (4.2) | 0.082 | 0.49 | 0.18 | 0.50 |
| 5 violent outcomes | — | 0.12–0.98 | ≥ 0.58 | ≥ 0.21 | ≥ 0.56 |

- **Property crime and larceny survive the simple corrections, but not the permutation-based one.** Clustered
  standard errors with only 10 treated states are too small. Reshuffling launch dates gives the more honest
  reference distribution, and against it no outcome clears p = 0.05 once the nine outcomes are accounted for.
- **Auto theft does not survive any correction.** That matters because auto theft carries most of the paper's
  narrative: its "40% increase", the sports-city and young-population results, and the arrest analysis by age and sex.
- **Heterogeneity:** one reported interaction is robust to correction: auto theft × college enrollment (Holm-adjusted
  p = 0.009 over 45 tests). The three sports-culture interactions sit right at the false-discovery line
  (BH p = 0.047) and fail Holm (p ≈ 0.35). The young-population interaction fails both.
- **Arrests:** 9 of the 32 reported coefficients have p < 0.05, but 3 of those are *negative* (fewer arrests after
  legalization). After correction, 3 survive (Benjamini–Hochberg over 32): auto-theft arrests for women and men aged
  40+, and burglary arrests for men 18–39. The paper's headline arrest result, auto theft among men aged 18–39
  (3.40, p = 0.046), does not survive (BH p = 0.16). The surviving auto-theft effects are in the *older* group,
  which cuts against the paper's emphasis on young men.

The tests that were run but not reported tell a coherent story of their own:

![unreported tests](figures/fig12_unreported_tests.png)

*Figure 12. Left: how much larger the legalization "effect" is in cities with above-median household income (blue)
or above-median poverty (orange), from interactions the authors' code runs but the paper does not report. 95%
intervals. Right: of the 16 arrest regressions per offense type (4 age–sex groups × 4 specifications), how many show
a significant increase or decrease. The 4 specifications are near-duplicates, so significant results come in groups
of 2–4. Read this panel for direction, not as a count of independent findings.*

| Interaction (not reported) | Property | Larceny | Burglary | Auto theft |
|---|---|---|---|---|
| × high median household income | +65.9 (20.6), p = 0.004 | +40.1 (14.2), p = 0.009 | +22.9 (6.1), p = 0.001 | +2.9 (11.7), p = 0.81 |
| × high poverty rate | −46.1 (17.4), p = 0.014 | −25.8 (9.9), p = 0.016 | −13.8 (4.7), p = 0.007 | −6.4 (12.8), p = 0.62 |

- **The "effect" is concentrated in richer, lower-poverty cities.** If gambling losses push people into theft out
  of financial desperation, the effect should be largest where households have the least cushion. These
  interactions point the other way, and several survive correction over all 45 interactions (BH p = 0.025–0.06).
  Two caveats apply. Sports bettors skew toward higher-income men, so richer cities may simply have more betting.
  And with only 10 treated states, a city-level income split partly reflects *which states* are richer.
- **Arrests for the crimes most tied to gambling debt go down.** Studies of offending by problem gamblers commonly
  report fraud, forgery and embezzlement. In the authors' arrest regressions, every significant result for these offenses
  is a *decrease* (fraud 8 of 16, forgery 4, embezzlement 4), as is every significant result for larceny and for
  gambling offenses themselves. Increases appear for auto theft, burglary, robbery and stolen property. A mix that
  splits by offense type like this looks more like post-2020 changes in policing and recording than a single
  financial-strain mechanism.

## 8. Smaller issues

- **Table 2 reports counts but labels them as rates.** The "rate" summary statistics (mean 1,493, max 27,231 per
  100k) are raw crime counts. The true rate mean is 652 and the max 2,447. The paper's "13% of the median" happens to
  be about right, because the median count (570) and median rate (577) are close.
- **Honolulu's rate is inflated about 3×.** It divides crimes by the city's population (348k), but the police
  department covers the whole county (983k). Fixed effects absorb this, so it doesn't change the estimate.
- **The completeness filter shrinks two treated states.** The main sample keeps 1 of 17 Illinois cities and 2 of
  17 Pennsylvania cities from the raw index. On the unfiltered 396 cities the paper's own estimate drops to 38.9 for
  property crime.
- **The magnitude is large.** 74 per 100k per quarter is about 300 extra property crimes per 100k per year, +13%
  of all property crime. If 1% of residents became problem gamblers, each would need to add about 0.4 *reported*
  thefts a year.

## 9. Caveats

- **Trend adjustment can remove a real effect.** If betting harms built up gradually, a linear trend fitted only
  to pre-launch years could not absorb them. But the trends here start in 2014, five years before any launch, so
  they cannot be caused by betting.
- **The 2014–2024 panel is a different sample** (75 treated cities, including 16 in Illinois) and splices FBI
  records onto the crime index before 2018. The authors built and validated this splice; I use it as they did.
- **The later legalizers have short post-launch windows.** If effects take 1.5–2 years to appear, as the paper
  suggests, North Carolina, Massachusetts and Ohio contribute little. Arizona, Connecticut and New York have 12–14
  quarters.
- **Few clusters.** With 10 treated states, every standard error here, including bootstrap ones, is approximate.
- **Arrest analysis is limited.** I reproduced and corrected the paper's arrest regressions but did not apply the
  long-panel or later-legalizer tests to them.
- **This reanalysis also runs many tests.** Correction can only make the null results here more null. It would,
  however, weaken the one residual result, auto theft at about 10 (SE 7), further.

## Method details

- **Data:** the authors' analysis-ready panels from OSF (`panel1`–`panel3a.rds`). No raw data were rebuilt.
- **Main specification:** `feols(rate ~ treat | city + quarter, cluster = state)`. The paper's sample restriction
  (treated cities kept for event time −5…+15) is applied exactly as in `modeling_main.Rmd`.
- **Randomization inference:** the 24 states' launch dates (10 real dates, 14 never) are permuted across states. The
  same −5…+15 window rule and regression are reapplied each time (2,000 draws).
- **Imputation estimator:** the model is fitted on untreated observations with city and quarter effects, plus either
  a treated-group linear time trend or city-specific linear trends. It predicts treated post-launch outcomes up to
  +15 quarters. The bootstrap resamples treated and control states separately, with replacement.
- **Multiple testing:** p-values come from state-clustered fixest models, as in the paper. Holm and
  Benjamini–Hochberg are applied within each family. Westfall–Young is a free stepdown on max-|t|, using 1,000
  permutations of launch dates across the 24 states with the paper's window rule reapplied each time.
- **Later legalizers:** `sunab()` in fixest, with never-treated as the reference group and launch quarters from
  the authors' panel.

## Reproduce

Requirements: R (≥ 4.2) with `data.table` and `fixest`, and Python 3 with `pandas` and `matplotlib`
(`pip install -r requirements.txt`).

```bash
./get_data.sh    # downloads the authors' OSF package into ./osf (~20 MB)
./run_all.sh     # runs analysis/01–09 (R) and 08_figures.py; writes results/ and figures/
```

| Script | What it does |
|---|---|
| `01_replicate_table3.R` | Reproduces Table 3 |
| `02_inspect.R` | Outlier cities, population denominators, sports-city coding |
| `03_robustness.R` | Alternative specifications and leave-one-state-out |
| `04_placebo_late_states.R` | Fake launch dates for later legalizers; later legalizers as controls |
| `05_late_cohort_RI_longpre.R` | Later-legalizer effect, randomization inference, yearly 2014+ event study |
| `06_trend_adjusted.R` | Imputation estimator with trends, state-block bootstrap |
| `07_export_figure_data.R` | Raw trends, quarterly event studies, sample map, sports cities |
| `08_figures.py` | Every figure in this README, from the CSVs in `results/` |
| `09_multiple_testing.R` | Every test the authors' code runs, with Holm, BH and Westfall–Young corrections |

Scripts 05, 06 and 09 take several minutes. The text logs and CSVs in `results/` are the outputs that every number
above comes from.

This repository contains no data; all inputs come from the authors' public OSF package. It is an independent
reanalysis and has not been reviewed by the original authors. Code is MIT-licensed.
