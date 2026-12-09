suppressMessages({library(data.table); library(fixest)})
options(width=200)
d <- readRDS(file.path("osf/data/final/panel3.rds")); setDT(d)
# Late legalizers (launch >= 2021Q3, rq>=15), observed ONLY before their real launch
late <- d[is_ever_treated==1 & launch_running_quarter >= 15 & running_quarter < launch_running_quarter]
never <- d[is_ever_treated==0]
cat("Late states used as placebo:", paste(unique(late$state), collapse=" "), " cities:", uniqueN(late$agency_id), "\n")
for (fake in c(10, 13)) {
  p <- rbind(late, never)
  p[, ptreat := as.integer(is_ever_treated==1 & running_quarter >= fake)]
  p <- p[running_quarter <= fake + 15 & running_quarter >= fake - 5 | is_ever_treated==0]
  cat(sprintf("\nPLACEBO: fake launch at rq %d (%s), pre-launch data only\n", fake, c("10"="2020Q2","13"="2021Q1")[as.character(fake)]))
  for (y in c("cr_property_crime","cr_auto_theft","cr_larceny","cr_burglary")) {
    ct <- coeftable(feols(as.formula(paste(y,"~ptreat|agency_id+running_quarter")), p, cluster=~state_id))["ptreat",]
    cat(sprintf("  %-18s %7.1f (SE %5.1f, p=%.3f)\n", y, ct[1], ct[2], ct[4]))
    plc <- rbind(get0("plc", ifnotfound=NULL), data.table(test=paste0("fake launch rq", fake), outcome=y, b=ct[1], se=ct[2], p=ct[4]))
  }
}
# Same thing but comparing the paper's treated states to the late states directly (both 'legalizing' states)
cat("\nPaper's treated cohort vs LATE legalizers (not-yet-treated as control), main window:\n")
early <- d[is_ever_treated==1 & launch_running_quarter >= 5 & launch_running_quarter <= 13]
early[, qsl := running_quarter - launch_running_quarter]; early <- early[qsl >= -5 & qsl <= 15]
lc <- copy(late); lc[, treat := 0L]
p <- rbind(early, lc, fill=TRUE)
for (y in c("cr_property_crime","cr_auto_theft","cr_larceny","cr_burglary")) {
  ct <- coeftable(feols(as.formula(paste(y,"~treat|agency_id+running_quarter")), p, cluster=~state_id))["treat",]
  plc <- rbind(plc, data.table(test="paper cohort vs late legalizers", outcome=y, b=ct[1], se=ct[2], p=ct[4]))
  cat(sprintf("  %-18s %7.1f (SE %5.1f, p=%.3f)\n", y, ct[1], ct[2], ct[4]))
}
fwrite(plc, "results/placebo.csv")
