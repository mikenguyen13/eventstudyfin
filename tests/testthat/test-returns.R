test_that("es_returns_from_prices adds dividends and undoes splits (known answer)", {
  p <- data.frame(firm = "A", date = as.Date("2024-01-01") + 0:4,
                  price = c(100, 102, 51, 52, 52), dividend = c(0, 0, 0, 1, NA),
                  adjust = c(2, 2, 1, 1, 1))
  r <- es_returns_from_prices(p, dividend = "dividend", adjust = "adjust")
  expect_equal(r$ret, c(NA, 0.02, 0, 53 / 51 - 1, 0))
  # price return only, CRSP negative (bid-ask midpoint) prices in absolute value
  r2 <- es_returns_from_prices(transform(p, price = -price))
  expect_equal(r2$ret[2], 0.02)
  # a day without a price breaks the chain instead of booking a two-day return
  r3 <- es_returns_from_prices(p[-2, ], calendar = p$date)
  expect_equal(r3$ret, c(NA, NA, 52 / 51 - 1, 0))
  expect_error(es_returns_from_prices(transform(p, adjust = 0), adjust = "adjust"),
               class = "eventstudyfin_error_column_type")
})

test_that("es_data(price =) reproduces the return input", {
  s <- small_sim()
  s$returns$price <- ave(s$returns$ret, s$returns$firm, FUN = function(r) 20 * cumprod(1 + r))
  a <- small_data()
  b <- es_data(s$returns[c("firm", "date", "price", "mkt", "rf")], s$events, market = "mkt",
               price = "price", estimation_window = c(-130, -11), event_window = c(-5, 10),
               min_estimation = 60, quiet = TRUE)
  expect_equal(es_car(es_fit(b), c(-1, 1))$car, es_car(es_fit(a), c(-1, 1))$car)
  expect_match(returns_label(b$spec), "built from prices")
  expect_error(es_data(sim_event_time, event_time = "event_time", price = "ret"),
               "only supported for calendar")
})

test_that("log returns: CAR sums log ARs, BHAR compounds on the simple scale", {
  s <- small_sim()
  args <- list(s$returns, s$events, market = "mkt", estimation_window = c(-130, -11),
               event_window = c(-5, 10), min_estimation = 60, quiet = TRUE)
  ds <- do.call(es_data, args)
  dl <- do.call(es_data, c(args, return_type = "log"))
  expect_equal(dl$panel$ret, log1p(ds$panel$ret))
  expect_equal(dl$panel$market, log1p(ds$panel$market))
  fl <- es_fit(dl, "market_adjusted")
  car <- es_car(fl, c(-1, 1))
  p <- dl$panel[dl$panel$event_id == car$event_id[1] & dl$panel$event_time %in% -1:1, ]
  expect_equal(car$car[1], sum(p$ret - p$market))
  # against the market, a log BHAR equals the simple BHAR exactly
  bl <- es_bhar(fl, c(0, 5), benchmark = "market")
  bs <- es_bhar(es_fit(ds, "market_adjusted"), c(0, 5), benchmark = "market")
  expect_equal(bl$bhar, bs$bhar)
  expect_error(es_calendar_time(dl, model = "market"), "simple returns")
})

test_that("excess returns subtract rf once", {
  d <- small_data()
  dx <- small_data(excess = TRUE)
  expect_equal(dx$panel$ret, d$panel$ret - d$panel$rf)
  expect_equal(dx$panel$market, d$panel$market - d$panel$rf)
  expect_true(all(dx$panel$rf == 0))
  expect_equal(dx$panel$mktrf, d$panel$mktrf)
  # CAPM works in excess returns already, so its ARs do not change
  expect_equal(es_fit(dx, "capm")$ar$ar, es_fit(d, "capm")$ar$ar)
  # the mean model becomes a mean excess-return model
  expect_equal(es_fit(dx, "mean")$ar$expected, es_fit(d, "mean")$ar$expected - 1e-4)
  expect_error(es_data(sim_returns, sim_events, market = "mkt", excess = TRUE),
               class = "eventstudyfin_error_missing_role")
  expect_output(print(dx), "excess of rf")
})

test_that("winsorize and trim clip pooled firm returns", {
  x <- c(-5, 1:98, 500)
  expect_equal(range(clip_tails(x, winsorize = c(0.01, 0.01))),
               quantile(x, c(0.01, 0.99), names = FALSE))
  expect_equal(sum(is.na(clip_tails(x, trim = c(0.01, 0.01)))), 2)
  expect_identical(clip_tails(x), x)
  s <- small_sim()
  d <- small_data(winsorize = 0.01)
  q <- quantile(s$returns$ret, c(0.01, 0.99), names = FALSE)
  expect_true(all(d$panel$ret >= q[1] - 1e-15 & d$panel$ret <= q[2] + 1e-15, na.rm = TRUE))
  expect_error(small_data(winsorize = 0.01, trim = 0.01), "not both")
  expect_error(small_data(winsorize = 0.6), "tail proportions")
})

test_that("max_zero_returns drops thinly traded events", {
  s <- small_sim()
  r <- s$returns
  f1 <- r$firm == "F001" & seq_len(nrow(r)) %% 2 == 0
  r$ret[f1] <- 0
  d <- es_data(r, s$events, market = "mkt", estimation_window = c(-130, -11),
               event_window = c(-5, 10), min_estimation = 60, quiet = TRUE,
               max_zero_returns = 0.3)
  ev <- d$events[d$events$firm == "F001", ]
  expect_equal(ev$status, "dropped")
  expect_match(ev$reason, "thin trading")
  expect_true(ev$zero_share > 0.4 && ev$zero_share < 0.6)
  expect_true(all(d$events$status[d$events$firm != "F001"] == "ok"))
})

test_that("es_test winsorizes and trims the cross-section of CARs", {
  f <- es_fit(small_data(n = 30))
  car <- es_car(f, c(-1, 1))
  w <- es_test(f, test = c("t", "bmp"), window = c(-1, 1), winsorize = 0.1)
  q <- quantile(car$car, c(0.1, 0.9), names = FALSE)
  expect_equal(w$estimate[1], mean(pmin(pmax(car$car, q[1]), q[2])))
  cw <- pmin(pmax(car$car, q[1]), q[2])
  scar <- cw / car$sd_car
  expect_equal(w$statistic[2], mean(scar) / (sd(scar) / sqrt(30)))
  tr <- es_test(f, test = "t", window = c(-1, 1), trim = 0.1)
  expect_equal(tr$n, sum(car$car >= q[1] & car$car <= q[2]))
})

test_that("simple returns from prices divide by the previous price", {
  # EventStudy issue #5 divided by P_t instead of P_{t-1}.
  p <- data.frame(firm = "A", date = as.Date("2020-01-01") + 0:2, price = c(100, 110, 99))
  r <- es_returns_from_prices(p)
  expect_equal(r$ret[!is.na(r$ret)], c(0.1, -0.1))
})
