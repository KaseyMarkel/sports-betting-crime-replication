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

**What holds up:**
- **The published numbers reproduce exactly.** The authors' code and data give Table 3 to the last digit
  ([section 2](#2-the-published-numbers-reproduce-exactly)). Their crime counts also match the current Crime Index
  exactly ([section 8](#8-out-of-sample-the-updated-crime-index-2018-2026)).
- **The usual robustness checks pass**, and the design does not manufacture effects: applied at 25 fake launch dates
  in 2008–2014, it never produces an estimate near the paper's or a single p < 0.05
  ([sections 3](#3-the-usual-robustness-checks-pass) and [10](#10-fake-launch-dates-2008-2014)).
- **Auto theft rises after launch in the new states too.** Using the updated index (data to 2026Q3) and 15 states
  that legalized after the paper's sample, auto theft rises by about 9 per 100k per quarter (SE 4), about 15% of
  baseline. Pooled across all 28 legalizing states the estimate is 9.0 (SE 2.8). This is about 40% of the paper's 23.8
  ([section 8](#8-out-of-sample-the-updated-crime-index-2018-2026)).
- **States where more money is bet online show bigger increases.** Across 16 states with monthly betting data,
  the post-launch rise in each crime type grows with online bets per adult. The relationship survives controls for launch
  date, region and income ([section 11](#11-dose-response-more-betting-more-crime)). This is the strongest
  evidence for the paper.

**What does not:**
- **The size of the property-crime effect.** The 74 per 100k (+13%) depends on the 215 cities in the index when the
  paper was written. With all 516 complete cities in the same launch window, the estimate falls to 22 (SE 20). The
  15 later-legalizing states show 4 (SE 11) for property crime and −4 (SE 9) for larceny
  ([sections 5](#5-the-states-that-legalized-later) and [8](#8-out-of-sample-the-updated-crime-index-2018-2026)).
- **Statistical significance after correction.** Nothing is corrected for multiple comparisons, and the authors'
  code runs about 340 regressions while the paper reports 53. Corrected for the nine main outcomes, auto theft is no
  longer significant in the paper's own data (Holm p = 0.22)
  ([section 7](#7-multiple-comparisons-and-unreported-tests)).
- **The arrest evidence for the mechanism.** Most significant arrest results don't survive correction. The ones
  that do are for older adults, not the young men the paper emphasizes.

**Unresolved:**
- **Pre-existing trends.** An earlier version of this README said the effect "was already there" before launch.
  That overstated it. The differential pre-trend is not statistically significant from 2014 (p = 0.31) or from 2005
  (p = 0.66), but adjusting for it moves the property estimate from 62–76 to 21–51 with wide intervals. The data
  cannot separate a modest trend from an effect ([section 4](#4-a-pre-existing-trend-inconclusive)).
- **Timing.** Part of the rise lines up with common calendar years (2021–23) rather than each state's launch date.
  Separating the two removes the larceny effect but leaves auto theft
  ([section 9](#9-does-the-rise-follow-launch-dates-or-the-calendar)).
- **Mechanism.** The paper argues financial strain. In the authors' unreported interactions the effect is larger in
  richer, lower-poverty cities, but within states that pattern weakens and is no longer significant
  ([section 13](#13-police-staffing-and-the-income-pattern-within-states)).

**Bottom line:** online sports betting plausibly raised auto theft, by roughly a third to a half of what the paper
reports. The dose-response pattern is real and needs an explanation. The headline +13% in property crime is not robust:
it shrinks by about two thirds with more cities or later states, and is fragile to plausible pre-trends. The
financial-strain mechanism is not established.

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

## 4. A pre-existing trend? Inconclusive

The main sample starts in 2018, so every treated city has just four quarters before launch. The authors also built a
longer panel (their "Panel 2") that links the crime index to FBI records back to 2014. It covers 75 treated cities
in the same ten states. I extended it back to 2005 with the same FBI Return A master files the authors used. For
2014–2017 my extract matches their panel exactly: every one of 4,432 city-quarters, zero difference.

![raw trends](figures/fig6_raw_trends.png)

*Figure 6. Average crime rates by group, 2014–2024 (thin lines: quarterly; thick lines: four-quarter averages).
Gray band: the period when the paper's treated states launched.*

In the raw data the gap between treated and control states shrinks from 2014 to 2019, before any launch. Most of
that comes from property crime **falling faster in the control states**. After 2020, auto theft rises sharply in all
three groups.

![long event study](figures/fig14_long_event_study_2005.png)

*Figure 14. Event study by year relative to launch, 2005–2024 (203 cities in the paper's treated and control
states). Year −1 is the reference; 95% bands, state-clustered.*

The longer view complicates the picture. Treated states sat about 45–50 below their year −1 level relative to
controls from 2007 to 2013, then **closed the gap steadily from about 2013**, five years before any launch. After
launch the gap keeps widening at a similar pace. Whether that is a continuing trend or a new effect is exactly the
question, and the data can't settle it:

| Differential pre-launch slope (per quarter) | Property | Auto theft | Larceny | Burglary |
|---|---|---|---|---|
| From 2014 | 2.04 (1.96), p = 0.31 | 0.24 (0.38), p = 0.54 | 1.43 (1.43), p = 0.33 | 0.37 (0.45), p = 0.41 |
| From 2005 | 0.67 (1.49), p = 0.66 | −0.21 (0.26), p = 0.42 | 0.73 (1.03), p = 0.49 | 0.15 (0.40), p = 0.71 |

**A linear pre-trend is not statistically detectable.** From 2005 the long-run slope is flat, because the gap first
widened (2005–09) and then closed (2013–18). The trend story depends on giving weight to the most recent pre-launch
years.

![long pre-trend](figures/fig7_long_pretrend.png)

*Figure 7. Event study on the 2014–2024 panel (blue, 95% bands; the endpoints −20 and +15 pool all earlier or later
quarters). Orange dashed: a straight line fitted to the pre-launch quarters and extended. Gray: the four
pre-launch quarters the paper uses.*

To see how much the answer depends on that choice, I use an imputation estimator (Borusyak, Jaravel & Spiess). It fits
a model on all untreated observations (controls, plus treated cities before launch), predicts what treated cities
would have had after launch, and averages the difference over the paper's 0–15 quarter horizon. Standard errors
come from a block bootstrap that resamples whole states.

| Imputation estimate, 0–15 quarters | Property | Auto theft | Larceny | Burglary |
|---|---|---|---|---|
| Parallel trends, 2014– (the paper's assumption) | 62.2 (37.8) | 14.7 (7.9) | 36.8 (26.3) | 10.6 (7.6) |
| Treated-group linear trend fitted on 2014– | 21.3 (28.9) | 10.0 (7.6) | 8.2 (19.6) | 3.1 (5.8) |
| Parallel trends, 2005– | 75.8 (61.9) | 11.9 (11.4) | 51.5 (47.3) | 12.4 (12.9) |
| Treated-group linear trend fitted on 2005– | 51.0 (41.0) | 19.7 (9.0) | 24.6 (22.6) | 6.8 (12.2) |
| Each city's own linear trend, 2014– | 18.6 (30.1) | 9.6 (6.7) | 6.1 (21.1) | 2.9 (5.8) |

![trend adjusted path](figures/fig8_trend_adjusted_path.png)

*Figure 8. Observed minus predicted crime for treated cities after launch, assuming parallel trends (blue) or
extending the 2014–2018 pre-launch trend (orange).*

- **Property and larceny depend on the trend assumption.** The estimates range from about 20 to 75 depending on
  which pre-period the trend is fitted to, and every interval is wide. This is fragility, not a refutation.
- **Auto theft is the most stable**, at 10–20 under every assumption.

## 5. The states that legalized later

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
estimator, the paper's method, turns that pre-launch climb into a spurious "effect" of 46. Most of the later
states' climb happens in 2021–23, the same years the paper's treated states rise (see
[section 9](#9-does-the-rise-follow-launch-dates-or-the-calendar)).

Two more checks point the same way:

| Test | Property | Auto theft | Larceny | Burglary |
|---|---|---|---|---|
| Later legalizers, pre-launch data only, fake launch in 2020Q2 | 3.2 (19.1) | 1.5 (5.2) | 10.7 (13.6) | −9.0 (5.4) |
| Later legalizers, pre-launch data only, fake launch in 2021Q1 | 9.3 (13.8) | 3.6 (4.7) | 7.0 (10.9) | −1.3 (4.3) |
| Paper's treated states vs later legalizers (instead of never-legalized) | 55.1 (26.0) | 19.7 (11.5) | 23.7 (12.7) | 11.8 (6.2) |

The fake-launch placebos are small, which favors the paper. Later legalizers did not diverge sharply from the
controls in 2020–21. Comparing the paper's treated states against the later legalizers instead of against Texas-heavy
controls shrinks every estimate and leaves none significant at 5% except property crime (p = 0.048). The caveat is
that in the authors' data the later states have short post-launch windows: 4 quarters (North Carolina) to 14
(Arizona). Section 8 repeats this test with data through 2026Q3, which gives 11–21 post-launch quarters. There the
property and larceny nulls hold, but auto theft shows a rise of about 9.

A like-for-like comparison over the first 0–8 quarters after launch (Sun–Abraham, authors' data):

| First 0–8 quarters | Property | Auto theft | Larceny | Burglary |
|---|---|---|---|---|
| Paper's treated states | 26.8 (13.5) | 5.8 (2.4) | 13.3 (11.2) | 7.6 (2.0) |
| Later legalizers | −7.0 (4.9) | 0.5 (2.1) | 2.6 (3.5) | −10.1 (3.5) |
| Difference, p | 0.019 | 0.09 | 0.36 | < 0.001 |
| Smallest effect the later-state estimate could detect (80% power) | 13.8 | 5.8 | 9.7 | 9.8 |

The later states have enough precision to detect an effect half the size of the paper's early-horizon property
estimate. They show none.

## 6. Auto theft and the "sports city" result

Auto theft is the outcome that survives best: about 10 per 100k per quarter after trend adjustment, and about 9 in
the later-legalizing states with updated data (section 8). In the paper's own sample, three things make it hard to
read as a betting effect:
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

These points weaken the paper's *estimate* of the auto-theft effect. Colorado inflates it and the sports-city
interaction is thin. They don't rule out an effect. The later-legalizing states, which don't include Colorado, show
one of about 9 per 100k per quarter (section 8).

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
  And with only 10 treated states, a city-level income split partly reflects *which states* are richer. Within
  states the pattern weakens and loses significance ([section 13](#13-police-staffing-and-the-income-pattern-within-states)).
- **Arrests for the crimes most tied to gambling debt go down.** Studies of offending by problem gamblers commonly
  report fraud, forgery and embezzlement. In the authors' arrest regressions, every significant result for these offenses
  is a *decrease* (fraud 8 of 16, forgery 4, embezzlement 4), as is every significant result for larceny and for
  gambling offenses themselves. Increases appear for auto theft, burglary, robbery and stolen property. A mix that
  splits by offense type like this looks more like post-2020 changes in policing and recording than a single
  financial-strain mechanism.

## 8. Out of sample: the updated Crime Index, 2018–2026

The Real-Time Crime Index has grown since the paper was written, from about 400 agencies to 746, and now runs
through September 2026. I rebuilt the paper's panel from the current release with the authors' completeness rule
(at least 9 months reported in every year). For the authors' cities and years, **the crime counts are identical**
to theirs. The only difference is the population used for rates: the index's own versus the authors' census
figures, which differ by 3.6% at the median.

![updated crime index](figures/fig13_updated_crime_index.png)

*Figure 13. Effect estimates with 95% intervals. Blue: the paper's specification on the paper's 214 cities (Flint
is no longer in the index). Orange: the same specification on all complete cities, then on all later legalizers and
on every legalizing state with an estimator built for staggered rollouts (Sun–Abraham).*

| Sample (paper's specification unless noted) | Cities (treated) | Property | Auto theft | Larceny | Burglary |
|---|---|---|---|---|---|
| Paper's cities, to 2024 | 214 (78) | 74.4 (23.2) | 23.7 (10.4) | 42.5 (13.4) | 8.3 (4.1) |
| All complete cities, same launch window, to 2024 | 516 (184) | 22.3 (20.4) | 8.8 (6.4) | 10.6 (12.5) | 2.8 (3.7) |
| Same, data to 2026Q3, window to +22 quarters | 450 (154) | 27.4 (18.4) | 8.6 (4.3) | 14.5 (13.2) | 4.3 (3.5) |
| 15 later legalizers (2021Q3–2025), Sun–Abraham, 0–15 qtrs | 419 (137) | 4.2 (11.2) | 8.7 (4.0) | −4.0 (8.8) | −0.5 (1.5) |
| All 28 legalizing states, Sun–Abraham, 0–15 qtrs | 582 (300) | 13.9 (9.3) | 9.0 (2.8) | 3.9 (6.2) | 0.9 (1.6) |
| Paper's cohorts only, Sun–Abraham, 0–15 qtrs, to 2026Q3 | 436 (154) | 25.0 (13.4) | 10.6 (4.8) | 11.7 (7.4) | 2.7 (2.7) |

- **The headline property and larceny effects shrink by about two thirds with more cities.** The paper's
  estimate is specific to the 215 cities that were in the index and met the completeness rule at the time. This
  is not a choice the authors made; it is the data available to them. Still, it means the 13% figure doesn't
  generalize to other cities in the same states.
- **Auto theft replicates in new states.** The 15 later-legalizing states, which include none of the paper's
  states, show +8.7 (SE 4.0, p = 0.036), about 15% of the 2018–19 average of 57 per 100k per quarter. Pooled
  across all legalizing states, the estimate is +9.0 (SE 2.8). This is the clearest result in favor of the paper.
  It is about 40% of the paper's auto-theft estimate.
- **Missouri** launched online betting in December 2025 and was one of the paper's control states. In the four
  quarters since launch, its cities' property crime *fell* sharply relative to the remaining controls (−94). That
  is more than betting could plausibly cause in either direction, so I treat it as a data or reporting change, not
  evidence.

## 9. Does the rise follow launch dates or the calendar?

If betting causes the rise, each state's increase should start when *it* launches. If something else is going on
nationally, groups should rise in the same calendar years regardless of launch date.

![launch vs calendar](figures/fig16_launch_vs_calendar.png)

*Figure 16. Crime in each launch-timing group minus never-legalized states, by calendar quarter, set to 0 in 2018.
Thin: quarterly; thick: four-quarter average. Orange: the group's launch quarter(s).*

The picture is mixed. Colorado, Illinois and Tennessee rise right at their 2020 launches. Michigan and Virginia, which
launched in January 2021, don't rise until 2022. The groups that launched in 2021Q3–2022 and in 2023–24 rise during
2022–23 as well, for the latter partly *before* launch.

A regression version adds, for all legalizing states, a separate path by calendar quarter. Any remaining "launch
effect" then has to come from differences in launch timing between them:

| Event time (quarters) | 0–3 | 4–7 | 8–11 | 12+ | Joint p |
|---|---|---|---|---|---|
| Property, event time only | 31 (16) | 56 (25) | 75 (27) | 53 (24) | 0.13 |
| Property, + calendar path | 25 (19) | 42 (31) | 54 (36) | 21 (34) | 0.19 |
| Auto theft, event time only | 9 (6) | 21 (10) | 27 (11) | 12 (8) | 0.22 |
| Auto theft, + calendar path | 9 (7) | 19 (13) | 25 (16) | 9 (16) | 0.28 |
| Larceny, event time only | 19 (8) | 30 (16) | 37 (17) | 32 (17) | 0.09 |
| Larceny, + calendar path | 11 (9) | 13 (17) | 12 (19) | −7 (21) | 0.20 |

(19 legalizing states and 136 never-legalized cities, authors' panel, 2018–2024.) Allowing for the common
calendar path **erases the larceny effect** but leaves **auto theft essentially unchanged**. That fits the other
results: whatever is real here looks like auto theft.

## 10. Fake launch dates, 2008–2014

A design that picks up any regional drift would find "effects" at random dates too. I applied the paper's exact
design (two-way fixed effects, −5 to +15 window, real cohort structure) to the 2005–2018 data, shifting every
state's launch date back by 5 to 11 years. No betting was legal anywhere in these windows.

![placebo dates](figures/fig15_placebo_dates.png)

*Figure 15. Estimates at 25 fake launch dates (gray) against the paper's estimate (blue).*

| Outcome | Mean placebo estimate (SD) | Placebos with p < 0.05 | Placebos at least as large as the paper's |
|---|---|---|---|
| Property | 11.3 (8.2) | 0 of 25 | 0 of 25 |
| Auto theft | −2.4 (2.4) | 0 of 25 | 0 of 25 |
| Larceny | 12.1 (8.7) | 0 of 25 | 0 of 25 |
| Burglary | 1.6 (4.4) | 0 of 25 | 2 of 25 |

**This favors the paper.** The design is not prone to large false positives in these states. The placebo
estimates for property and larceny are positive on average (+11 to +27 for fake dates in 2010–2014), consistent with
the gap-closing seen in section 4. But they are far smaller than 74.

## 11. Dose-response: more betting, more crime?

If betting causes theft, places with more betting should see more theft. I collected monthly online sports-betting
handle (total amount wagered) from each state regulator's reports for 16 legalizing states. Colorado and Oregon are
still being collected. Each row in `data_ext/handle/` cites its source document. Dividing by the adult population
gives dollars bet online per adult per quarter: median $196 after launch, ranging from $60 (Rhode Island) to over
$300 (New York, Massachusetts).

![dose response](figures/fig18_dose_response.png)

*Figure 18. Each state's post-launch change in crime relative to never-legalized states (event time −5 to +15,
updated index), against its average online bets per adult per quarter. Lines: 95% intervals (heteroskedasticity-
robust, so too narrow for a single state). Dashed: least-squares fit.*

**Across states, the relationship is strong** for all four crime types:

| Slope per $100 bet per adult per quarter | Property | Auto theft | Larceny | Burglary |
|---|---|---|---|---|
| 16 states, unweighted | 80 (16) | 19.8 (5.5) | 51 (11) | 9.8 (2.6) |
| + launch date | 82 (19) | 20.7 (6.6) | 54 (13) | 7.5 (2.9) |
| + Northeast indicator | 81 (17) | 19.7 (5.6) | 51 (11) | 9.8 (2.7) |
| + average city income | 65 (15) | 13.4 (4.3) | 42 (12) | 9.2 (2.8) |
| Drop Maryland | 65 (14) | 13.5 (3.8) | 42 (11) | 9.4 (2.9) |
| Drop Maryland, New York, Massachusetts | 49 (25), p = 0.07 | 16.6 (6.9), p = 0.04 | 22 (18), p = 0.24 | 10.3 (5.3), p = 0.08 |

This is the strongest evidence in favor of the paper, and it is not what a pure "wrong control group" story
predicts. Three reasons for caution:
- **It is a cross-section of 16 states.** High-betting states (New York, Massachusetts, Maryland) are large, urban
  and launched in 2022–23, during the national car-theft wave. Controlling for launch date, region and income
  doesn't remove the slope, but 16 points can't rule out other state-level differences.
- **The fitted line implies low-betting states saw crime fall.** At $60–150 per adult, Rhode Island, Indiana, Iowa,
  New Hampshire and Pennsylvania all show *declines* relative to controls (property −28 to −85). If betting were the
  only difference, low-betting states should be near zero, not negative.
- **Within a state, more betting doesn't track more crime.** In a city-level regression with state × year and
  quarter effects, so that only within-year variation in a state's handle is used, the slope is −15 (6) for property
  and −0.1 (1.4) for auto theft. In a pooled panel the dose matters beyond the launch switch only for auto theft
  (5.5 per $100, SE 2.4, p = 0.03).

## 12. Synthetic difference-in-differences

*Pending: `analysis/14_synthdid.R` is still running. Results will be added here.*

## 13. Police staffing and the income pattern within states

**Police staffing.** Treated cities lost slightly more officers per capita after launch than controls (−0.16 per
1,000 residents, SE 0.09, p = 0.085; about 10% of the 1.48 average). Fewer officers could mean more crime or less
reporting. Adding officer rates as a control leaves the paper's estimates unchanged (property 73.6, auto theft
23.0), so staffing doesn't explain the result.

**Income and poverty.** Section 7 showed that the authors' unreported interactions put the effect in richer,
lower-poverty cities. With 10 treated states, that could reflect *which states* are richer. Comparing only cities
within the same state (state × quarter effects):

| Interaction | Across all cities | Within state |
|---|---|---|
| Property × high income | +65.9 (20.6), p = 0.004 | +42.7 (30.0), p = 0.17 |
| Property × high poverty | −46.1 (17.4), p = 0.014 | −18.4 (14.4), p = 0.22 |
| Larceny × high income | +40.1 (14.2), p = 0.009 | +31.3 (24.0), p = 0.21 |
| Burglary × high income | +22.9 (6.1), p = 0.001 | +14.3 (6.8), p = 0.051 |
| Auto theft × high income | +2.9 (11.7), p = 0.81 | −2.9 (7.0), p = 0.69 |

The signs persist but the estimates shrink by a third to a half and lose significance. **The income pattern is
suggestive, not strong evidence** against a financial-strain mechanism. It doesn't support that mechanism either.

## 14. Smaller issues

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

## 15. Caveats

- **Trend adjustment can remove a real effect.** Trends fitted on 2014–2018 cannot be caused by betting, but they
  are fitted to a period when the gap was closing for reasons nobody has identified. Extending them assumes those
  reasons persisted. Section 4 reports the range rather than picking one.
- **The 2014–2024 panel is a different sample** (75 treated cities, including 16 in Illinois) and splices FBI
  records onto the crime index before 2018. The authors built and validated this splice; I use it as they did.
- **The updated index has more cities but not a random sample of them.** Agencies added since the paper may differ
  systematically (for example, more smaller agencies). The paper's 215 cities still reproduce within the new data.
- **Handle data are incomplete.** Colorado and Oregon are missing so far, and West Virginia lacks its first 19
  months. Handle is wagers placed, not losses, and a state's handle includes bets by visitors.
- **Few clusters.** With 10 treated states, every standard error here, including bootstrap ones, is approximate.
- **Arrest analysis is limited.** I reproduced and corrected the paper's arrest regressions but did not apply the
  long-panel or later-legalizer tests to them.
- **This reanalysis also runs many tests**, about 60 headline comparisons across sections 3–13. The results that
  favor the paper (auto theft in new states, dose-response) and the ones against it (property and larceny in new
  states and cities) should be read as a pattern, not as individual p-values.

## Method details

- **Data:** the authors' analysis-ready panels from OSF (`panel1`–`panel3a.rds`). Plus three external sources,
  each validated where it overlaps the authors' data. (1) FBI Return A master files 2005–2017 from the FBI Crime Data
  Explorer, the same files the authors used; they match their 2014–2017 values exactly. (2) The current Real-Time
  Crime Index release (crimeindex.org, data to 2026-09), whose counts match theirs exactly. (3) Monthly online
  sports-betting handle from state regulators, with the source URL on every row.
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
# Sections 4 (2005+), 8, 10–13 also need the external data in data_ext/ (see data_ext/*/SOURCES or scripts/):
#   FBI Return A 2005–2017: data_ext/fbi_pre2014/scripts/00_download_reta.sh, 01_parse_reta.R
#   Crime Index 2026-09 release: data_ext/crimeindex/ (download link in analysis/10_build_crimeindex_2026.R)
#   Betting handle: data_ext/handle/states/*.csv (one source URL per row)
./run_extra.sh   # runs analysis/10–15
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
| `10_build_crimeindex_2026.R` | Rebuilds the city-quarter panel from the current Crime Index release, checks it against the authors' |
| `11_crimeindex_2026_tests.R` | Paper's spec on all cities, later legalizers, Missouri, pooled Sun–Abraham (section 8) |
| `12_timing_police_income.R` | Launch vs calendar time, police staffing, matched horizons, within-state income (sections 5, 9, 13) |
| `13_long_panel_2005.R` | 2005–2024 panel: pre-trend slopes, event study, trend-adjusted imputation, fake launch dates (4, 10) |
| `14_synthdid.R` | Synthetic difference-in-differences by launch cohort (section 12) |
| `15_dose_response.R`, `15b_dose_sensitivity.R` | Crime vs online betting handle per adult (section 11) |

Scripts 05, 06 and 09 take several minutes. The text logs and CSVs in `results/` are the outputs that every number
above comes from.

This repository contains no data; all inputs come from the authors' public OSF package. It is an independent
reanalysis and has not been reviewed by the original authors. Code is MIT-licensed.
