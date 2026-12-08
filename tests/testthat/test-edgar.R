edgar_fake <- function() {
  calls <- character()
  get <- function(url) {
    calls <<- c(calls, basename(url))
    switch(basename(url),
      "company_tickers.json" = list(`0` = list(cik_str = 320193, ticker = "AAPL", title = "Apple Inc.")),
      "CIK0000320193.json" = list(name = "Apple Inc.", filings = list(
        recent = list(
          form = c("8-K", "10-Q", "8-K"),
          accessionNumber = c("0000320193-24-000067", "0000320193-24-000069", "0000320193-24-000070"),
          filingDate = c("2024-05-02", "2024-05-03", "2024-05-10"),
          reportDate = c("2024-05-02", "2024-03-30", ""),
          acceptanceDateTime = c("2024-05-02T20:30:34.000Z", "2024-05-03T10:00:00.000Z", "2024-05-10T13:00:00.000Z"),
          items = c("2.02,9.01", "", ""),
          primaryDocument = c("a.htm", "b.htm", "c.htm")
        ),
        files = data.frame(
          name = "CIK0000320193-submissions-001.json", filingCount = 1,
          filingFrom = "2009-01-01", filingTo = "2015-10-07"
        )
      )),
      "CIK0000320193-submissions-001.json" = list(
        form = "8-K", accessionNumber = "0000320193-10-000001", filingDate = "2010-01-25",
        reportDate = "2010-01-25", acceptanceDateTime = "2010-01-25T21:27:45.000Z", items = "2.02",
        primaryDocument = "d.htm"
      ),
      stop("unexpected ", url)
    )
  }
  list(get = get, calls = function() calls)
}

test_that("EDGAR filings become one row per 8-K item with the first trading day", {
  fk <- edgar_fake()
  f <- es_edgar_filings("AAPL", from = as.Date("2024-01-01"), get = fk$get)
  expect_equal(fk$calls(), c("company_tickers.json", "CIK0000320193.json"))
  expect_equal(f$item, c("2.02", "9.01", NA))
  expect_equal(f$cik, rep(320193L, 3))
  expect_equal(f$name, rep("Apple Inc.", 3))
  # accepted at 4:30 p.m. in New York, after the close: the next day
  expect_equal(f$event_date, as.Date(c("2024-05-03", "2024-05-03", "2024-05-10")))
  expect_equal(format(f$accepted[1], "%H:%M"), "16:30")
  expect_equal(f$report_date, as.Date(c("2024-05-02", "2024-05-02", NA)))
  expect_equal(f$url[1], "https://www.sec.gov/Archives/edgar/data/320193/000032019324000067/a.htm")
  # older pages are read when the history must reach back to them
  fk <- edgar_fake()
  all <- es_edgar_filings(320193, items = "2.02", get = fk$get)
  expect_equal(fk$calls(), c("CIK0000320193.json", "CIK0000320193-submissions-001.json"))
  expect_equal(all$event_date, as.Date(c("2010-01-26", "2024-05-03")))
  expect_equal(all$firm, c("320193", "320193"))
  q <- es_edgar_filings("aapl", forms = "10-Q", to = as.Date("2024-12-31"), get = edgar_fake()$get)
  expect_equal(q$form, "10-Q")
  expect_true(is.na(q$item))
  none <- es_edgar_filings("AAPL", forms = "S-1", get = edgar_fake()$get)
  expect_equal(nrow(none), 0)
  expect_true(all(c("firm", "event_date", "item", "url") %in% names(none)))
  expect_error(es_edgar_filings("ZZZZ", get = edgar_fake()$get), "EDGAR knows no ticker ZZZZ")
  expect_error(es_edgar_filings("AAPL", user_agent = ""), "who is calling")
})
