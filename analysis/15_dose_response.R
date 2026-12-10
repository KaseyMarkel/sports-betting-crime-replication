# Dose-response: does crime rise more where (and when) more money is bet online?
# Handle = monthly online sports-betting handle from state regulators (data_ext/handle/states/*.csv; sources in
# each row), summed to quarters, divided by the state's adult (18+) population -> $ per adult per quarter.
# Crime = updated Crime Index panel (2018Q1-2026Q3, cities meeting the looser completeness rule).
# Sample: never-legalized states + legalizing states with complete handle data. Pre-launch handle = 0.
#  A. Crime on handle per adult (city + quarter FE)             -> slope per $100 per adult per quarter
#  B. Same plus the binary launch switch                        -> does intensity add anything beyond "legal"?
#  C. Treated states after launch only                          -> within-state: quarters with more betting, more crime?
#  D. State-by-state effect vs average handle (for Figure 18)
suppressMessages({library(data.table); library(fixest)})
options(width = 200)
d <- readRDS("output/ci2026_panel.rds"); setDT(d); d <- d[complete_loose == TRUE]
pop <- fread("data_ext/handle/state_population.csv")
hf <- list.files("data_ext/handle/states", pattern = "^[A-Z]{2}\\.csv$", full.names = TRUE)
h <- rbindlist(lapply(hf, fread), fill = TRUE)[, .(state, year, month, online = as.numeric(online_handle_usd))]
h[, quarter := (month - 1) %/% 3 + 1]
# Quarters sum the months reported; the launch quarter may have <3 months (earlier months are pre-launch zeros)
lq <- h[, .(online = sum(online), allok = all(!is.na(online))), by = .(state, year, quarter)]
hq <- lq[, .(state, year, quarter, online = fifelse(allok, online, NA_real_))]
popy <- pop[, .(state, year, pop_18plus)]
maxy <- max(popy$year); popy <- rbind(popy, popy[year == maxy][, .(state, year = maxy + 1, pop_18plus)], popy[year == maxy][, .(state, year = maxy + 2, pop_18plus)])
popy <- unique(popy, by = c("state", "year"))
hq <- merge(hq, popy, by = c("state", "year"), all.x = TRUE)
hq[, hpa := online / pop_18plus / 100]                       # in hundreds of $ per adult per quarter
have <- unique(hq$state)
cat("States with handle data:", paste(sort(have), collapse = " "), "\n")

d <- merge(d, hq[, .(st = state, year, quarter, hpa)], by = c("st", "year", "quarter"), all.x = TRUE)
d[is_ever_treated == 0 | running_quarter < launch_running_quarter, hpa := 0]
d <- d[is_ever_treated == 0 | st %in% have]
miss <- d[is.na(hpa), .N, by = st]
if (nrow(miss)) { cat("Treated state-quarters with incomplete handle months (dropped):\n"); print(miss) }
d <- d[!is.na(hpa)]
cat(sprintf("Sample: %d cities, %d legalizing states with handle, %d never-legalized states\n",
            uniqueN(d$agency_id), d[is_ever_treated == 1, uniqueN(st)], d[is_ever_treated == 0, uniqueN(st)]))
post <- d[treat == 1]
cat(sprintf("Online handle per adult per quarter after launch: median $%.0f, IQR $%.0f-$%.0f, max $%.0f\n",
            100 * median(post$hpa), 100 * quantile(post$hpa, .25), 100 * quantile(post$hpa, .75), 100 * max(post$hpa)))
ys <- c(property = "cr_property_crime", auto = "cr_auto_theft", larceny = "cr_larceny", burglary = "cr_burglary")
base <- d[running_quarter <= 8, lapply(.SD, mean, na.rm = TRUE), .SDcols = ys]
out <- list()
for (o in names(ys)) {
  y <- ys[[o]]
  a <- coeftable(feols(as.formula(paste(y, "~ hpa | agency_id + running_quarter")), d, cluster = ~st))["hpa", ]
  b <- coeftable(feols(as.formula(paste(y, "~ treat + hpa | agency_id + running_quarter")), d, cluster = ~st))
  c <- coeftable(feols(as.formula(paste(y, "~ hpa | agency_id + running_quarter")), d[is_ever_treated == 0 | treat == 1], cluster = ~st))["hpa", ]
  w <- coeftable(feols(as.formula(paste(y, "~ hpa | agency_id + st^year + running_quarter")), d[treat == 1], cluster = ~st))["hpa", ]
  cat(sprintf("%-9s (baseline %4.0f) A: %6.2f (%5.2f, p=%.3f) | B: treat %6.1f (%5.1f) + dose %6.2f (%5.2f, p=%.3f) | C post-only vs never: %6.2f (%5.2f, p=%.3f) | within state-year (+ quarter FE): %6.2f (%5.2f, p=%.3f)\n",
              o, base[[y]], a[1], a[2], a[4], b["treat", 1], b["treat", 2], b["hpa", 1], b["hpa", 2], b["hpa", 4], c[1], c[2], c[4], w[1], w[2], w[4]))
  out[[o]] <- data.table(outcome = o, baseline = base[[y]], A_b = a[1], A_se = a[2], A_p = a[4], B_treat = b["treat", 1], B_treat_se = b["treat", 2],
                         B_dose = b["hpa", 1], B_dose_se = b["hpa", 2], B_dose_p = b["hpa", 4], C_b = c[1], C_se = c[2], C_p = c[4], W_b = w[1], W_se = w[2], W_p = w[4])
}
fwrite(rbindlist(out), "results/dose_response.csv")
cat("Units: crimes per 100k per quarter, per $100 of online handle per adult per quarter.\n")

## D. State-by-state DiD (each legalizing state vs never-legalized, event time -5..+15) vs mean handle per adult
never <- d[is_ever_treated == 0]
S <- rbindlist(lapply(sort(unique(d[is_ever_treated == 1]$st)), function(s) {
  x <- d[st == s & running_quarter - launch_running_quarter >= -5 & running_quarter - launch_running_quarter <= 15]
  if (x[treat == 0, uniqueN(running_quarter)] < 3 || x[treat == 1, uniqueN(running_quarter)] < 4) return(NULL)
  dd <- rbind(x, never[running_quarter >= min(x$running_quarter) & running_quarter <= max(x$running_quarter)])
  r <- rbindlist(lapply(names(ys), function(o) { m <- feols(as.formula(paste(ys[[o]], "~ treat | agency_id + running_quarter")), dd, vcov = "hetero", notes = FALSE)
    data.table(outcome = o, b = coef(m)[["treat"]], se = se(m)[["treat"]]) }))
  r[, `:=`(state = s, n_cities = x[, uniqueN(agency_id)], hpa = 100 * x[treat == 1, mean(hpa)], launch_rq = x[is_ever_treated == 1, min(launch_running_quarter)], paper_cohort = s %in% c("CO","IL","IN","MI","NH","OR","PA","RI","TN","VA"))]
}))
fwrite(S, "results/dose_by_state.csv")
cat("\nD. State-by-state effect vs mean online handle per adult per quarter (post-launch, within window)\n")
for (o in names(ys)) {
  x <- S[outcome == o]; ct <- coeftable(lm(b ~ I(hpa / 100), x, weights = 1 / se^2))[2, ]
  u <- coeftable(lm(b ~ I(hpa / 100), x))[2, ]
  k <- coeftable(lm(b ~ I(hpa / 100) + launch_rq, x))[2, ]
  cat(sprintf("  %-9s %2d states: precision-weighted slope %6.2f (SE %5.2f, p=%.3f) | unweighted %6.2f (%5.2f, p=%.3f) | unweighted + launch date %6.2f (%5.2f, p=%.3f) | Spearman %.2f; corr(handle, launch date) %.2f\n",
              o, nrow(x), ct[1], ct[2], ct[4], u[1], u[2], u[4], k[1], k[2], k[4], cor(x$b, x$hpa, method = "spearman"), cor(x$hpa, x$launch_rq)))
}
print(S[outcome %in% c("property", "auto"), .(state, outcome, b = round(b, 1), se = round(se, 1), hpa = round(hpa), n_cities)][order(outcome, -hpa)])
