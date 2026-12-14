# Multiple-testing audit: every hypothesis test the authors' modeling_main.Rmd runs, with corrected p-values.
#  A. 9 main outcomes (paper Tables 3 + 6): Bonferroni, Holm, BH, and Westfall-Young stepdown (state permutations)
#  B. heterogeneity interactions: the 12 reported (Tables 4, 7-9) and all 45 the code runs (9 outcomes x 5 moderators)
#  C. arrest regressions: the 32 reported (Tables 5, 10-12) and all the code runs (18 crimes x 4 groups x 4 variants)
suppressMessages({library(data.table); library(fixest)})
options(width = 200); set.seed(3)
df <- readRDS("output/df_rel.rds")
pv <- function(m, term) { ct <- coeftable(m); ct[term, c(1, 2, 4)] }

## A. Main outcomes ----------------------------------------------------------------------------------------------
prop <- c("cr_property_crime", "cr_auto_theft", "cr_larceny", "cr_burglary")
viol <- c("cr_violent_crime", "cr_murder", "cr_robbery", "cr_aggravated_assault", "cr_rape")
main <- c(prop, viol)
A <- rbindlist(lapply(main, function(y) { r <- pv(feols(as.formula(paste(y, "~ treat | agency_id + running_quarter")), df, cluster = ~state_id), "treat")
  data.table(outcome = y, b = r[1], se = r[2], p = r[3], t = r[1] / r[2]) }))

# Westfall-Young free stepdown (max-|t|), permuting launch dates across states exactly as in script 05
d <- readRDS("osf/data/final/panel3a.rds"); setDT(d)
st <- unique(d[, .(state, L = ifelse(is_ever_treated == 1, launch_running_quarter, NA))])
base <- d[, !c("launch_running_quarter")]
tstats <- function(stt) {
  dd <- merge(base, stt, by = "state"); dd[, tr := as.integer(!is.na(L))]; dd[, qsl := running_quarter - L]
  dd <- dd[tr == 0 | (qsl >= -5 & qsl <= 15)]; dd[, tt := as.integer(tr == 1 & qsl >= 0)]
  ms <- feols(.[main] ~ tt | agency_id + running_quarter, dd, cluster = ~state_id, notes = FALSE)
  sapply(ms, function(m) { ct <- coeftable(m); ct["tt", 1] / ct["tt", 2] })
}
B_PERM <- 1000
Tperm <- t(replicate(B_PERM, { s2 <- copy(st); s2[, L := sample(L)]; tstats(s2) }))
o <- order(-abs(A$t)); padj <- numeric(length(main))
for (j in seq_along(o)) {
  rest <- o[j:length(o)]
  mx <- apply(abs(Tperm[, rest, drop = FALSE]), 1, max)
  padj[o[j]] <- mean(mx >= abs(A$t[o[j]]))
}
# stepdown ratchet: no later hypothesis may look more surprising than the one queued ahead of it
for (j in 2:length(o)) padj[o[j]] <- max(padj[o[j]], padj[o[j - 1]])   # enforce monotonicity
A[, `:=`(p_bonf = pmin(1, p * .N), p_holm = p.adjust(p, "holm"), p_bh = p.adjust(p, "BH"), p_wy = padj)]
cat("A. Nine main outcomes (Tables 3 and 6). Cluster-robust p, then family-wise corrections\n")
print(A[, .(outcome, b = round(b, 2), se = round(se, 2), p = round(p, 4), bonferroni = round(p_bonf, 3), holm = round(p_holm, 3),
            BH = round(p_bh, 3), westfall_young = round(p_wy, 3))])
fwrite(A, "results/mt_main_outcomes.csv")

## B. Heterogeneity --------------------------------------------------------------------------------------------
mods <- c("high_college_enrollment", "high_young_pop", "high_sports", "high_hh_income", "high_poverty")
H <- rbindlist(lapply(main, function(y) rbindlist(lapply(mods, function(m) {
  r <- pv(feols(as.formula(paste0(y, " ~ treat * ", m, " | agency_id + running_quarter")), df, cluster = ~state_id), paste0("treat:", m))
  data.table(outcome = y, moderator = m, b = r[1], se = r[2], p = r[3]) }))))
H[, reported := outcome %in% prop & moderator %in% mods[1:3]]
H[(reported), p_holm_reported := p.adjust(p, "holm")][(reported), p_bh_reported := p.adjust(p, "BH")]
H[, `:=`(p_holm_all = p.adjust(p, "holm"), p_bh_all = p.adjust(p, "BH"))]
cat("\nB. Heterogeneity interactions: 12 reported in the paper (of", nrow(H), "the code runs)\n")
print(H[(reported), .(outcome, moderator, b = round(b, 1), se = round(se, 1), p = round(p, 4),
                      holm_12 = round(p_holm_reported, 3), BH_12 = round(p_bh_reported, 3), holm_45 = round(p_holm_all, 3), BH_45 = round(p_bh_all, 3))])
cat(sprintf("  Unreported interactions (income, poverty, violent outcomes): %d run, %d with p < 0.05\n",
            H[!(reported), .N], H[!(reported) & p < .05, .N]))
fwrite(H, "results/mt_heterogeneity.csv")

## C. Arrests --------------------------------------------------------------------------------------------------
crimes <- c("property_crime", "violent_crime", "auto_theft", "larceny", "burglary", "murder", "robbery", "rape", "aggravated_assault",
            "forgery", "fraud", "embezzlement", "gambling", "drug", "vandalism", "stolen_property", "sex_offenses", "prostitution")
demos <- c("female_18_39", "male_18_39", "female_40_over", "male_40_over")
variants <- list(m0_default  = "treat | agency_id + running_quarter",
                 m0_division = "treat | agency_id + division^running_quarter",
                 m2_default  = "treat + employee_rate_per_1k_pop | agency_id + running_quarter",
                 m2_division = "treat + employee_rate_per_1k_pop | agency_id + division^running_quarter")
C <- rbindlist(lapply(crimes, function(cr) rbindlist(lapply(demos, function(dm) rbindlist(lapply(names(variants), function(v) {
  y <- paste0(cr, "_", dm); if (!y %in% names(df)) return(NULL)
  r <- tryCatch(pv(feols(as.formula(paste(y, "~", variants[[v]])), df, cluster = ~state_id, notes = FALSE), "treat"), error = function(e) rep(NA, 3))
  data.table(crime = cr, group = dm, variant = v, b = r[1], se = r[2], p = r[3]) }))))))
C[, reported := crime %in% c("property_crime", "auto_theft", "larceny", "burglary") & variant %in% c("m0_default", "m0_division")]
C[(reported), `:=`(p_holm_reported = p.adjust(p, "holm"), p_bh_reported = p.adjust(p, "BH"))]
C[!is.na(p), `:=`(p_holm_all = p.adjust(p, "holm"), p_bh_all = p.adjust(p, "BH"))]
cat("\nC. Arrest regressions. Reported in paper:", C[(reported), .N], " Run by the code:", C[!is.na(p), .N], "\n")
cat(sprintf("  Reported: %d with p<0.05 (%d positive, %d negative); expected by chance alone: %.1f\n",
            C[(reported) & p < .05, .N], C[(reported) & p < .05 & b > 0, .N], C[(reported) & p < .05 & b < 0, .N], 0.05 * C[(reported), .N]))
cat(sprintf("  All runs: %d with p<0.05 (%d positive, %d negative); expected by chance alone: %.1f\n",
            C[p < .05, .N], C[p < .05 & b > 0, .N], C[p < .05 & b < 0, .N], 0.05 * C[!is.na(p), .N]))
cat("  Reported arrest coefficients with p < 0.05, after correction:\n")
print(C[(reported) & p < .05, .(crime, group, variant, b = round(b, 2), se = round(se, 2), p = round(p, 4),
                               holm_32 = round(p_holm_reported, 3), BH_32 = round(p_bh_reported, 3), BH_all = round(p_bh_all, 3))][order(p)])
cat(sprintf("  Survive BH (FDR 5%%) among the 32 reported: %d; among all %d: %d\n",
            C[(reported) & p_bh_reported < .05, .N], C[!is.na(p), .N], C[p_bh_all < .05, .N]))
fwrite(C, "results/mt_arrests.csv")
