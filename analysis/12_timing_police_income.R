# Cheap diagnostic tests on the authors' panels (no new data)
#  A. Event time vs calendar time: does the rise follow each state's launch date or the calendar?
#  B. Police staffing: did treated states lose officers differently, and does controlling for it matter?
#  C. Matched-horizon comparison: paper's cohort vs later legalizers at the same event times (Sun-Abraham, 0..8)
#  D. Income / poverty interactions within state (state x quarter FE), removing "which states are richer"
suppressMessages({library(data.table); library(fixest)})
options(width = 200)
ys <- c("cr_property_crime", "cr_auto_theft", "cr_larceny", "cr_burglary")
p3 <- readRDS("osf/data/final/panel3.rds"); setDT(p3)
df <- readRDS("output/df_rel.rds")
out <- list()

## A. Event time vs calendar time ------------------------------------------------------------------------------
# All cohorts in panel 3 (2018-2024) except NJ (launched 2018Q3, no pre-period) vs never-treated.
# Model 1: event-time effects only (as in a standard event study).
# Model 2: event-time effects + a separate calendar-quarter path for ever-legalizing states.
# If the "effect" is a launch effect, event-time terms survive model 2. If ever-legalizing states simply share a
# different calendar path, the event-time terms collapse and the calendar terms carry the fit.
A <- p3[state != "NJ"]
A[, ever := as.integer(is_ever_treated == 1)]
A[, et := fifelse(ever == 1, running_quarter - launch_running_quarter, NA_real_)]
A[, etb := fcase(ever == 0, "never", et < -4, "pre_far", et < 0, "pre_1y", et < 4, "post_0_3", et < 8, "post_4_7",
                 et < 12, "post_8_11", default = "post_12p")]
A[, etb := factor(etb, levels = c("pre_1y", "never", "pre_far", "post_0_3", "post_4_7", "post_8_11", "post_12p"))]
cat("A. Event time vs calendar time. Cohorts:", A[ever == 1, uniqueN(state)], "states,", A[ever == 1, uniqueN(agency_id)], "cities; never:",
    A[ever == 0, uniqueN(agency_id)], "cities\n")
for (y in ys) {
  m1 <- feols(as.formula(paste(y, "~ i(etb, ref = c('pre_1y','never')) | agency_id + running_quarter")), A, cluster = ~state_id)
  m2 <- feols(as.formula(paste(y, "~ i(etb, ref = c('pre_1y','never')) + i(running_quarter, ever, ref = 1) | agency_id + running_quarter")), A, cluster = ~state_id)
  post <- grep("post", names(coef(m1)), value = TRUE)
  w1 <- wald(m1, keep = "post", print = FALSE); w2 <- wald(m2, keep = "etb::post", print = FALSE)
  wc <- wald(m2, keep = "running_quarter", print = FALSE)
  c1 <- coeftable(m1)[post, ]; c2 <- coeftable(m2)[post, ]
  cat(sprintf("  %-18s event-time only: %s | joint p=%.3f\n", y, paste(sprintf("%s %.0f(%.0f)", sub("etb::", "", post), c1[, 1], c1[, 2]), collapse = "  "), w1$p))
  cat(sprintf("  %-18s + calendar path: %s | joint p=%.3f ; calendar terms joint p=%.3f\n", "", paste(sprintf("%s %.0f(%.0f)", sub("etb::", "", post), c2[, 1], c2[, 2]), collapse = "  "), w2$p, wc$p))
  out$A <- rbind(out$A, data.table(outcome = y, model = "event_time_only", term = sub("etb::", "", post), b = c1[, 1], se = c1[, 2], joint_p = w1$p),
                 data.table(outcome = y, model = "plus_calendar_path", term = sub("etb::", "", post), b = c2[, 1], se = c2[, 2], joint_p = w2$p, calendar_joint_p = wc$p), fill = TRUE)
}
fwrite(out$A, "results/timing_event_vs_calendar.csv")

# Gap by calendar quarter for each launch-timing group (for the figure): mean rate of group minus never-treated,
# demeaned by each group's own 2018 average gap
A[, grp := fcase(ever == 0, "never", launch_running_quarter <= 8, "2019 (PA RI IN NH OR)", launch_running_quarter <= 12, "2020 (CO IL TN)",
                 launch_running_quarter <= 13, "2021Q1 (MI VA)", launch_running_quarter <= 17, "2021Q3-22 (AZ WY CT AR NY)", default = "2023-24 (MA OH KY NC)")]
G <- A[, lapply(.SD, mean, na.rm = TRUE), by = .(grp, running_quarter), .SDcols = ys]
N <- G[grp == "never"]; G <- merge(G[grp != "never"], N[, c("running_quarter", ys), with = FALSE], by = "running_quarter", suffixes = c("", "_never"))
for (y in ys) G[, (paste0("gap_", y)) := get(y) - get(paste0(y, "_never"))]
for (y in ys) G[, (paste0("gap_", y)) := get(paste0("gap_", y)) - mean(get(paste0("gap_", y))[running_quarter <= 4]), by = grp]
G <- merge(G, A[ever == 1, .(launch = min(launch_running_quarter), last_launch = max(launch_running_quarter)), by = grp], by = "grp")
fwrite(G[, c("grp", "running_quarter", "launch", "last_launch", paste0("gap_", ys)), with = FALSE], "results/timing_gap_by_group.csv")

## B. Police staffing ------------------------------------------------------------------------------------------
cat("\nB. Police staffing (officers per 1,000 residents), paper's panel 3a\n")
for (v in c("officer_rate_per_1k_pop", "employee_rate_per_1k_pop")) {
  ct <- coeftable(feols(as.formula(paste(v, "~ treat | agency_id + running_quarter")), df, cluster = ~state_id))["treat", ]
  cat(sprintf("  DiD on %-26s %6.3f (SE %5.3f, p=%.3f); pre-period mean %.2f\n", v, ct[1], ct[2], ct[4], df[treat == 0, mean(get(v), na.rm = TRUE)]))
  out$B <- rbind(out$B, data.table(test = paste("DiD on", v), outcome = v, b = ct[1], se = ct[2], p = ct[4]))
}
for (y in ys) {
  ct <- coeftable(feols(as.formula(paste(y, "~ treat + officer_rate_per_1k_pop | agency_id + running_quarter")), df, cluster = ~state_id))["treat", ]
  cat(sprintf("  %-18s controlling for officer rate: %6.1f (SE %5.1f, p=%.3f)\n", y, ct[1], ct[2], ct[4]))
  out$B <- rbind(out$B, data.table(test = "main spec + officer rate", outcome = y, b = ct[1], se = ct[2], p = ct[4]))
}
fwrite(out$B, "results/police_staffing.csv")

## C. Matched horizon ------------------------------------------------------------------------------------------
cat("\nC. Matched horizon: Sun-Abraham ATT over event time 0..8, paper's cohort vs later legalizers\n")
E <- copy(df); E[is_ever_treated == 0, launch_running_quarter := 1000]
L <- p3[is_ever_treated == 0 | launch_running_quarter >= 15]; L[is_ever_treated == 0, launch_running_quarter := 1000]
for (y in ys) {
  r <- sapply(list(early = E, late = L), function(dd) {
    m <- feols(as.formula(paste(y, "~ sunab(launch_running_quarter, running_quarter) | agency_id + running_quarter")), dd, cluster = ~state_id)
    a <- aggregate(m, c("ATT08" = "running_quarter::([0-8]):cohort")); a[1, 1:2] })
  z <- (r[1, "early"] - r[1, "late"]) / sqrt(r[2, "early"]^2 + r[2, "late"]^2)
  cat(sprintf("  %-18s paper's states %6.1f (%5.1f) | later states %6.1f (%5.1f) | difference z = %.2f, p = %.3f | later-states MDE (80%% power) = %.1f\n",
              y, r[1, "early"], r[2, "early"], r[1, "late"], r[2, "late"], z, 2 * pnorm(-abs(z)), 2.8 * r[2, "late"]))
  out$C <- rbind(out$C, data.table(outcome = y, early_b = r[1, "early"], early_se = r[2, "early"], late_b = r[1, "late"], late_se = r[2, "late"],
                                   diff_p = 2 * pnorm(-abs(z)), late_mde80 = 2.8 * r[2, "late"]))
}
fwrite(out$C, "results/matched_horizon.csv")

## D. Income / poverty within state -----------------------------------------------------------------------------
cat("\nD. Income/poverty interactions: across all cities (as in authors' code) vs within state (state x quarter FE)\n")
for (y in ys) for (m in c("high_hh_income", "high_poverty")) {
  a <- coeftable(feols(as.formula(paste0(y, " ~ treat * ", m, " | agency_id + running_quarter")), df, cluster = ~state_id))[paste0("treat:", m), ]
  w <- coeftable(feols(as.formula(paste0(y, " ~ treat:", m, " | agency_id + state^running_quarter")), df, cluster = ~state_id))[paste0("treat:", m), ]
  cat(sprintf("  %-18s x %-15s all cities %6.1f (%5.1f, p=%.3f) | within state %6.1f (%5.1f, p=%.3f)\n", y, m, a[1], a[2], a[4], w[1], w[2], w[4]))
  out$D <- rbind(out$D, data.table(outcome = y, moderator = m, all_b = a[1], all_se = a[2], all_p = a[4], within_b = w[1], within_se = w[2], within_p = w[4]))
}
fwrite(out$D, "results/income_poverty_within_state.csv")
