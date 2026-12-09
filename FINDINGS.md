# Replication: Mao, Ananthakrishnan, Agarwal & Nagin, "The Impact of Online Sports Betting on Crime in the USA"

Replication package: OSF jc7fu, downloaded into `osf/` by `get_data.sh`.
Analysis scripts: `analysis/01`–`06` (R). Run all with `./run_all.sh`; logs in `results/`.

## 1. Mechanical replication: exact
Table 3 reproduces exactly from the posted panel3a.rds and code: property 73.9 (22.8), auto theft 23.8 (10.4), larceny 42.5 (12.9), burglary 7.58 (4.16).

## 2. Robust to the usual checks (analysis/03, 05B)
The result survives regional (Census division) × quarter fixed effects, population weighting, Poisson on counts, log rates, dropping any one state, and state-level randomization inference (p≈0.01–0.03).
Colorado accounts for about half the auto-theft effect. With Colorado dropped and division×quarter fixed effects, auto theft is 7 (SE 12) and not significant.

## 3. Where it breaks down
**a. Pre-existing trend (analysis/05C, 06).** The main sample has only 4 pre-treatment quarters. The paper's own long panel (Panel 2, 2014–24) shows the treated states' property crime rising relative to the controls since 2014. Event-study coefficients by year relative to launch:
- before launch: −36, −19, −10, +16
- reference year: 0
- after launch: +30, +52, +67, +64

Projecting that trend forward with an imputation estimator (state-block bootstrap SEs):

| Outcome | No trend | Group linear trend | City linear trends |
|---|---|---|---|
| Property | 65.6 (38.1) | 21.4 (30.7) | 18.6 (30.1) |
| Auto theft | 15.3 (8.3) | 10.1 (7.3) | 9.6 (6.7) |
| Larceny | 39.0 (23.1) | 8.0 (22.6) | 6.1 (21.1) |
| Burglary | 11.3 (8.0) | 3.3 (6.1) | 2.9 (5.8) |

The paper's pre-trend test in Panel 2 only uses quarters −5..−2, even though about 20 pre-quarters exist.

**b. Out-of-sample cohort (analysis/05A).** The paper drops states that launched in 2021Q3–2024 (AZ, CT, NY, AR, WY, MA, OH, KY, NC: 98 cities). Their post-launch effect versus never-legalizers, using the Sun–Abraham estimator:
- property −0.6 (SE 8.8)
- auto theft 5.3 (SE 4.5)
- larceny −1.7 (SE 5.0)

Naive TWFE on the same states gives property 45.6, but their event study shows a −50 to −70 pre-trend climbing toward zero, which is the same trend artifact. The paper's estimate of 74 lies far outside this cohort's confidence interval. (Caveat: post windows for these states are shorter, 4–14 quarters.)

**c. Sports-city heterogeneity.** The interaction rests on 3 treated cities (Denver, Detroit, Philadelphia) against 3 control cities (Dallas, Kansas City, Seattle). Denver's auto theft went from 186 to 440 per 100k per quarter. Dropping Denver halves the interaction.

**d. Timing confounded with COVID.** CO and IL launched in 2020Q2, TN in 2020Q4, MI and VA in 2021Q1. For most treated cities, "post-launch" means "post-COVID" (and the 2021–23 car-theft wave). The control group is half Texas.

## 4. Minor issues
- Table 2 labels raw counts as "rates per 100k" (mean 1,493, max 27,231). The true rate mean is 652 and max 2,447. The "13% of median" happens to be about right.
- Honolulu uses city population (348k) for a county-wide police department (983k).
- Panel 3's completeness filter cuts Illinois from 17 cities to 1 and Pennsylvania from 17 to 2.
- Magnitude: 74 per 100k per quarter (≈300 per 100k per year, +13% of all property crime) is large relative to plausible problem-gambler counts.

## Verdict
The headline (+13% property crime) mostly reflects treated states already trending up relative to Texas-heavy controls, and it does not replicate in the later-legalizing states. A small auto-theft effect (~10 per 100k per quarter) cannot be ruled out but is not established. The larceny and burglary effects disappear once the trend is accounted for.
