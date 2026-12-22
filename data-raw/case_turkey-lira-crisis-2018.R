# Data for vignettes/articles/turkey-lira-crisis-2018.Rmd: Borsa Istanbul
# stocks around Friday 10 August 2018, when the lira fell and the US doubled
# its tariffs on Turkish steel and aluminium. Every source is free and needs
# no account:
#
# * Daily prices of 25 BIST stocks and the BIST 100 index from Yahoo
#   Finance through es_source_yahoo() (quantmod).
# * Two daily dollar-lira rates, since FRED has none: Yahoo's TRY=X through
#   quantmod, and the indicative rates the Central Bank of the Republic of
#   Turkey (CBRT) announces at 15:30 Istanbul time, one XML file per day at
#   https://www.tcmb.gov.tr/kurlar/YYYYMM/DDMMYYYY.xml
#
# Run from the package root:
#   Rscript data-raw/case_turkey-lira-crisis-2018.R
library(eventstudyfin)
cache <- es_cache_dir()
from <- as.Date("2017-06-01")
to <- as.Date("2018-09-30")
keep <- function(x) x[x$date >= from & x$date <= to, , drop = FALSE]

# Three groups by where the money comes from: banks, exporters that sell
# abroad or at dollar prices (cars, white goods, airlines, refining, steel,
# glass), and domestic firms that sell in Turkey in lira (retail, telecoms,
# real estate, car distribution, food)
firms <- data.frame(
  firm = c(
    "AKBNK", "GARAN", "ISCTR", "YKBNK", "HALKB", "VAKBN", "TSKB",
    "FROTO", "TOASO", "ARCLK", "VESTL", "THYAO", "PGSUS", "TUPRS", "EREGL", "KRDMD", "SISE",
    "BIMAS", "MGROS", "TTKOM", "TCELL", "EKGYO", "DOAS", "ULKER", "TTRAK"
  ),
  name = c(
    "Akbank", "Garanti BBVA", "Is Bankasi", "Yapi Kredi", "Halkbank", "VakifBank", "TSKB",
    "Ford Otosan", "Tofas", "Arcelik", "Vestel Elektronik", "Turkish Airlines", "Pegasus", "Tupras",
    "Eregli Demir Celik", "Kardemir", "Sisecam",
    "BIM", "Migros", "Turk Telekom", "Turkcell", "Emlak Konut", "Dogus Otomotiv", "Ulker", "Turk Traktor"
  ),
  group = rep(c("Bank", "Exporter", "Domestic"), c(7, 10, 8))
)

gently <- function(symbol, from, to) {
  Sys.sleep(1) # one request a second keeps Yahoo from throttling
  p <- quantmod::getSymbols(symbol, src = "yahoo", from = from, to = to, auto.assign = FALSE)
  data.frame(date = as.Date(zoo::index(p)), adjusted = as.numeric(quantmod::Ad(p)))
}
ev <- data.frame(firm = firms$firm, event_date = as.Date("2018-08-10"))
got <- es_source_yahoo(exchange = "XIST", get = gently, cache = cache)$fetch(events = ev)
returns <- keep(got$returns)
bist100 <- keep(stats::setNames(got$market_data, c("date", "bist100")))
rownames(returns) <- NULL

# Yahoo quotes lira per dollar. The open and high are kept to show when
# each daily bar was quoted.
y <- quantmod::getSymbols("TRY=X", src = "yahoo", from = from, to = to, auto.assign = FALSE)
yahoo_fx <- stats::na.omit(data.frame(
  date = as.Date(zoo::index(y)), open = as.numeric(quantmod::Op(y)),
  high = as.numeric(quantmod::Hi(y)), usdtry = as.numeric(quantmod::Cl(y))
))

# CBRT: one file per business day, none on weekends and holidays. The
# dollar's buying and selling rates are averaged.
cbrt_day <- function(d) {
  f <- file.path(cache, "cbrt", format(d, "%Y%m%d.xml"))
  if (!file.exists(f)) {
    dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE)
    url <- sprintf("https://www.tcmb.gov.tr/kurlar/%s/%s.xml", format(d, "%Y%m"), format(d, "%d%m%Y"))
    # the server sometimes stalls, so a failure other than 404 is retried
    for (i in 1:3) {
      Sys.sleep(0.5 + 5 * (i > 1))
      got <- tryCatch(utils::download.file(url, f, quiet = TRUE), error = conditionMessage, warning = conditionMessage)
      if (identical(got, 0L) || grepl("404", got)) break
    }
    if (!identical(got, 0L)) {
      unlink(f)
      if (!grepl("404", got)) stop("CBRT download failed for ", d, ": ", got)
      writeLines("", f) # no rates that day (holiday)
    }
  }
  x <- paste(readLines(f, warn = FALSE, encoding = "UTF-8"), collapse = "")
  usd <- regmatches(x, regexpr('Kod="USD".*?</Currency>', x, perl = TRUE))
  rate <- function(tag) as.numeric(sub(sprintf(".*<%s>([0-9.]+)</%s>.*", tag, tag), "\\1", usd))
  if (!length(usd)) NULL else data.frame(date = d, usdtry = (rate("ForexBuying") + rate("ForexSelling")) / 2)
}
days <- seq(from, to, by = "day")
cbrt_fx <- do.call(rbind, lapply(days[as.POSIXlt(days)$wday %in% 1:5], cbrt_day))

saveRDS(
  list(
    firms = firms, returns = returns, bist100 = bist100, yahoo_fx = yahoo_fx, cbrt_fx = cbrt_fx
  ),
  "vignettes/articles/data/turkey-lira-crisis-2018.rds",
  compress = "xz"
)
