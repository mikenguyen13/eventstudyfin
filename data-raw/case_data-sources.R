# Data for the article "Free stock market data for event studies, country by
# country". Event dates come from SEC EDGAR through es_edgar_filings() and
# prices from Yahoo Finance through es_source_yahoo(), both free. Polish
# stocks are priced against WIG20 levels from GPW Benchmark, the exchange's
# index provider, since Yahoo has no Warsaw index. Set EDGAR_USER_AGENT to
# your name and email first. Saves vignettes/articles/data/data-sources.rds.
library(eventstudyfin)
cache <- es_cache_dir()

# Earnings releases (Form 8-K Item 2.02) of ten large U.S. firms, 2023 to 2025.
# The XOM ticker passed to a new holding company (CIK 2115436) in 2026, so
# Exxon Mobil's earlier filings are found under its old CIK, 34088
us_firms <- c("AAPL", "MSFT", "NVDA", "AMZN", "GOOGL", "META", "JPM", "34088", "JNJ", "WMT")
edgar <- es_edgar_filings(us_firms, items = "2.02", from = as.Date("2023-01-01"), to = as.Date("2025-12-31"))
edgar$firm[edgar$firm == "34088"] <- "XOM"
edgar <- edgar[!duplicated(edgar[c("firm", "event_date")]), ]
us <- es_source_yahoo(cache = cache)$fetch(events = edgar[c("firm", "event_date")])

# The Polish election of Sunday 15 October 2023, first priced on the 16th
wig20 <- function(from, to) {
  req <- sprintf('[{"isin":"PL9999999987","mode":"RANGE","from":"%s","to":"%s"}]', from, to)
  x <- jsonlite::fromJSON(paste0("https://gpwbenchmark.pl/chart-json.php?req=", utils::URLencode(req, reserved = TRUE)))
  x <- x$data[[1]]
  data.frame(date = as.Date(.POSIXct(x$t, tz = "Europe/Warsaw"), tz = "Europe/Warsaw"), close = x$c)
}
pl_firms <- data.frame(
  firm = c("PKO", "PEO", "ING", "MBK", "PZU", "PKN", "PGE", "KGH", "LPP", "CDR", "ALE", "DNP"),
  name = c(
    "PKO Bank Polski", "Bank Pekao", "ING Bank Slaski", "mBank", "PZU", "Orlen", "PGE", "KGHM",
    "LPP", "CD Projekt", "Allegro", "Dino Polska"
  ),
  sector = c(rep("Banks", 4), "Insurance", rep("Energy and mining", 3), rep("Consumer and tech", 4))
)
pl_events <- data.frame(pl_firms, event_date = as.Date("2023-10-16"))
pl <- es_source_yahoo(exchange = "XWAR", market = wig20, cache = cache)$fetch(events = pl_events)

saveRDS(
  list(
    edgar = edgar, us_returns = us$returns, us_market = us$market_data,
    pl_events = pl_events, pl_returns = pl$returns, pl_market = pl$market_data
  ),
  "vignettes/articles/data/data-sources.rds",
  compress = "xz"
)
