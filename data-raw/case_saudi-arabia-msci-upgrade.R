# Data for vignettes/articles/saudi-arabia-msci-upgrade.Rmd: Tadawul stocks
# around FTSE Russell's (28 March 2018) and MSCI's (20 June 2018) decisions
# to upgrade Saudi Arabia to emerging-market status. Every source is free
# and needs no account:
#
# * Daily prices of Tadawul stocks and the S&P 500 from Yahoo Finance
#   through es_source_yahoo() (quantmod). Yahoo keeps no history for the
#   Tadawul All Share Index (^TASI.SR), so the article builds its own index.
# * Brent crude (DCOILBRENTEU) from FRED through quantmod.
# * Each stock's foreign inclusion factor and market value from MSCI's
#   consultation on the reclassification (February 2018, p. 5), typed in
#   below: https://www-cdn.msci.com/documents/1296102/1330218/Saudi_Consultation_Feb18.pdf
#
# Run from the package root:
#   Rscript data-raw/case_saudi-arabia-msci-upgrade.R
library(eventstudyfin)
cache <- es_cache_dir()

# The 32 constituents of the MSCI Saudi Arabia Index, pro forma as of
# 9 February 2018, by Tadawul code: full and free float-adjusted market
# value (USD million) and foreign inclusion factor (FIF). Samba (1090)
# merged into National Commercial Bank in 2021 and is gone from Yahoo.
msci <- read.csv(text = "
firm,name,full_mcap,fif_mcap,fif
2330,Advanced Petrochemical,2231,1093,0.49
1120,Al Rajhi Bank,30761,15073,0.49
1810,Al Tayyar Travel,1495,733,0.49
1150,Alinma Bank,7964,3902,0.49
2280,Almarai,13538,6092,0.45
1080,Arab National Bank,7061,2471,0.35
1140,Bank Albilad,3414,1673,0.49
1050,Banque Saudi Fransi,9639,2892,0.30
8210,Bupa Arabia,1832,458,0.25
8010,Tawuniya,2605,1276,0.49
4300,Dar Al Arkan,2782,1363,0.49
4220,Emaar Economic City,3021,1480,0.49
7020,Etihad Etisalat,3234,1585,0.49
4190,Jarir Marketing,3959,1940,0.49
1180,National Commercial Bank,30910,12364,0.40
2060,National Industrialization,2882,1412,0.49
2380,Rabigh Refining,5085,1271,0.25
1010,Riyad Bank,10831,4333,0.40
6004,Saudi Airlines Catering,1755,790,0.45
2020,Saudi Arabian Fertilizer,7358,3311,0.45
1211,Saudi Arabian Mining,15871,5555,0.35
2010,SABIC,83276,20819,0.25
1060,Saudi British Bank,11599,1740,0.15
3030,Saudi Cement,2046,1003,0.49
5110,Saudi Electricity,22332,4466,0.20
2250,Saudi Industrial Investment,2511,1231,0.49
2350,Saudi Kayan,4800,2352,0.49
7010,Saudi Telecom,38798,7760,0.20
2050,Savola,5372,2632,0.49
3050,Southern Province Cement,1858,836,0.45
2290,Yanbu National Petrochemical,9524,3810,0.40
", colClasses = c(firm = "character"))
# Large and mid-sized Tadawul stocks that are not in the list
others <- data.frame(
  firm = c(
    "1020", "1030", "2310", "4030", "4002", "4004", "4001", "2070", "3020", "3040",
    "3060", "3010", "4250", "4031", "6002", "2270", "4003", "4240"
  ),
  name = c(
    "Bank AlJazira", "Saudi Investment Bank", "Sahara International Petrochemical (SIPCHEM)",
    "National Shipping (Bahri)", "Mouwasat Medical", "Dallah Healthcare", "Abdullah Al Othaim Markets",
    "Saudi Pharmaceutical (SPIMACO)", "Yamama Cement", "Qassim Cement", "Yanbu Cement", "Arabian Cement",
    "Jabal Omar Development", "Saudi Ground Services", "Herfy Food Services", "SADAFCO",
    "United Electronics (eXtra)", "Fawaz Abdulaziz Alhokair"
  )
)
firms <- rbind(
  cbind(msci, msci = TRUE),
  data.frame(others, full_mcap = NA, fif_mcap = NA, fif = 0, msci = FALSE)
)

# Prices of every stock over both events' windows, and the S&P 500 as the
# source's market. The Yahoo suffix .SR comes from the exchange profile.
ev <- data.frame(firm = firms$firm, event_date = as.Date("2018-03-29"))
ev <- rbind(ev, transform(ev, event_date = as.Date("2018-06-21")))
gently <- function(symbol, from, to) {
  Sys.sleep(1) # one request a second keeps Yahoo from throttling
  p <- quantmod::getSymbols(symbol, src = "yahoo", from = from, to = to, auto.assign = FALSE)
  data.frame(date = as.Date(zoo::index(p)), adjusted = as.numeric(quantmod::Ad(p)))
}
got <- es_source_yahoo(market = "^GSPC", exchange = "XSAU", get = gently, cache = cache)$fetch(events = ev)
window <- function(x) x[x$date >= as.Date("2017-01-01") & x$date <= as.Date("2018-08-31"), ]
returns <- window(got$returns)
spx <- window(stats::setNames(got$market_data, c("date", "spx")))
rownames(returns) <- NULL

# Brent: FRED leaves holidays empty, so returns span them
brent <- quantmod::getSymbols("DCOILBRENTEU", src = "FRED", auto.assign = FALSE)
brent <- stats::na.omit(data.frame(date = as.Date(zoo::index(brent)), price = as.numeric(brent)))
brent <- window(data.frame(date = brent$date[-1], brent = diff(brent$price) / brent$price[-nrow(brent)]))

# SABIC's raw Yahoo rows around the 2013 change of the trading week,
# empty rows included, for the calendar check
sabic <- quantmod::getSymbols("2010.SR", src = "yahoo", from = "2011-01-01", to = "2014-12-31", auto.assign = FALSE)
sabic <- data.frame(date = as.Date(zoo::index(sabic)), close = as.numeric(quantmod::Cl(sabic)))

saveRDS(
  list(firms = firms, returns = returns, spx = spx, brent = brent, sabic = sabic),
  "vignettes/articles/data/saudi-arabia-msci-upgrade.rds",
  compress = "xz"
)
