test_that("the MCP tools run an event study on prices an assistant supplies", {
  skip_if_not_installed("ellmer")
  skip_if_not_installed("jsonlite")
  tools <- es_tools()
  names(tools) <- vapply(tools, function(t) t@name, "")
  expect_named(tools, c("es_event_study", "es_event_study_prices", "es_exchanges", "es_edgar_filings"))
  ev <- sim_events[1:5, c("firm", "event_date")]
  r <- sim_returns[sim_returns$firm %in% ev$firm, ]
  csv <- function(x) paste(utils::capture.output(utils::write.csv(x, row.names = FALSE)), collapse = "\n")
  prices <- do.call(rbind, lapply(split(r, r$firm), function(x) {
    data.frame(firm = x$firm[1], date = c(x$date[1] - 1, x$date), close = 100 * cumprod(c(1, 1 + x$ret)))
  }))
  m <- unique(r[order(r$date), c("date", "mkt")])
  index <- data.frame(date = c(m$date[1] - 1, m$date), close = 50 * cumprod(c(1, 1 + m$mkt)))
  out <- jsonlite::fromJSON(tools$es_event_study_prices(
    prices_csv = csv(prices), index_csv = csv(index), events_csv = csv(ev), window = c(0L, 1L)
  ))
  direct <- es_test(es_fit(es_data(r, ev, market = "mkt", quiet = TRUE)), window = c(0L, 1L))
  expect_equal(out$n_events, 5)
  expect_equal(out$tests$estimate, direct$estimate, tolerance = 1e-5)
  expect_equal(out$tests$test, direct$test)
  expect_setequal(out$events$firm, ev$firm)
  jp <- jsonlite::fromJSON(tools$es_exchanges(country = "JP"))
  expect_true("XTKS" %in% jp$mic)
  expect_error(tools$es_event_study_prices(prices_csv = "a,b\n1,2", index_csv = csv(index), events_csv = csv(ev)),
    "firm, date and close"
  )
})
