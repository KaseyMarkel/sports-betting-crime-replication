# Synthetic difference-in-differences (Arkhangelsky et al. 2021) on the 2005-2024 long panel.
# SDID reweights control cities (and pre-period quarters) so the controls' pre-launch path matches the treated
# cities'. If the paper's effect reflects differing pre-trends, SDID should shrink it; if it is a real launch
# effect, SDID should keep it.
# Run per launch cohort (balanced panel required), pre-period 2010Q1 to launch-1, post launch..launch+15
# (truncated at 2024Q4). Cohort estimates are averaged with weights = number of treated cities. SEs: placebo
# method per cohort, combined assuming independence across cohorts.
suppressMessages({library(data.table); library(synthdid)})
options(width = 200); set.seed(5)
L <- fread("output/long_panel_2005_2024.csv")
ys <- c("cr_property_crime", "cr_auto_theft", "cr_larceny", "cr_burglary")
PRE_START <- (2010 - 2005) * 4 + 1
cohorts <- sort(unique(L[is_ever_treated == 1]$launch_t))
res <- list()
for (y in ys) for (g in cohorts) {
  post_end <- min(g + 15, max(L$t))
  w <- L[t >= PRE_START & t <= post_end & (is_ever_treated == 0 | launch_t == g)]
  w <- w[, if (all(!is.na(get(y))) && .N == (post_end - PRE_START + 1)) .SD, by = agency_id]   # balanced units only
  if (w[is_ever_treated == 1, uniqueN(agency_id)] == 0) next
  setorder(w, -is_ever_treated, agency_id, t)   # synthdid wants controls first: reorder below
  w[, unit := paste0(ifelse(is_ever_treated == 1, "T_", "C_"), agency_id)]
  Y <- as.matrix(dcast(w, unit ~ t, value.var = y), rownames = "unit")
  Y <- rbind(Y[grepl("^C_", rownames(Y)), , drop = FALSE], Y[grepl("^T_", rownames(Y)), , drop = FALSE])
  N0 <- sum(grepl("^C_", rownames(Y))); N1 <- nrow(Y) - N0; T0 <- g - PRE_START
  est_sdid <- synthdid_estimate(Y, N0, T0); est_did <- did_estimate(Y, N0, T0); est_sc <- sc_estimate(Y, N0, T0)
  se <- tryCatch(sqrt(vcov(est_sdid, method = "placebo", replications = 200)), error = function(e) NA)
  res[[length(res) + 1]] <- data.table(outcome = y, cohort_t = g, cohort_year = 2005 + (g - 1) %/% 4, cohort_q = (g - 1) %% 4 + 1,
    N0 = N0, N1 = N1, T0 = T0, T1 = ncol(Y) - T0, sdid = as.numeric(est_sdid), sdid_se = as.numeric(se), did = as.numeric(est_did), sc = as.numeric(est_sc))
}
R <- rbindlist(res)
fwrite(R, "results/synthdid_by_cohort.csv")
cat("Per-cohort estimates (crimes per 100k per quarter):\n"); print(R[, lapply(.SD, function(x) if (is.numeric(x)) round(x, 1) else x)])
A <- R[, .(sdid = weighted.mean(sdid, N1), sdid_se = sqrt(sum((N1 / sum(N1))^2 * sdid_se^2, na.rm = TRUE)),
           did = weighted.mean(did, N1), sc = weighted.mean(sc, N1), treated_cities = sum(N1), controls = max(N0)), by = outcome]
A[, sdid_p := 2 * pnorm(-abs(sdid / sdid_se))]
fwrite(A, "results/synthdid_pooled.csv")
cat("\nPooled across cohorts (weights = treated cities):\n"); print(A[, lapply(.SD, function(x) if (is.numeric(x)) round(x, 3) else x)])
