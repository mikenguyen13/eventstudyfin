# Data for the article "South Africa event study: Nenegate, a finance
# minister fired and replaced in four days". Daily prices of large JSE
# stocks and of the FTSE/JSE All Share index come from Yahoo Finance through
# quantmod, the rand from FRED (DEXSFUS). Nothing needs an account. Run from
# the package root. Saves vignettes/articles/data/south-africa-nenegate.rds.
library(eventstudyfin)
cache <- file.path(es_cache_dir(), "nenegate")
dir.create(cache, recursive = TRUE, showWarnings = FALSE)
from <- as.Date("2014-09-01") # a year of estimation data before December 2015
to <- as.Date("2016-02-29")
jse <- es_exchange("XJSE")

# Large JSE firms of 2015 that Yahoo still carries, by their current JSE
# codes. Sectors follow the ICB classification the JSE used in 2015, whose
# Financials industry held banks, insurers, real estate and financial services.
banks <- c(
  SBK = "Standard Bank", FSR = "FirstRand", ABG = "Barclays Africa (now Absa)", NED = "Nedbank",
  CPI = "Capitec", INL = "Investec Ltd"
)
other_financials <- c(
  SLM = "Sanlam", DSY = "Discovery", MTM = "MMI Holdings (now Momentum)", SNT = "Santam",
  OUT = "Rand Merchant Insurance (now OUTsurance)", RMH = "RMB Holdings", JSE = "JSE Ltd",
  CML = "Coronation", KST = "PSG Konsult", GRT = "Growthpoint", RDF = "Redefine", RES = "Resilient",
  HYP = "Hyprop"
)
others <- c(
  NPN = "Naspers", MTN = "MTN", SOL = "Sasol", AGL = "Anglo American", GLN = "Glencore",
  BTI = "British American Tobacco", SHP = "Shoprite", BVT = "Bidvest", VOD = "Vodacom", APN = "Aspen",
  WHL = "Woolworths", TBS = "Tiger Brands", NTC = "Netcare", LHC = "Life Healthcare",
  ANG = "AngloGold Ashanti", GFI = "Gold Fields", IMP = "Impala Platinum",
  VAL = "Anglo American Platinum (now Valterra)", KIO = "Kumba Iron Ore", EXX = "Exxaro", SAP = "Sappi",
  MRP = "Mr Price", TRU = "Truworths", TFG = "Foschini", CLS = "Clicks", SPP = "Spar", PIK = "Pick n Pay",
  TKG = "Telkom", MNP = "Mondi", ARI = "African Rainbow Minerals"
)
firms <- data.frame(
  firm = names(c(banks, other_financials, others)),
  name = unname(c(banks, other_financials, others)),
  sector = rep(c("Bank", "Other financial", "Non-financial"), lengths(list(banks, other_financials, others)))
)

# Adjusted closes with volume, one request a second. Volume matters: Yahoo
# pads JSE holidays with rows that repeat a price on zero volume.
yahoo <- function(symbol) {
  path <- file.path(cache, paste0(symbol, ".rds"))
  if (!file.exists(path)) {
    Sys.sleep(1)
    x <- quantmod::getSymbols(symbol, src = "yahoo", from = from, to = to + 1, auto.assign = FALSE)
    saveRDS(data.frame(
      date = as.Date(zoo::index(x)), price = as.numeric(quantmod::Ad(x)), volume = as.numeric(quantmod::Vo(x))
    ), path)
  }
  p <- readRDS(path)
  p[!is.na(p$price), ]
}
px <- do.call(rbind, lapply(firms$firm, function(f) cbind(firm = f, yahoo(paste0(f, jse$yahoo_suffix)))))
j203 <- cbind(firm = "J203", yahoo(jse$yahoo_index))

# What a source that keeps every Yahoo row returns
raw <- es_returns_from_prices(px)
raw_j203 <- es_returns_from_prices(j203)
traded <- tapply(px$volume > 0, px$date, mean)
yahoo_days <- data.frame(date = as.Date(names(traded)), traded = as.numeric(traded))
yahoo_days$stocks <- as.numeric(tapply(raw$ret, raw$date, mean, na.rm = TRUE))
yahoo_days$j203 <- raw_j203$ret[match(yahoo_days$date, raw_j203$date)]

# The JSE calendar: days on which most stocks traded. Returns are rebuilt on
# it, so the return after a holiday runs from the last real close.
calendar <- yahoo_days$date[yahoo_days$traded > 0.5]
returns <- es_returns_from_prices(px[px$date %in% calendar, ], calendar = calendar)
returns <- returns[!is.na(returns$ret), c("firm", "date", "ret")]
market <- es_returns_from_prices(j203[j203$date %in% calendar, ], calendar = calendar)
market <- data.frame(date = market$date, market = market$ret)[!is.na(market$ret), ]

# FRED quotes rand per US dollar, es_convert_currency() wants dollars per rand
fred <- quantmod::getSymbols("DEXSFUS", src = "FRED", auto.assign = FALSE)
fx <- data.frame(date = as.Date(zoo::index(fred)), currency = "ZAR", rate = 1 / as.numeric(fred))
fx <- fx[fx$date >= from & fx$date <= to & !is.na(fx$rate), ]

rownames(returns) <- rownames(market) <- rownames(fx) <- NULL
saveRDS(
  list(firms = firms, returns = returns, market = market, fx = fx, yahoo_days = yahoo_days),
  "vignettes/articles/data/south-africa-nenegate.rds",
  compress = "xz"
)
