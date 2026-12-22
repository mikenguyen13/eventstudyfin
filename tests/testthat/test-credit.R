test_that("spread changes run from each series' previous quote", {
  cds <- data.frame(
    firm = c("A", "B", "A", "A", "B", "A"),
    date = as.Date("2024-03-01") + c(0, 0, 1, 2, 2, 3),
    spread = c(120, 300, 125, NA, 330, 150)
  )
  out <- es_spread_changes(cds)
  expect_equal(out$spread_change, c(NA, NA, 5, NA, 30, 25) / 1e4)
  expect_equal(
    es_spread_changes(cds, change = "relative")$spread_change,
    c(NA, NA, 125 / 120, NA, 1.1, 150 / 125) - 1
  )
  expect_equal(es_spread_changes(cds, unit = "percent")$spread_change, c(NA, NA, 5, NA, 30, 25) / 100)
  idx <- data.frame(date = as.Date("2024-03-01") + 0:2, itraxx = c(60, 62, 61), cdx = c(50, 50, 55))
  both <- es_spread_changes(idx, cols = c("itraxx", "cdx"), firm = NULL)
  lifecycle::expect_deprecated(old <- es_spread_changes(idx, level = c("itraxx", "cdx"), firm = NULL))
  expect_equal(old, both)
  expect_equal(both$itraxx_change, c(NA, 2, -1) / 1e4)
  expect_equal(both$cdx_change, c(NA, 0, 5) / 1e4)
  expect_error(es_spread_changes(rbind(cds, cds)), class = "eventstudyfin_error_duplicate")
  expect_error(es_spread_changes(transform(cds, spread = -spread), change = "relative"), "positive levels")
})

test_that("a CDS event study measures abnormal spread changes against the index", {
  set.seed(4)
  days <- seq(as.Date("2022-01-03"), by = "day", length.out = 400)
  idx <- data.frame(date = days, index = 80 + cumsum(stats::rnorm(400, 0, 1)))
  firms <- sprintf("C%02d", 1:15)
  ev_day <- sample(250:350, 15)
  cds <- do.call(rbind, lapply(seq_along(firms), function(i) {
    chg <- diff(c(80, idx$index)) + stats::rnorm(400, 0, 2) + 30 * (seq_along(days) == ev_day[i])
    data.frame(firm = firms[i], date = days, spread = 200 + cumsum(chg))
  }))
  # the synthetic dates include weekends, which the calendar check flags
  d <- suppressWarnings(es_data(es_spread_changes(cds), data.frame(firm = firms, event_date = days[ev_day]),
    ret = "spread_change", market_data = es_spread_changes(idx, "index", firm = NULL),
    market = "index_change", estimation_window = c(-200, -11), quiet = TRUE
  ), classes = "eventstudyfin_warning_calendar")
  car <- es_car(es_fit(d, model = "market_adjusted"), c(0, 0))
  expect_equal(mean(car$car) * 1e4, 30, tolerance = 0.1)
  res <- es_test(es_fit(d, model = "market_adjusted"), test = "t", window = c(0, 0))
  expect_gt(res$statistic, 5)
})
