# Data for the article "Global: automakers and the 2025 US auto tariff".
# Every source is free and needs no account. Prices come from Yahoo Finance
# through es_source_yahoo() (quantmod) and tidyfinance, exchange rates and
# the Treasury bill yield from FRED through quantmod, index members from
# iShares through tidyfinance, and factors from the libraries of Kenneth
# French, Jensen, Kelly and Pedersen, and AQR. Saves
# the file the article reads, vignettes/articles/data/world.rds.
library(eventstudyfin)
cache <- es_cache_dir()
from <- as.Date("2023-06-01")
to <- as.Date("2025-06-30")
keep <- function(x) x[x$date >= from & x$date <= to, , drop = FALSE]

# Automakers by home exchange. Firms carry local codes; es_source_yahoo()
# adds each exchange's Yahoo suffix (7203 -> 7203.T).
firms <- data.frame(
  firm = c(
    "7203", "7267", "7201", "7261", "7270", "7211", "7269", "005380", "000270",
    "VOW3", "BMW", "MBG", "P911", "STLAM", "RACE", "RNO", "VOLCAR-B", "MG", "GM", "F", "TSLA",
    "1211", "0175"
  ),
  name = c(
    "Toyota", "Honda", "Nissan", "Mazda", "Subaru", "Mitsubishi Motors", "Suzuki", "Hyundai",
    "Kia", "Volkswagen", "BMW", "Mercedes-Benz", "Porsche", "Stellantis", "Ferrari", "Renault",
    "Volvo Cars", "Magna", "General Motors", "Ford", "Tesla", "BYD", "Geely"
  ),
  exchange = c(
    rep("XTKS", 7), rep("XKRX", 2), rep("XETR", 4), rep("XMIL", 2), "XPAR", "XSTO", "XTSE",
    "XNYS", "XNYS", "XNAS", "XHKG", "XHKG"
  ),
  region = c(rep("Japan", 7), rep("Korea", 2), rep("Europe", 8), rep("North America", 4), rep("China", 2))
)
firms$currency <- vapply(firms$exchange, function(x) es_exchange(x)$currency, "")
firms$event_date <- as.Date("2025-03-27")

# One Yahoo source per exchange: stock returns plus the exchange's index
got <- lapply(split(firms, firms$exchange), function(e) {
  ex <- e$exchange[1]
  x <- es_source_yahoo(exchange = ex, cache = cache)$fetch(events = e[c("firm", "event_date")])
  list(returns = x$returns, index = stats::setNames(x$market_data, c("date", ex)))
})
returns <- keep(do.call(rbind, lapply(got, `[[`, "returns")))
returns$currency <- firms$currency[match(returns$firm, firms$firm)]
indices <- keep(Reduce(function(a, b) merge(a, b, by = "date", all = TRUE), lapply(got, `[[`, "index")))
rownames(returns) <- NULL

# The same prices through another package, to check the two routes agree
tf_prices <- tidyfinance::download_data("stock_prices",
  symbols = c("7203.T", "GM"),
  start_date = "2025-01-01", end_date = "2025-03-31"
)

# Index members with Yahoo tickers (iShares fund holdings)
nikkei <- tidyfinance::download_data("constituents", index = "Nikkei 225")

# FRED quotes foreign currency per US dollar, except the euro (dollars per
# euro); es_convert_currency() wants dollars per unit of local currency.
fred <- function(id) {
  x <- quantmod::getSymbols(id, src = "FRED", auto.assign = FALSE)
  keep(data.frame(date = as.Date(zoo::index(x)), value = as.numeric(x)))
}
fx_ids <- c(JPY = "DEXJPUS", KRW = "DEXKOUS", EUR = "DEXUSEU", SEK = "DEXSDUS", CAD = "DEXCAUS", HKD = "DEXHKUS")
fx <- do.call(rbind, lapply(names(fx_ids), function(cur) {
  x <- fred(fx_ids[[cur]])
  data.frame(date = x$date, currency = cur, rate = if (cur == "EUR") x$value else 1 / x$value)
}))
dtb3 <- fred("DTB3")

# Factor libraries
# keyed as world.rds and the article name them
regions <- c(
  us = "US", developed = "Developed", europe = "Europe", japan = "Japan",
  asia_pacific_ex_japan = "Asia Pacific ex Japan", north_america = "North America"
)
french <- lapply(regions, function(r) {
  keep(es_french_factors(c("ff5_daily", "mom_daily"), region = r, cache = cache))
})
# JKP's default capped value weights tilt the market toward smaller stocks;
# value weights give the usual market portfolio
jkp_countries <- c("jpn", "kor", "deu", "ita", "fra", "swe", "can", "usa", "hkg")
jkp_markets <- keep(es_jkp_factors(c(jkp_countries, "world"), "mkt", weighting = "vw", cache = cache))
jkp_usa_capped <- keep(es_jkp_factors("usa", "mkt", cache = cache))
jkp_world <- keep(es_jkp_factors("world", c("mkt", "all_themes"), cache = cache))
aqr_global <- keep(merge(
  es_aqr_factors("bab_daily", "Global", cache = cache),
  es_aqr_factors("qmj_daily", "Global", cache = cache)[c("date", "qmj")],
  by = "date"
))
aqr_markets <- keep(es_aqr_factors("bab_daily", c("JPN", "DEU", "USA"), cache = cache))

saveRDS(
  list(
    firms = firms, returns = returns, indices = indices, tf_prices = tf_prices,
    nikkei = nikkei, fx = fx, dtb3 = dtb3, french = french,
    jkp_markets = jkp_markets, jkp_usa_capped = jkp_usa_capped, jkp_world = jkp_world, aqr_global = aqr_global,
    aqr_markets = aqr_markets
  ),
  "vignettes/articles/data/world.rds",
  compress = "xz"
)
