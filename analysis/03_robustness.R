suppressMessages({library(data.table); library(fixest)})
options(width=200)
df <- readRDS("output/df_rel.rds")
df[, pop := census_population]
df[state=="HI", pop := fbi_population]   # fix Honolulu denominator
ys <- c(property="property_crime", auto="auto_theft", larceny="larceny", burglary="burglary")
specs <- NULL
row <- function(lab, f) { r <- sapply(names(ys), function(k) { m <- f(ys[[k]]); ct <- coeftable(m)["treat",]; specs <<- rbind(specs, data.table(spec=lab, outcome=k, b=ct[1], se=ct[2], p=ct[4])); sprintf("%7.2f (%5.2f)%s", ct[1], ct[2], ifelse(ct[4]<.01,"***",ifelse(ct[4]<.05,"** ",ifelse(ct[4]<.1,"*  ","   ")))) }); cat(sprintf("%-48s", lab), paste(r, collapse="  "), "\n") }
cat(sprintf("%-48s", "Spec"), paste(sprintf("%-17s", names(ys)), collapse="  "), "\n")
row("1 Paper baseline (rate, TWFE)", function(y) feols(as.formula(paste0("cr_",y,"~treat|agency_id+running_quarter")), df, cluster=~state_id))
row("2 + unemployment", function(y) feols(as.formula(paste0("cr_",y,"~treat+unemployment_rate|agency_id+running_quarter")), df, cluster=~state_id))
row("3 Census division x quarter FE", function(y) feols(as.formula(paste0("cr_",y,"~treat|agency_id+division^running_quarter")), df, cluster=~state_id))
row("4 Population-weighted", function(y) feols(as.formula(paste0("cr_",y,"~treat|agency_id+running_quarter")), df, weights=~pop, cluster=~state_id))
row("5 Poisson counts, pop offset (coef=log pts)", function(y) fepois(as.formula(paste0(y,"~treat+offset(log(pop))|agency_id+running_quarter")), df, cluster=~state_id))
row("6 Poisson + division x quarter FE", function(y) fepois(as.formula(paste0(y,"~treat+offset(log(pop))|agency_id+division^running_quarter")), df, cluster=~state_id))
row("7 log(rate+1)", function(y) feols(as.formula(paste0("log(cr_",y,"+1)~treat|agency_id+running_quarter")), df, cluster=~state_id))
row("8 Drop Colorado", function(y) feols(as.formula(paste0("cr_",y,"~treat|agency_id+running_quarter")), df[state!="CO"], cluster=~state_id))
row("9 Drop Texas (half the controls)", function(y) feols(as.formula(paste0("cr_",y,"~treat|agency_id+running_quarter")), df[state!="TX"], cluster=~state_id))
row("10 Drop CO, division x quarter FE", function(y) feols(as.formula(paste0("cr_",y,"~treat|agency_id+division^running_quarter")), df[state!="CO"], cluster=~state_id))

fwrite(specs, "results/robustness_specs.csv")
loso <- NULL
cat("\nLeave-one-state-out (auto theft & property, paper spec):\n")
for (s in sort(unique(df$state))) {
  a <- coeftable(feols(cr_auto_theft~treat|agency_id+running_quarter, df[state!=s], cluster=~state_id))["treat",]
  p <- coeftable(feols(cr_property_crime~treat|agency_id+running_quarter, df[state!=s], cluster=~state_id))["treat",]
  loso <- rbind(loso, data.table(state=s, treated=df[state==s]$is_ever_treated[1], n=uniqueN(df[state==s]$agency_id), property=p[1], property_p=p[4], auto=a[1], auto_p=a[4]))
  cat(sprintf("  drop %-3s (tr=%d, n=%3d)  property %6.1f (p=%.3f)   auto %6.1f (p=%.3f)\n", s, df[state==s]$is_ever_treated[1], uniqueN(df[state==s]$agency_id), p[1],p[4],a[1],a[4]))
}
fwrite(loso, "results/leave_one_state_out.csv")
