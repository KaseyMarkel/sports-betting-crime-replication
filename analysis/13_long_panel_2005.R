# Long pre-period: FBI Return A 2005-2013 (same master files the authors used; matches their 2014-2017 values
# exactly) spliced onto the authors' Panel 2 (2014-2024), same 277 agencies. Rates use the FBI population throughout.
#  A. Differential linear pre-trend, 2005-launch vs 2014-launch
#  B. Event study by year relative to launch, back to -14 years
#  C. Imputation estimate (0..+15 quarters) with the pre-trend estimated from 2005 vs from 2014
#  D. Placebo launch dates 2008-2017 (no legal betting anywhere): how often does the paper's design find effects
#     as large as the real one?
suppressMessages({library(data.table); library(fixest)})
options(width = 200); set.seed(4)
p2 <- readRDS("osf/data/final/panel2.rds"); setDT(p2)
q <- fread("data_ext/fbi_pre2014/quarterly_offenses_2005_2017.csv")
meta <- unique(p2[, .(ori, agency_id, state, state_id, division, is_ever_treated, launch_running_quarter)])
old <- merge(q[year <= 2013], meta, by = "ori")
setnames(old, c("motor_vehicle_theft", "population"), c("auto_theft", "fbi_population"))
new <- p2[, .(ori, year, quarter, auto_theft, larceny, burglary, fbi_population, agency_id, state, state_id, division, is_ever_treated, launch_running_quarter)]
L <- rbind(old[, names(new), with = FALSE], new)
L[, property_crime := auto_theft + larceny + burglary]
L[, t := (year - 2005) * 4 + quarter]                       # 2005Q1 = 1
L[, launch_t := launch_running_quarter + 36]                 # panel 2 running_quarter 1 = 2014Q1 = t 37
for (v in c("property_crime", "auto_theft", "larceny", "burglary")) L[, (paste0("cr_", v)) := get(v) / fbi_population * 1e5]
L <- L[is_ever_treated == 0 | (launch_running_quarter >= 21 & launch_running_quarter <= 29)]   # paper's cohorts
cat("Long panel:", uniqueN(L$agency_id), "cities (", L[is_ever_treated == 1, uniqueN(agency_id)], "treated ),", min(L$year), "-", max(L$year), "\n")
ys <- c("cr_property_crime", "cr_auto_theft", "cr_larceny", "cr_burglary")
fwrite(L[, c("ori", "agency_id", "state", "year", "quarter", "t", "is_ever_treated", "launch_t", ys), with = FALSE], "output/long_panel_2005_2024.csv")
out <- list()

## A. Pre-trend slopes
cat("\nA. Differential linear pre-trend (treated minus control, per quarter), pre-launch observations only\n")
for (y in ys) for (start in c(2005, 2014)) {
  u <- L[year >= start & (is_ever_treated == 0 | t < launch_t)]
  ct <- coeftable(feols(as.formula(paste(y, "~ is_ever_treated:t | agency_id + t")), u, cluster = ~state_id))[1, ]
  cat(sprintf("  %-18s from %d: %5.2f/qtr (SE %4.2f, p=%.3f)\n", y, start, ct[1], ct[2], ct[4]))
  out$A <- rbind(out$A, data.table(outcome = y, start = start, slope = ct[1], se = ct[2], p = ct[4]))
}
fwrite(out$A, "results/long_pretrend_slopes.csv")

## B. Event study by year relative to launch
L[, ry := fifelse(is_ever_treated == 1, floor((t - launch_t) / 4), -1)]
L[, ry := pmax(pmin(ry, 3), -14)]
cat("\nB. Event study, years relative to launch (ref = year -1)\n")
for (y in ys) {
  ct <- coeftable(feols(as.formula(paste(y, "~ i(ry, is_ever_treated, ref = -1) | agency_id + t")), L, cluster = ~state_id))
  k <- as.numeric(sub(".*::(-?[0-9]+):.*", "\\1", rownames(ct)))
  out$B <- rbind(out$B, data.table(outcome = y, year = k, b = ct[, 1], se = ct[, 2]))
  cat(sprintf("  %-18s %s\n", y, paste(sprintf("%+d:%.0f", k, ct[, 1]), collapse = " ")))
}
fwrite(out$B, "results/long_eventstudy_yearly.csv")

## C. Imputation with trend from 2005 vs 2014
L[, D := as.integer(is_ever_treated == 1 & t >= launch_t)]
Lc <- L[is_ever_treated == 0 | t <= launch_t + 15]
imp <- function(dd, y, trend) {
  u <- dd[D == 0 & !is.na(get(y))]
  f <- if (trend) paste(y, "~ is_ever_treated:t | agency_id + t") else paste(y, "~ 1 | agency_id + t")
  m <- feols(as.formula(f), u, notes = FALSE)
  tp <- dd[D == 1 & !is.na(get(y))]; tp[, yh := predict(m, newdata = tp)]; tp[, mean(get(y) - yh, na.rm = TRUE)]
}
boot <- function(dd, y, trend, B = 200) {
  trs <- unique(dd[is_ever_treated == 1]$state); cts <- unique(dd[is_ever_treated == 0]$state)
  sd(replicate(B, { s <- c(sample(trs, replace = TRUE), sample(cts, replace = TRUE))
    bb <- rbindlist(lapply(seq_along(s), function(i) { x <- dd[state == s[i]]; x[, agency_id := paste0(agency_id, "_", i)]; x }))
    tryCatch(imp(bb, y, trend), error = function(e) NA) }), na.rm = TRUE)
}
cat("\nC. Imputation ATT over 0..+15 quarters [state-block bootstrap SE]\n")
for (y in ys) for (start in c(2005, 2014)) {
  dd <- Lc[year >= start]
  e0 <- imp(dd, y, FALSE); e1 <- imp(dd, y, TRUE); s0 <- boot(dd, y, FALSE); s1 <- boot(dd, y, TRUE)
  cat(sprintf("  %-18s pre-period from %d: parallel trends %6.1f [%5.1f] | linear trend %6.1f [%5.1f]\n", y, start, e0, s0, e1, s1))
  out$C <- rbind(out$C, data.table(outcome = y, start = start, parallel = e0, parallel_se = s0, trend = e1, trend_se = s1))
}
fwrite(out$C, "results/long_trend_adjusted.csv")

## D. Placebo launch dates
cat("\nD. Placebo launches: paper's design (TWFE, -5..+15 window, 4 pre-quarters) applied at fake dates, real cohort\n")
cat("   structure shifted back in time; data end before the earliest real launch (2018Q4), so no real betting is included\n")
real <- unique(L[is_ever_treated == 1, .(state, launch_t)])
first_real <- min(real$launch_t)
pl <- rbindlist(lapply(seq(-44, -20, by = 1), function(shift) {     # shift every cohort back 5-11 years
  dd <- L[t < first_real]; dd <- merge(dd, real[, .(state, fake = launch_t + shift)], by = "state", all.x = TRUE)
  dd[, qsl := t - fake]; dd <- dd[is_ever_treated == 0 | (qsl >= -5 & qsl <= 15)]
  dd[, tt := as.integer(is_ever_treated == 1 & qsl >= 0)]
  if (dd[tt == 1, uniqueN(t)] < 8) return(NULL)
  rbindlist(lapply(ys, function(y) { ct <- coeftable(feols(as.formula(paste(y, "~ tt | agency_id + t")), dd, cluster = ~state_id, notes = FALSE))["tt", ]
    data.table(shift = shift, fake_first = min(dd[is_ever_treated == 1]$fake, na.rm = TRUE), outcome = y, b = ct[1], se = ct[2], p = ct[4]) }))
}))
pl[, fake_year := 2005 + (fake_first - 1) %/% 4]
fwrite(pl, "results/placebo_dates.csv")
real_b <- c(cr_property_crime = 73.9, cr_auto_theft = 23.8, cr_larceny = 42.5, cr_burglary = 7.58)
for (y in ys) {
  x <- pl[outcome == y]
  cat(sprintf("  %-18s %d placebo dates (first fake launch %d-%d): mean %6.1f, SD %5.1f, share p<0.05: %.2f, share |b| >= paper's %.1f: %.2f\n",
              y, nrow(x), min(x$fake_year), max(x$fake_year), mean(x$b), sd(x$b), mean(x$p < 0.05), real_b[y], mean(abs(x$b) >= real_b[y])))
}
