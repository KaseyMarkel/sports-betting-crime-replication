suppressMessages({library(data.table); library(fixest)})
df <- readRDS("output/df_rel.rds")
options(width=200)
city <- df[, .(state=state[1], tr=is_ever_treated[1], pop=round(mean(census_population)/1e3), fbipop=round(mean(fbi_population,na.rm=T)/1e3),
  prop_rate=round(mean(cr_property_crime,na.rm=T)), at_rate=round(mean(cr_auto_theft,na.rm=T)), sports=high_sports[1]), by=agency_state]
cat("Top 15 cities by mean property crime rate (per 100k per quarter):\n"); print(city[order(-prop_rate)][1:15])
cat("\nSpread: treated vs control mean pop (k):\n"); print(city[, .(n=.N, med_pop=median(pop), mean_rate=mean(prop_rate), med_rate=median(prop_rate)), by=tr])
cat("\nHigh-sports cities in sample:\n"); print(city[sports==1])
# per-city DiD contribution: post - pre mean for treated, relative to control trend
df[, post := as.integer(quarter_since_launch >= 0)]
