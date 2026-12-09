suppressMessages({library(data.table); library(fixest)})
options(width=200); set.seed(2)
ys <- c("cr_property_crime","cr_auto_theft","cr_larceny","cr_burglary")
p2 <- readRDS(file.path("osf/data/final/panel2.rds")); setDT(p2)
p2 <- p2[is_ever_treated==0 | (launch_running_quarter >= 21 & launch_running_quarter <= 29)]
p2[, qsl := ifelse(is_ever_treated==1, running_quarter - launch_running_quarter, -Inf)]
p2 <- p2[qsl <= 15]                                   # same +15 quarter horizon as paper
p2[, D := as.integer(qsl >= 0)]; p2[, t := running_quarter]
# Imputation estimator (Borusyak-Jaravel-Spiess): fit on untreated obs only, predict treated-post counterfactual
imp <- function(dd, y, trend) {
  u <- dd[D==0 & !is.na(get(y))]
  f <- switch(trend,
    none  = paste(y, "~ 1 | agency_id + running_quarter"),
    group = paste(y, "~ is_ever_treated:t | agency_id + running_quarter"),
    city  = paste(y, "~ 1 | agency_id[t] + running_quarter"))
  m <- feols(as.formula(f), u, notes=FALSE)
  tp <- dd[D==1 & !is.na(get(y))]; tp[, yhat := predict(m, newdata=tp)]
  tp[, mean(get(y) - yhat, na.rm=TRUE)]
}
boot <- function(y, trend, B=300) {
  sts <- unique(p2$state); trs <- unique(p2[is_ever_treated==1]$state); cts <- setdiff(sts, trs)
  replicate(B, { s <- c(sample(trs, replace=TRUE), sample(cts, replace=TRUE))
    bb <- rbindlist(lapply(seq_along(s), function(i) { x <- p2[state==s[i]]; x[, agency_id := paste0(agency_id,"_",i)]; x }))
    tryCatch(imp(bb, y, trend), error=function(e) NA) })
}
cat("Panel 2 (2014-2024), paper's cohorts, horizon 0..+15 quarters. ATT per 100k per quarter [state-block bootstrap SE]\n")
cat(sprintf("%-18s %-26s %-26s %-26s\n","", "no trend (=parallel trends)", "treated-group linear trend", "city-specific linear trends"))
for (y in ys) {
  out <- sapply(c("none","group","city"), function(tr) { e <- imp(p2, y, tr); b <- boot(y, tr)
    tadj <<- rbind(get0("tadj", ifnotfound=NULL), data.table(outcome=y, trend=tr, b=e, se=sd(b, na.rm=TRUE)))
    sprintf("%6.1f [SE %5.1f]", e, sd(b, na.rm=TRUE)) })
  cat(sprintf("%-18s %-26s %-26s %-26s\n", y, out[1], out[2], out[3]))
}
fwrite(tadj, "results/trend_adjusted.csv")
# Per-quarter gap between observed and imputed counterfactual (point estimates), for the figure
imp_path <- function(y, trend) {
  u <- p2[D==0 & !is.na(get(y))]
  f <- switch(trend, none = paste(y, "~ 1 | agency_id + running_quarter"), group = paste(y, "~ is_ever_treated:t | agency_id + running_quarter"))
  m <- feols(as.formula(f), u, notes=FALSE)
  tp <- p2[is_ever_treated==1 & !is.na(get(y))]; tp[, yhat := predict(m, newdata=tp)]
  tp[, .(gap = mean(get(y) - yhat, na.rm=TRUE)), by=qsl][, `:=`(outcome=y, trend=trend)]
}
fwrite(rbindlist(lapply(ys, function(y) rbind(imp_path(y,"none"), imp_path(y,"group")))), "results/trend_adjusted_path.csv")
