# Treasury yields for tests/testthat/test-reference-kvj2011.R, which
# reproduces Krishnamurthy and Vissing-Jorgensen (2011, Table 1): two-day
# changes in constant-maturity Treasury yields on the five QE1 announcement
# dates. The yields are the Federal Reserve's H.15 series from FRED, as in
# the paper. Run from the package root:
#   Rscript data-raw/kvj2011_reference.R
series <- c(DGS30 = "y30", DGS10 = "y10", DGS5 = "y5", DGS3 = "y3", DGS1 = "y1")
url <- "https://fred.stlouisfed.org/graph/fredgraph.csv?id=%s&cosd=2008-11-01&coed=2009-03-31"
yields <- Reduce(
  function(a, b) merge(a, b, by = "date"),
  lapply(names(series), function(s) {
    d <- utils::read.csv(sprintf(url, s), na.strings = c("", "."))
    stats::setNames(d, c("date", series[[s]]))
  })
)
# FRED leaves bond-market holidays empty
yields <- yields[stats::complete.cases(yields), ]
utils::write.csv(yields, "tests/testthat/fixtures/kvj2011_treasury.csv", row.names = FALSE)
