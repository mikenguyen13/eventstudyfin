# Data for vignettes/articles/fomc-industries.Rmd: FOMC announcements with
# their monetary policy surprises, the US stock market and industry
# portfolios. Every source is free and needs no account:
#
# * Monetary policy surprises of Bauer and Swanson (2023), updated to
#   December 2023 by the Federal Reserve Bank of San Francisco.
#   https://www.frbsf.org/research-and-insights/data-and-indicators/monetary-policy-surprises/
# * Kenneth French Data Library: daily Fama-French factors and daily
#   value-weighted 10 and 49 industry portfolios.
#   https://mba.tuck.dartmouth.edu/pages/faculty/ken.french/data_library.html
#
# Run from the package root:
#   Rscript data-raw/case_fomc.R
pkgload::load_all(".")

from <- as.Date("1987-01-01") # a year of estimation data before the first event
to <- as.Date("2023-12-31") # the surprises end in December 2023

url <- "https://www.frbsf.org/wp-content/uploads/monetary-policy-surprises-data.xlsx"
xlsx <- tempfile(fileext = ".xlsx")
utils::download.file(url, xlsx, mode = "wb", quiet = TRUE)
raw <- readxl::read_excel(xlsx, sheet = "FOMC (update 2023)")
fomc <- data.frame(
  date = as.Date(raw$Date, origin = "1899-12-30"), # Excel serial dates
  time = raw$Time,
  unscheduled = raw$Unscheduled == 1,
  mps = as.numeric(raw$MPS),
  mps_orth = suppressWarnings(as.numeric(raw$MPS_ORTH)) # text "NA" from March 2020 on
)
# Before 1992 a few days carry two announcements (a discount rate change in
# the morning, an open market operation at 11:30). One daily return cannot
# tell them apart, so their surprises add up; the first one's time is kept.
sums <- rowsum(fomc[c("mps", "mps_orth")], format(fomc$date))
fomc <- fomc[!duplicated(fomc$date), ]
fomc[c("mps", "mps_orth")] <- sums[format(fomc$date), ]
rownames(fomc) <- NULL

market <- es_french_factors("ff3_daily")
market <- as.data.frame(market[market$date >= from & market$date <= to, c("date", "market", "rf")])

# French files quote percent with two decimals, so integer hundredths of a
# percent hold them exactly and compress well.
industries <- function(name) {
  x <- as.data.frame(frenchdata::download_french_data(name)$subsets$data[[1]])
  date <- as.Date(as.character(x$date), "%Y%m%d")
  keep <- date >= from & date <= to
  m <- as.matrix(x[keep, -1])
  m[m <= -99.99] <- NA # the library's missing-value code
  m <- round(100 * m)
  storage.mode(m) <- "integer"
  rownames(m) <- format(date[keep])
  m
}

saveRDS(
  list(
    fomc = fomc, market = market,
    ind10 = industries("10 Industry Portfolios [Daily]"),
    ind49 = industries("49 Industry Portfolios [Daily]")
  ),
  "vignettes/articles/data/fomc.rds",
  compress = "xz"
)
