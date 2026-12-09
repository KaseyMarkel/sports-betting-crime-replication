suppressMessages({library(data.table); library(fixest)})
options(width=200); set.seed(1)
ys <- c("cr_property_crime","cr_auto_theft","cr_larceny","cr_burglary")
d3 <- readRDS(file.path("osf/data/final/panel3.rds")); setDT(d3)

## A. Out-of-sample: late legalizers (launch 2021Q3+) vs never-treated, Sun-Abraham (robust to staggering)
cat("A. LATE legalizers (AZ CT NY AR WY MA OH KY NC) AFTER launch vs never-treated\n")
L <- d3[is_ever_treated==0 | launch_running_quarter >= 15]
L[is_ever_treated==0, launch_running_quarter := 1000]
for (y in ys) {
  m <- feols(as.formula(paste(y,"~ sunab(launch_running_quarter, running_quarter) | agency_id + running_quarter")), L, cluster=~state_id)
  a <- summary(m, agg="ATT")$coeftable["ATT",]
  m2 <- feols(as.formula(paste(y,"~ treat | agency_id + running_quarter")), L, cluster=~state_id); b <- coeftable(m2)["treat",]
  cat(sprintf("  %-18s SunAb ATT %6.1f (SE %5.1f, p=%.3f) | TWFE %6.1f (SE %5.1f, p=%.3f)\n", y, a[1],a[2],a[4], b[1],b[2],b[4]))
  late_att <- rbind(get0("late_att", ifnotfound=NULL), data.table(outcome=y, est=c("Sun-Abraham","TWFE"), b=c(a[1],b[1]), se=c(a[2],b[2]), p=c(a[4],b[4])))
  ct <- coeftable(m); late_es <- rbind(get0("late_es", ifnotfound=NULL), data.table(outcome=y, k=as.numeric(sub(".*::","",rownames(ct))), b=ct[,1], se=ct[,2]))
}
fwrite(late_att, "results/late_cohort_att.csv"); fwrite(late_es, "results/late_cohort_eventstudy.csv")
cat("  Sun-Abraham event-time coefs for auto theft & property (late cohort):\n")
for (y in c("cr_property_crime","cr_auto_theft")) {
  m <- feols(as.formula(paste(y,"~ sunab(launch_running_quarter, running_quarter) | agency_id + running_quarter")), L, cluster=~state_id)
  ct <- coeftable(m); k <- as.numeric(sub(".*::","",rownames(ct))); keep <- k >= -6 & k <= 10
  cat("   ", y, ":", paste(sprintf("%d:%.0f", k[keep], ct[keep,1]), collapse="  "), "\n")
}

## B. Randomization inference: permute launch dates across the 24 states in panel3a
cat("\nB. State-level randomization inference (paper's panel 3a, 2000 permutations)\n")
d <- readRDS(file.path("osf/data/final/panel3a.rds")); setDT(d)
st <- unique(d[, .(state, L=ifelse(is_ever_treated==1, launch_running_quarter, NA))])
est <- function(dd, y) {
  dd <- copy(dd); dd[, tr := as.integer(!is.na(L))]; dd[, qsl := running_quarter - L]
  dd <- dd[tr==0 | (qsl >= -5 & qsl <= 15)]; dd[, tt := as.integer(tr==1 & qsl >= 0)]
  coef(feols(as.formula(paste(y,"~tt|agency_id+running_quarter")), dd, notes=FALSE))["tt"]
}
base <- merge(d[, !c("launch_running_quarter")], st, by="state")
for (y in c("cr_property_crime","cr_auto_theft","cr_larceny")) {
  obs <- est(base, y)
  perm <- replicate(2000, { s2 <- copy(st); s2[, L := sample(L)]; est(merge(d[, !c("launch_running_quarter")], s2, by="state"), y) })
  ri <- rbind(get0("ri", ifnotfound=NULL), data.table(outcome=y, observed=obs, perm=perm))
  cat(sprintf("  %-18s observed %6.1f  RI p (two-sided) = %.3f  [perm 95th pct |b| = %.1f]\n", y, obs, mean(abs(perm) >= abs(obs)), quantile(abs(perm), .95)))
}

fwrite(ri, "results/ri_permutations.csv")

## C. Long pre-period: panel 2 (2014-2024), paper's treated cohort, event study by year relative to launch
cat("\nC. Panel 2 (2014+) event study, paper's cohorts (launch 2019Q1-2021Q1) vs never-treated; ref = -1\n")
p2 <- readRDS(file.path("osf/data/final/panel2.rds")); setDT(p2)
p2 <- p2[is_ever_treated==0 | (launch_running_quarter >= 21 & launch_running_quarter <= 29)]
p2[is_ever_treated==0, launch_running_quarter := Inf]; p2[, qsl := running_quarter - launch_running_quarter]
p2[, ybin := fifelse(is.infinite(qsl), -1, pmax(pmin(floor(qsl/4), 3), -5))]   # years relative to launch, binned ends
p2[qsl >= -4 & qsl < 0, ybin := -1]
cat("  treated cities:", uniqueN(p2[is_ever_treated==1]$agency_id), " states:", paste(unique(p2[is_ever_treated==1]$state), collapse=" "), "\n")
for (y in ys) {
  m <- feols(as.formula(paste(y,"~ i(ybin, is_ever_treated, ref=-1) | agency_id + running_quarter")), p2, cluster=~state_id)
  ct <- coeftable(m)
  longpre <- rbind(get0("longpre", ifnotfound=NULL), data.table(outcome=y, year=as.numeric(sub(".*::(-?[0-9]+):.*","\\1",rownames(ct))), b=ct[,1], se=ct[,2]))
  cat(sprintf("  %-18s %s\n", y, paste(sprintf("yr%+d: %5.0f(%3.0f)", as.numeric(sub(".*::(-?[0-9]+):.*","\\1",rownames(ct))), ct[,1], ct[,2]), collapse="  ")))
}
fwrite(longpre, "results/longpre_eventstudy_yearly.csv")
