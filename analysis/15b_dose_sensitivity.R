# Sensitivity of the cross-state dose-response (results/dose_by_state.csv) to outliers, region and income
suppressMessages(library(data.table))
S <- fread("results/dose_by_state.csv")
S[, northeast := state %in% c("NY", "MA", "CT", "RI", "NH", "PA", "NJ", "VT", "ME")]
p3 <- readRDS("osf/data/final/panel3.rds"); setDT(p3)
S <- merge(S, p3[, .(inc = mean(median_hh_income, na.rm = TRUE) / 1000), by = state], by = "state", all.x = TRUE)
f <- function(m) { ct <- summary(m)$coefficients[2, ]; sprintf("%6.1f (%5.1f, p=%.3f)", ct[1], ct[2], ct[4]) }
out <- list()
for (o in c("property", "auto", "larceny", "burglary")) {
  x <- S[outcome == o]
  r <- c(all = f(lm(b ~ I(hpa / 100), x)), drop_MD = f(lm(b ~ I(hpa / 100), x[state != "MD"])),
         drop_MD_NY_MA = f(lm(b ~ I(hpa / 100), x[!state %in% c("MD", "NY", "MA")])),
         plus_northeast = f(lm(b ~ I(hpa / 100) + northeast, x)), plus_city_income = f(lm(b ~ I(hpa / 100) + inc, x[!is.na(inc)])))
  cat(sprintf("%-9s %s\n", o, paste(names(r), r, sep = ": ", collapse = " | ")))
  out[[o]] <- data.table(outcome = o, spec = names(r), est = r)
}
fwrite(rbindlist(out), "results/dose_sensitivity.csv")
cat("cor(handle per adult, mean city income in sample) =", round(S[outcome == "auto" & !is.na(inc), cor(hpa, inc)], 2), "\n")
