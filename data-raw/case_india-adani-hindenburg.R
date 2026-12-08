# Data for the article "India event study: the Hindenburg report on the
# Adani Group". Prices come from Yahoo Finance through es_source_yahoo()
# (quantmod) and need no account. Saves
# the file the article reads, vignettes/articles/data/india-adani-hindenburg.rds.
library(eventstudyfin)
cache <- es_cache_dir()
from <- as.Date("2021-12-01")
to <- as.Date("2023-03-31")
keep <- function(x) x[x$date >= from & x$date <= to, , drop = FALSE]

# The ten listed group companies of January 2023 (Adani Transmission now
# trades as Adani Energy Solutions, ADANIENSOL), two state-owned lenders
# that disclosed their exposure (LIC on 30 January, SBI on 3 February 2023)
# and twenty large NSE firms outside the group as controls
firms <- data.frame(
  firm = c(
    "ADANIENT", "ADANIPORTS", "ADANIPOWER", "ADANIENSOL", "ADANIGREEN", "ATGL", "AWL",
    "AMBUJACEM", "ACC", "NDTV", "LICI", "SBIN",
    "RELIANCE", "TCS", "HDFCBANK", "ICICIBANK", "INFY", "HINDUNILVR", "ITC", "BHARTIARTL",
    "KOTAKBANK", "LT", "BAJFINANCE", "ASIANPAINT", "AXISBANK", "MARUTI", "SUNPHARMA",
    "TITAN", "HCLTECH", "NESTLEIND", "WIPRO", "TATASTEEL"
  ),
  name = c(
    "Adani Enterprises", "Adani Ports", "Adani Power", "Adani Transmission", "Adani Green Energy",
    "Adani Total Gas", "Adani Wilmar", "Ambuja Cements", "ACC", "NDTV", "LIC", "State Bank of India",
    "Reliance Industries", "TCS", "HDFC Bank", "ICICI Bank", "Infosys", "Hindustan Unilever", "ITC",
    "Bharti Airtel", "Kotak Mahindra Bank", "Larsen & Toubro", "Bajaj Finance", "Asian Paints",
    "Axis Bank", "Maruti Suzuki", "Sun Pharma", "Titan", "HCL Technologies", "Nestle India",
    "Wipro", "Tata Steel"
  ),
  group = rep(c("Adani", "Lender", "Control"), c(10, 2, 20)),
  event_date = as.Date("2023-01-25")
)

# Keep the close, high and low with the adjusted close, for the price bands.
# Each symbol is downloaded once and cached.
ohlc <- function(symbol, from, to) {
  f <- file.path(cache, sprintf("yahoo_ohlc_%s_%s_%s.rds", symbol, from, to))
  if (!file.exists(f)) {
    x <- quantmod::getSymbols(symbol, src = "yahoo", from = from, to = to, auto.assign = FALSE)
    saveRDS(data.frame(
      date = as.Date(zoo::index(x)), close = as.numeric(quantmod::Cl(x)),
      high = as.numeric(quantmod::Hi(x)), low = as.numeric(quantmod::Lo(x)),
      adjusted = as.numeric(quantmod::Ad(x))
    ), f)
    Sys.sleep(1)
  }
  readRDS(f)
}

nse <- es_source_yahoo(exchange = "XNSE", get = ohlc)$fetch(events = firms)
returns <- keep(nse$returns)
nifty <- keep(stats::setNames(nse$market_data, c("date", "nifty")))

# Closes and day ranges of the group firms around the report, from the
# files the source cached (it asks for 420 days either side of the event)
rng <- as.Date("2023-01-25") + c(-420, 420)
bands <- do.call(rbind, lapply(firms$firm[firms$group == "Adani"], function(s) {
  p <- ohlc(paste0(s, ".NS"), rng[1], rng[2])
  p <- p[!is.na(p$close), ]
  p$prev_close <- c(NA, p$close[-nrow(p)])
  near <- p$date >= as.Date("2023-01-18") & p$date <= as.Date("2023-03-10")
  data.frame(firm = s, p[near, c("date", "close", "prev_close", "high", "low")])
}))

# The same stocks on BSE, for a check that the two venues agree
bse_firms <- firms[firms$firm %in% c("ADANIENT", "ADANIPORTS", "ADANIPOWER"), ]
bse <- es_source_yahoo(exchange = "XBOM", get = ohlc)$fetch(events = bse_firms)
bse_returns <- bse$returns[bse$returns$date >= as.Date("2022-07-01") & bse$returns$date <= to, ]

rownames(returns) <- rownames(bse_returns) <- rownames(bands) <- NULL
saveRDS(
  list(firms = firms, returns = returns, nifty = nifty, bands = bands, bse_returns = bse_returns),
  "vignettes/articles/data/india-adani-hindenburg.rds",
  compress = "xz"
)
