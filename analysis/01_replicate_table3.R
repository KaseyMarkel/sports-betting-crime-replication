suppressMessages({library(data.table); library(fixest)})
d <- readRDS(file.path("osf/data/final/panel3a.rds")); setDT(d)
# Exactly as modeling_main.Rmd
d[is_ever_treated == 0, launch_running_quarter := Inf]
d[, quarter_since_launch := running_quarter - launch_running_quarter]
df <- d[(quarter_since_launch >= -5 & quarter_since_launch <= 15) | is_ever_treated == 0]
df[, tm := mean(treat, na.rm=TRUE), by=agency_id]; df <- df[tm < 1]
saveRDS(df, "output/df_rel.rds")
cat("N cities:", uniqueN(df$agency_id), " treated:", uniqueN(df[is_ever_treated==1]$agency_id), " obs:", nrow(df), "\n")
ys <- c("cr_property_crime","cr_auto_theft","cr_larceny","cr_burglary")
m <- lapply(ys, function(y) feols(as.formula(paste(y,"~ treat | agency_id + running_quarter")), df, cluster=~state_id))
etable(m, digits=3)
