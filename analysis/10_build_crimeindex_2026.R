# Build a city-quarter panel (2018Q1-2026Q3) from the latest Crime Index release (crime_202609, downloaded Dec 2026)
# Input : data_ext/crimeindex/crime_202609.csv
#         (https://crimeindex-data.s3.us-east-1.amazonaws.com/downloads/archive/crime_202609_1794938977.csv)
# Output: output/ci2026_panel.rds, results/ci2026_build.txt (via run_all), results/ci2026_consistency.csv
suppressMessages({library(data.table)})
options(width = 200)

raw <- fread("data_ext/crimeindex/crime_202609.csv")
d <- raw[agencies == 1 & grepl("^[A-Z]{2}", id)]  # single agencies; lowercase ids are state/national aggregates
d[, st := substr(id, 1, 2)]
d[st == "NB", st := "NE"]                     # FBI ORI prefix for Nebraska
cat("Single agencies in file:", uniqueN(d$id), " months:", min(d$year * 100 + d$month), "-", max(d$year * 100 + d$month), "\n")
cat("Check property_total == burglary+theft+motor where all present:",
    d[!is.na(property_total) & !is.na(motor_total) & !is.na(theft_total) & !is.na(burglary_total),
      mean(property_total == burglary_total + theft_total + motor_total)], "\n")

d <- d[year >= 2018]
d[, reported := !is.na(motor_total) & !is.na(theft_total) & !is.na(burglary_total)]

# Completeness rule (authors): >= 9 reported months in every calendar year 2018-2025; all 9 months in 2026 (Jan-Sep)
comp <- d[, .(n_rep = sum(reported)), by = .(id, year)]
comp[, ok := fifelse(year <= 2025, n_rep >= 9, n_rep >= 9)]  # 2026 has 9 months in the file, so >= 9 means all
keep <- comp[, .(ok = all(ok) & .N == 9L), by = id][ok == TRUE, id]
cat("Agencies passing completeness (2018-2025 >=9 months/yr, 2026 all 9):", length(keep), "of", uniqueN(d$id), "\n")
# Looser version kept for reference: 2018-2025 rule only
keep_loose <- comp[year <= 2025, .(ok = all(n_rep >= 9) & .N == 8L), by = id][ok == TRUE, id]
cat("Agencies passing 2018-2025 rule only:", length(keep_loose), "\n")
# For analyses that stop at 2024 (the paper's window): rule applied to 2018-2024 only
keep_2024 <- comp[year <= 2024, .(ok = all(n_rep >= 9) & .N == 7L), by = id][ok == TRUE, id]
cat("Agencies passing 2018-2024 rule (for through-2024 analyses):", length(keep_2024), "\n")

# Quarterly aggregation, authors' convention: quarter is NA if any month is NA
d[, quarter := (month - 1L) %/% 3L + 1L]
q <- d[, .(property_crime = if (anyNA(property_total)) NA_real_ else as.numeric(sum(property_total)),
           auto_theft     = if (anyNA(motor_total)) NA_real_ else as.numeric(sum(motor_total)),
           larceny        = if (anyNA(theft_total)) NA_real_ else as.numeric(sum(theft_total)),
           burglary       = if (anyNA(burglary_total)) NA_real_ else as.numeric(sum(burglary_total)),
           violent_crime  = if (anyNA(violent_total)) NA_real_ else as.numeric(sum(violent_total)),
           population     = mean(as.numeric(population)), nmonths = .N),
       by = .(id, st, year, quarter)]
q <- q[nmonths == 3]
q[, running_quarter := (year - 2018L) * 4L + quarter]
for (v in c("property_crime", "auto_theft", "larceny", "burglary", "violent_crime")) q[, (paste0("cr_", v)) := get(v) / population * 1e5]

# Online launch months: paper Appendix A, plus Missouri. NH: Appendix A says Jan 2020, but the authors' panel codes
# 2019Q4 (DraftKings launched 30 Dec 2019); we follow the panel so the replication matches. (online launch 1 Dec 2025, Missouri Gaming Commission)
launch <- fread(text = "
st,launch
NJ,2018-08
WV,2019-01
PA,2019-06
IA,2019-08
RI,2019-09
OR,2019-10
IN,2019-10
NH,2019-12
DC,2020-06
IL,2020-06
CO,2020-05
TN,2020-11
MI,2021-01
VA,2021-01
WY,2021-09
AZ,2021-09
CT,2021-10
NY,2022-01
LA,2022-02
AR,2022-03
KS,2022-09
MD,2022-11
OH,2023-01
MA,2023-03
KY,2023-10
FL,2023-12
ME,2023-11
DE,2024-01
VT,2024-01
NC,2024-03
MO,2025-12")
launch[, `:=`(ly = as.integer(substr(launch, 1, 4)), lm = as.integer(substr(launch, 6, 7)))]
launch[, launch_running_quarter := (ly - 2018L) * 4L + (lm - 1L) %/% 3L + 1L]
# Never-treated (no online launch by 2026Q3): the paper's control states. Retail-only / on-premise states
# (MS, NM, MT, SD, WA, WI, ND, NE) are coded as never-treated, as in the paper. Nevada (sports betting long before
# 2018, i.e. always treated, and absent from the paper) is dropped.
q <- merge(q, launch[, .(st, launch_running_quarter)], by = "st", all.x = TRUE)
q <- q[st != "NV"]
q[, is_ever_treated := as.integer(!is.na(launch_running_quarter))]
q[, treat := as.integer(is_ever_treated == 1L & running_quarter >= launch_running_quarter)]
q[, state_id := .GRP, by = st]
q[, agency_id := .GRP, by = id]
q[, complete := id %in% keep][, complete_loose := id %in% keep_loose][, complete_2024 := id %in% keep_2024]

# Link to authors' agencies
p3a <- readRDS("osf/data/final/panel3a.rds"); setDT(p3a)
p3a[, id := paste0(ori, "00")]
q[, in_panel3a := id %in% unique(p3a$id)]
cat("Authors' panel3a agencies found in new file:", sum(unique(p3a$id) %in% q$id), "of", uniqueN(p3a$id),
    "; of those passing new completeness rule:", sum(unique(p3a$id) %in% keep), "\n")

# Launch-quarter consistency with the authors' panel (their running_quarter also starts at 2018Q1 = 1)
chk <- merge(unique(p3a[is_ever_treated == 1, .(st = state, paper_lrq = launch_running_quarter)]),
             launch[, .(st, launch_running_quarter)], by = "st")
cat("Launch quarters disagreeing with the authors' panel:", chk[paper_lrq != launch_running_quarter, .N], "\n")
if (chk[paper_lrq != launch_running_quarter, .N]) print(chk[paper_lrq != launch_running_quarter])

# Consistency check, 2018-2024 quarterly, authors' panel3a vs new release
m <- merge(p3a[, .(id, running_quarter, a_prop = property_crime, a_auto = auto_theft, a_larc = larceny, a_burg = burglary,
                   a_cr_prop = cr_property_crime, a_cr_auto = cr_auto_theft, a_pop = census_population)],
           q[, .(id, running_quarter, property_crime, auto_theft, larceny, burglary, cr_property_crime, cr_auto_theft, population)],
           by = c("id", "running_quarter"))
cons <- rbindlist(list(
  m[, .(measure = "property count", n = sum(!is.na(a_prop) & !is.na(property_crime)), cor = cor(a_prop, property_crime, use = "complete.obs"),
        median_abs_diff = median(abs(a_prop - property_crime), na.rm = TRUE), median_abs_pct = median(abs(a_prop - property_crime) / a_prop, na.rm = TRUE))],
  m[, .(measure = "auto theft count", n = sum(!is.na(a_auto) & !is.na(auto_theft)), cor = cor(a_auto, auto_theft, use = "complete.obs"),
        median_abs_diff = median(abs(a_auto - auto_theft), na.rm = TRUE), median_abs_pct = median(abs(a_auto - auto_theft) / pmax(a_auto, 1), na.rm = TRUE))],
  m[, .(measure = "larceny count", n = sum(!is.na(a_larc) & !is.na(larceny)), cor = cor(a_larc, larceny, use = "complete.obs"),
        median_abs_diff = median(abs(a_larc - larceny), na.rm = TRUE), median_abs_pct = median(abs(a_larc - larceny) / pmax(a_larc, 1), na.rm = TRUE))],
  m[, .(measure = "burglary count", n = sum(!is.na(a_burg) & !is.na(burglary)), cor = cor(a_burg, burglary, use = "complete.obs"),
        median_abs_diff = median(abs(a_burg - burglary), na.rm = TRUE), median_abs_pct = median(abs(a_burg - burglary) / pmax(a_burg, 1), na.rm = TRUE))],
  m[, .(measure = "property rate (their census pop vs file pop)", n = sum(!is.na(a_cr_prop) & !is.na(cr_property_crime)),
        cor = cor(a_cr_prop, cr_property_crime, use = "complete.obs"),
        median_abs_diff = median(abs(a_cr_prop - cr_property_crime), na.rm = TRUE), median_abs_pct = median(abs(a_cr_prop - cr_property_crime) / a_cr_prop, na.rm = TRUE))],
  m[, .(measure = "population (census vs file)", n = sum(!is.na(a_pop)), cor = cor(a_pop, population, use = "complete.obs"),
        median_abs_diff = median(abs(a_pop - population), na.rm = TRUE), median_abs_pct = median(abs(a_pop - population) / a_pop, na.rm = TRUE))]))
cat("\nConsistency with authors' panel3a, 2018-2024 quarters:\n"); print(cons[, lapply(.SD, function(x) if (is.numeric(x)) signif(x, 3) else x)])
fwrite(cons, "results/ci2026_consistency.csv")
big <- m[!is.na(a_prop) & !is.na(property_crime), .(med_pct = median(abs(a_prop - property_crime) / a_prop), n = .N), by = id][med_pct > 0.10][order(-med_pct)]
cat("Agencies whose quarterly property counts differ from the authors' by >10% (median over quarters):", nrow(big), "\n")
if (nrow(big)) print(head(big, 15))
fwrite(big, "results/ci2026_consistency_big_gaps.csv")

saveRDS(q, "output/ci2026_panel.rds")
cat("\nPanel saved:", nrow(q), "agency-quarters,", uniqueN(q$id), "agencies,", uniqueN(q$st), "states. Complete agencies:",
    uniqueN(q[complete == TRUE]$id), "\n")
print(q[complete == TRUE, .(agencies = uniqueN(id)), by = .(group = fifelse(is_ever_treated == 0, "never treated",
      fifelse(launch_running_quarter < 5, "launched 2018", fifelse(launch_running_quarter <= 13, "2019Q1-2021Q1 (paper cohort)",
      fifelse(launch_running_quarter < 32, "2021Q3-2024", "Missouri 2025Q4")))))])
