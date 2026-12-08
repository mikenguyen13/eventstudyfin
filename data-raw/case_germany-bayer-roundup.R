# Data for the article "Germany event study: Bayer and the Roundup verdicts".
# Daily adjusted closes of Bayer, the other DAX members and the DAX from
# Yahoo Finance through quantmod. Free, no account. Run from the package
# root with Rscript data-raw/case_germany-bayer-roundup.R. Saves
# the file the article reads, vignettes/articles/data/germany-bayer-roundup.rds.
library(eventstudyfin)
cache <- file.path(es_cache_dir(), "germany-bayer-roundup")
dir.create(cache, showWarnings = FALSE, recursive = TRUE)
from <- as.Date("2017-06-01")
to <- as.Date("2019-07-31")

# The DAX 30 in August 2018 (Covestro joined on 19 March 2018, Wirecard
# replaced Commerzbank on 24 September 2018). Firms carry their Xetra codes
# of today: Daimler is now Mercedes-Benz Group (MBG), Deutsche Post is DHL
# Group (DHL).
dax <- data.frame(
  firm = c(
    "BAYN", "ADS", "ALV", "BAS", "BEI", "BMW", "CBK", "CON", "1COV", "MBG", "DBK", "DB1", "LHA", "DHL", "DTE",
    "EOAN", "FRE", "FME", "HEI", "HEN3", "IFX", "LIN", "MRK", "MUV2", "RWE", "SAP", "SIE", "TKA", "VOW3", "VNA"
  ),
  name = c(
    "Bayer", "Adidas", "Allianz", "BASF", "Beiersdorf", "BMW", "Commerzbank", "Continental", "Covestro",
    "Daimler", "Deutsche Bank", "Deutsche Boerse", "Lufthansa", "Deutsche Post", "Deutsche Telekom", "E.ON",
    "Fresenius", "Fresenius Medical Care", "HeidelbergCement", "Henkel", "Infineon", "Linde", "Merck KGaA",
    "Munich Re", "RWE", "SAP", "Siemens", "Thyssenkrupp", "Volkswagen", "Vonovia"
  )
)

get <- function(s) {
  f <- file.path(cache, paste0(s, ".rds"))
  if (file.exists(f)) {
    return(readRDS(f))
  }
  Sys.sleep(1)
  # Yahoo has no 2018 history for some lines (Covestro's starts in 2026)
  x <- tryCatch(quantmod::getSymbols(s, from = from, to = to + 1, auto.assign = FALSE), error = function(e) NULL)
  if (is.null(x)) {
    return(NULL)
  }
  p <- data.frame(date = as.Date(zoo::index(x)), adjusted = as.numeric(quantmod::Ad(x)))
  saveRDS(p, f)
  p
}
prices <- do.call(rbind, lapply(dax$firm, function(s) {
  p <- get(paste0(s, ".DE"))
  if (!is.null(p)) data.frame(firm = s, p)
}))
prices <- prices[!is.na(prices$adjusted), ]
dax$on_yahoo <- dax$firm %in% prices$firm
# Yahoo's ^GDAXI is the DAX performance index, which reinvests dividends
dax_index <- stats::setNames(get("^GDAXI"), c("date", "dax"))
dax_index <- dax_index[!is.na(dax_index$dax), ]

saveRDS(
  list(firms = dax, prices = prices, index = dax_index),
  "vignettes/articles/data/germany-bayer-roundup.rds",
  compress = "xz"
)
