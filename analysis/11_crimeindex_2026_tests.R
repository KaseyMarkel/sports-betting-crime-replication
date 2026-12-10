# Tests on the updated Crime Index panel (output/ci2026_panel.rds, built by 10_build_crimeindex_2026.R)
#  a. paper's exact spec on (i) the authors' 215 cities through 2024, (ii) all complete cities through 2024,
#     (iii) all complete cities through 2026Q3 with the window extended to +22 quarters
#  b. later legalizers (launch 2021Q3+, incl. NC and MO) vs never-treated: Sun-Abraham
#  c. Missouri alone vs never-treated, with a state-placebo distribution
#  d. pooled Sun-Abraham, all cohorts vs never-treated
suppressMessages({library(data.table); library(fixest)})
options(width = 200); set.seed(11)
P <- readRDS("output/ci2026_panel.rds")
ys <- c(property = "cr_property_crime", auto = "cr_auto_theft", larceny = "cr_larceny", burglary = "cr_burglary")
p3a_ids <- unique(paste0(readRDS("osf/data/final/panel3a.rds")$ori, "00"))
EST <- list(); ES <- list()
add <- function(test, sample, y, b, se, p, dd) EST[[length(EST) + 1]] <<- data.table(test, sample, outcome = names(ys)[ys == y], estimate = b, se, p,
  n_cities = uniqueN(dd$id), n_treated_cities = uniqueN(dd[is_ever_treated == 1]$id), n_treated_states = uniqueN(dd[is_ever_treated == 1]$st))
show <- function(tname) { x <- rbindlist(EST); x <- x[x$test == tname]
  cat(sprintf("  %-34s %-9s %8.1f (%5.1f) p=%.3f  cities=%d treated cities=%d states=%d\n", x$sample, x$outcome, x$estimate, x$se, x$p,
              x$n_cities, x$n_treated_cities, x$n_treated_states), sep = "") }

## a. Paper's spec ------------------------------------------------------------------------------------------
paper_spec <- function(dd, max_rq, win_hi) {
  # Missouri was a never-treated control in the paper; it stays a control for every quarter before its own launch
  dd <- copy(dd[!(st == "MO" & running_quarter >= launch_running_quarter)])
  dd[st == "MO", `:=`(is_ever_treated = 0L, treat = 0L, launch_running_quarter = NA_integer_)]
  dd <- dd[running_quarter <= max_rq & (is_ever_treated == 0 | (launch_running_quarter >= 5 & launch_running_quarter <= 13))]
  dd[, qsl := running_quarter - launch_running_quarter]
  dd <- dd[is_ever_treated == 0 | (qsl >= -5 & qsl <= win_hi)]
  dd[, tm := mean(treat), by = id]; dd[tm < 1]
}
cat("a. Paper's specification (TWFE, cohorts 2019Q1-2021Q1 vs never-treated, state-clustered)\n")
# (i-0): same cities and counts, but rates use the authors' ACS population instead of the Crime Index population
p3a_pop <- unique(as.data.table(readRDS("osf/data/final/panel3a.rds"))[, .(id = paste0(ori, "00"), running_quarter, census_population)])
P0 <- merge(P[id %in% p3a_ids], p3a_pop, by = c("id", "running_quarter"))
for (v in c("property_crime", "auto_theft", "larceny", "burglary")) P0[, (paste0("cr_", v)) := get(v) / census_population * 1e5]
samples_a <- list(
  "(i-0) authors' cities, their pop"     = paper_spec(P0, 28, 15),
  "(i) authors' 215 cities, to 2024"     = paper_spec(P[id %in% p3a_ids], 28, 15),
  "(ii) all complete cities, to 2024"    = paper_spec(P[complete_2024 == TRUE], 28, 15),
  "(iii) all complete, to 2026Q3, +22"   = paper_spec(P[complete == TRUE], 35, 22),
  "(iii-b) looser completeness, +22"     = paper_spec(P[complete_loose == TRUE], 35, 22))
for (s in names(samples_a)) for (y in ys) {
  dd <- samples_a[[s]]; ct <- coeftable(feols(as.formula(paste(y, "~ treat | agency_id + running_quarter")), dd, cluster = ~state_id))["treat", ]
  add("a_paper_spec", s, y, ct[1], ct[2], ct[4], dd[!is.na(get(y))])
}
show("a_paper_spec")
# event study for (iii), for the figure
dd <- samples_a[["(iii) all complete, to 2026Q3, +22"]]
dd[, k := fifelse(is_ever_treated == 1, running_quarter - launch_running_quarter, -1)]
for (y in ys) { ct <- coeftable(feols(as.formula(paste(y, "~ i(k, is_ever_treated, ref = -1) | agency_id + running_quarter")), dd, cluster = ~state_id))
  ES[[length(ES) + 1]] <- data.table(test = "a_iii_paper_cohort_twfe", outcome = names(ys)[ys == y],
    k = as.numeric(sub(".*::(-?[0-9]+):.*", "\\1", rownames(ct))), b = ct[, 1], se = ct[, 2]) }

## Sun-Abraham helper ---------------------------------------------------------------------------------------
sa <- function(dd, y, test, sample) {
  dd <- copy(dd); dd[, cohort := fifelse(is_ever_treated == 1, launch_running_quarter, 10000L)]
  m <- feols(as.formula(paste(y, "~ sunab(cohort, running_quarter) | agency_id + running_quarter")), dd, cluster = ~state_id)
  a <- summary(m, agg = "ATT")$coeftable["ATT", ]
  # ATT over event time 0..15 (the paper's horizon): drop treated observations beyond +15 and re-estimate
  d15 <- dd[is_ever_treated == 0 | running_quarter - launch_running_quarter <= 15]
  b <- summary(feols(as.formula(paste(y, "~ sunab(cohort, running_quarter) | agency_id + running_quarter")), d15, cluster = ~state_id), agg = "ATT")$coeftable["ATT", ]
  du <- dd[!is.na(get(y))]
  add(test, paste(sample, "- ATT all post"), y, a[1], a[2], a[4], du)
  add(test, paste(sample, "- ATT 0..15"), y, b[1], b[2], b[4], du)
  ct <- coeftable(m); kk <- as.numeric(sub("running_quarter::", "", rownames(ct)))
  ES[[length(ES) + 1]] <<- data.table(test = test, outcome = names(ys)[ys == y], k = kk, b = ct[, 1], se = ct[, 2])[k >= -8 & k <= 20]
}

## b. Later legalizers --------------------------------------------------------------------------------------
cat("\nb. Later legalizers (online launch 2021Q3 or later) vs never-treated, Sun-Abraham\n")
Lb <- P[complete == TRUE & (is_ever_treated == 0 | launch_running_quarter >= 15)]
post_q <- unique(Lb[is_ever_treated == 1, .(st, launch_running_quarter, post_quarters_in_data = 35L - launch_running_quarter + 1L,
                                            cities = uniqueN(id)), by = st][, .(st, launch_running_quarter, post_quarters_in_data)])
post_q <- merge(post_q, Lb[is_ever_treated == 1, .(cities = uniqueN(id)), by = st], by = "st")[order(launch_running_quarter)]
cat("  Quarters observed from launch quarter through 2026Q3, by state:\n"); print(post_q)
fwrite(post_q, "results/ci2026_late_states_post_quarters.csv")
for (y in ys) sa(Lb, y, "b_late_sunab", "late legalizers, strict completeness")
for (y in ys) sa(P[complete_loose == TRUE & (is_ever_treated == 0 | launch_running_quarter >= 15)], y, "b_late_sunab", "late legalizers, looser completeness")
for (y in ys) { ct <- coeftable(feols(as.formula(paste(y, "~ treat | agency_id + running_quarter")), Lb, cluster = ~state_id))["treat", ]
  add("b_late_sunab", "late legalizers, naive TWFE", y, ct[1], ct[2], ct[4], Lb[!is.na(get(y))]) }
show("b_late_sunab")

## c. Missouri alone ----------------------------------------------------------------------------------------
cat("\nc. Missouri (online Dec 2025 = 2025Q4) vs never-treated; 4 post quarters (2025Q4-2026Q3). Weak test.\n")
Mc <- P[complete == TRUE & (is_ever_treated == 0 | st == "MO")]
nev_states <- Mc[is_ever_treated == 0, .(n = uniqueN(id)), by = st][n >= 3, st]
for (y in ys) {
  ct <- coeftable(feols(as.formula(paste(y, "~ treat | agency_id + running_quarter")), Mc, cluster = ~state_id))["treat", ]
  # placebo: give Missouri's launch quarter to each never-treated state (>= 3 cities) in turn, Missouri dropped
  pl <- sapply(nev_states, function(s) { x <- copy(Mc[st != "MO"]); x[, tt := as.integer(st == s & running_quarter >= 32)]
    coef(feols(as.formula(paste(y, "~ tt | agency_id + running_quarter")), x, notes = FALSE))["tt"] })
  p_pl <- mean(abs(pl) >= abs(ct[1]))
  add("c_missouri", "Missouri vs never-treated (clustered p)", y, ct[1], ct[2], ct[4], Mc[!is.na(get(y))])
  add("c_missouri", sprintf("Missouri, placebo-state p (%d states)", length(nev_states)), y, ct[1], sd(pl), p_pl, Mc[!is.na(get(y))])
}
show("c_missouri")

## d. Pooled Sun-Abraham, all cohorts ----------------------------------------------------------------------
cat("\nd. All cohorts pooled vs never-treated, Sun-Abraham\n")
Dd <- P[complete == TRUE]
for (y in ys) sa(Dd, y, "d_all_sunab", "all cohorts, strict completeness")
for (y in ys) sa(P[complete == TRUE & (is_ever_treated == 0 | (launch_running_quarter >= 5 & launch_running_quarter <= 13))], y,
                 "d_paper_cohort_sunab", "paper cohorts only, to 2026Q3")
show("d_all_sunab"); show("d_paper_cohort_sunab")

E <- rbindlist(EST); fwrite(E, "results/ci2026_estimates.csv")
fwrite(rbindlist(ES), "results/ci2026_eventstudy.csv")
cat("\nSaved results/ci2026_estimates.csv (", nrow(E), "rows) and results/ci2026_eventstudy.csv\n")
