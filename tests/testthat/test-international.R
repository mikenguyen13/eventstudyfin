test_that("es_convert_currency compounds the currency return over each interval", {
  fx <- data.frame(
    date = as.Date("2024-01-03") + 0:4, currency = "JPY",
    rate = c(0.0070, 0.00707, 0.0070, 0.0070, 0.0077)
  )
  r <- data.frame(
    firm = c("A", "A", "A", "B"),
    date = as.Date(c("2024-01-04", "2024-01-05", "2024-01-07", "2024-01-04")),
    ret = c(0.01, 0, -0.02, 0.05), currency = c("JPY", "JPY", "JPY", "USD")
  )
  out <- es_convert_currency(r, fx, firm = "firm")
  # A's third return spans 5 to 7 January, so the rate moves from 0.0070 to 0.0077
  expect_equal(out$ret, c(1.01 * 1.01 - 1, 0.0070 / 0.00707 - 1, 0.98 * 1.1 - 1, 0.05))
  # date-level index returns with one currency code
  idx <- data.frame(date = as.Date("2024-01-04") + 0:1, nikkei = c(0.01, 0.02), topix = 0)
  conv <- es_convert_currency(idx, fx, ret = c("nikkei", "topix"), currency = "JPY")
  expect_equal(conv$nikkei, c(1.01 * 1.01, 1.02 * 0.0070 / 0.00707) - 1)
  expect_equal(conv$topix, c(0.01, 0.0070 / 0.00707 - 1))
  expect_error(es_convert_currency(r, fx, currency = "EUR"), "no rates for `EUR`")
  expect_error(es_convert_currency(r, transform(fx, rate = -1)), "must be positive")
})

test_that("es_lag_returns shifts each column over its own sessions", {
  md <- data.frame(date = as.Date("2024-01-01") + 0:4, world = c(0.01, NA, 0.02, -0.01, 0.03))
  out <- es_lag_returns(md, "world", k = c(1, 2, -1))
  expect_equal(out$world_lag1, c(NA, 0.01, 0.01, 0.02, -0.01))
  expect_equal(out$world_lag2, c(NA, NA, NA, 0.01, 0.02))
  expect_equal(out$world_lead1, c(0.02, 0.02, -0.01, 0.03, NA))
  expect_error(es_lag_returns(md, "world", k = 0), "non-zero whole numbers")
  expect_error(es_lag_returns(md, "msci"), class = "eventstudyfin_error_missing_column")
})

test_that("the world market model is OLS on the home index, the world and extra roles", {
  set.seed(5)
  days <- seq(as.Date("2021-01-04"), by = "day", length.out = 420)
  md <- data.frame(date = days, local = stats::rnorm(420, 0, 0.01), world = stats::rnorm(420, 0, 0.01))
  md <- es_lag_returns(md, "world")
  r <- data.frame(
    firm = "A", date = days,
    ret = 0.8 * md$local + 0.5 * md$world_lag1 + stats::rnorm(420, 0, 0.01)
  )
  # the synthetic dates include weekends, which the calendar check flags
  d <- suppressWarnings(es_data(r, data.frame(firm = "A", event_date = days[350]),
    market_data = md, market = "local",
    factors = c(world = "world", world_lag1 = "world_lag1"), max_missing_event = 0, quiet = TRUE
  ), classes = "eventstudyfin_warning_calendar")
  fit <- es_fit(d, model = es_model_world(extra = "world_lag1"))
  est <- d$panel[d$panel$window == "estimation", ]
  ols <- stats::lm(ret ~ market + world + world_lag1, data = est)
  expect_equal(
    unname(unlist(fit$params[c("alpha", "beta_market", "beta_world", "beta_world_lag1")])),
    unname(stats::coef(ols))
  )
  expect_equal(es_fit(d, model = "world")$model$name, "world")
  expect_error(es_model_world(extra = 1), class = "eventstudyfin_error_model")
})
