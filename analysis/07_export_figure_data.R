# Fast exports used only by the figures (08_figures.py): raw trends, event studies, sample map, sports cities
suppressMessages({library(data.table); library(fixest)})
ys <- c("cr_property_crime","cr_auto_theft","cr_larceny","cr_burglary")
p3a <- readRDS("osf/data/final/panel3a.rds"); setDT(p3a)
p3  <- readRDS("osf/data/final/panel3.rds");  setDT(p3)
p2  <- readRDS("osf/data/final/panel2.rds");  setDT(p2)

# 1. Raw mean rates by calendar quarter. Panel 2 (2014-2024): paper cohorts / late legalizers / never-legalized
p2[, grp := fifelse(is_ever_treated==0, "Never legalized",
            fifelse(launch_running_quarter >= 21 & launch_running_quarter <= 29, "Legalized 2019Q1-2021Q1 (paper)",
            fifelse(launch_running_quarter > 29, "Legalized 2021Q3-2024", "Other")))]
raw <- p2[grp != "Other", c(lapply(.SD, mean, na.rm=TRUE), n=.N), by=.(grp, running_quarter), .SDcols=ys]
raw[, year := 2014 + (running_quarter-1) %/% 4][, quarter := (running_quarter-1) %% 4 + 1]
fwrite(raw, "results/raw_trends_panel2.csv")

# 2. Paper's event study (panel 3a, quarters -5..15), exactly as modeling_main.Rmd
df <- readRDS("output/df_rel.rds")
es <- rbindlist(lapply(ys, function(y) { m <- feols(as.formula(paste(y,"~ i(quarter_since_launch, is_ever_treated, ref=-1) | agency_id + running_quarter")), df, cluster=~state_id)
  ct <- coeftable(m); data.table(outcome=y, k=as.numeric(sub(".*::(-?[0-9]+):.*","\\1",rownames(ct))), b=ct[,1], se=ct[,2]) }))
fwrite(es, "results/paper_eventstudy.csv")

# 3. Panel 2 quarterly event study for the paper's cohorts (-20..15), ends binned
q <- p2[is_ever_treated==0 | (launch_running_quarter >= 21 & launch_running_quarter <= 29)]
q[, k := fifelse(is_ever_treated==0, -1, pmax(pmin(running_quarter - launch_running_quarter, 15), -20))]
esq <- rbindlist(lapply(ys, function(y) { m <- feols(as.formula(paste(y,"~ i(k, is_ever_treated, ref=-1) | agency_id + running_quarter")), q, cluster=~state_id)
  ct <- coeftable(m); data.table(outcome=y, k=as.numeric(sub(".*::(-?[0-9]+):.*","\\1",rownames(ct))), b=ct[,1], se=ct[,2]) }))
fwrite(esq, "results/longpre_eventstudy_quarterly.csv")

# 4. Sample composition by state
m1 <- p3a[, .(n_main=uniqueN(agency_id), treated_main=max(is_ever_treated)), by=state]
m2 <- p3[, .(n_panel3=uniqueN(agency_id), launch=max(launch_running_quarter)), by=state]
fwrite(merge(m2, m1, by="state", all=TRUE), "results/sample_by_state.csv")

# 5. Auto theft in the six 'high sports' cities of the main sample
sp <- p3a[high_sports==1, .(agency_state, running_quarter, cr_auto_theft, is_ever_treated, launch_running_quarter)]
fwrite(sp, "results/sports_cities_auto_theft.csv")
cat("exports written\n")
