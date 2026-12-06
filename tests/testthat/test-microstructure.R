tz <- "America/New_York"
t0 <- as.POSIXct("2024-03-01 10:00:00", tz = tz)
ms_quotes <- data.frame(
  firm = "A",
  time = c(as.POSIXct("2024-02-29 15:59:00", tz = tz), t0 + c(0, 100, 400)),
  bid = c(9.90, 9.98, 10.00, 10.02), ask = c(9.94, 10.02, 10.04, 10.06),
  bid_size = c(100, 100, 200, 200), ask_size = c(100, 300, 200, 200)
)
ms_trades <- data.frame(firm = "A", time = t0 + c(10, 20, 100, 150, 500),
                        price = c(10.02, 10.00, 9.98, 10.03, 10.04), size = c(100, 200, 300, 500, 50))

test_that("trade signing rules (known answers)", {
  early <- rbind(data.frame(firm = "A", time = t0 - 10, price = 10, size = 1), ms_trades)
  s <- es_sign_trades(early, ms_quotes)
  # no quote yet that day (yesterday's does not count) and no earlier trade
  expect_true(is.na(s$mid[1]) && is.na(s$sign[1]))
  # quote rule; the midquote trade takes the tick test; a quote at the trade
  # time is not yet in force
  expect_equal(s$mid[-1], c(10, 10, 10, 10.02, 10.04))
  expect_equal(s$sign[-1], c(1, -1, -1, 1, 1))
  expect_equal(es_sign_trades(ms_trades, ms_quotes, method = "emo")$sign, c(1, -1, -1, 1, 1))
  expect_equal(es_sign_trades(ms_trades, ms_quotes, method = "quote")$sign, c(1, NA, -1, 1, NA))
  expect_equal(es_sign_trades(ms_trades, method = "tick")$sign, c(NA, -1, -1, 1, 1))
  expect_equal(es_sign_trades(ms_trades, ms_quotes, quote_lag = 60)$mid[4], 10)
  expect_error(es_sign_trades(ms_trades), "needs quotes")
  bad <- ms_trades
  bad$time <- as.Date(bad$time)
  expect_error(es_sign_trades(bad, ms_quotes), "POSIXct")
})

test_that("daily spreads, depth, imbalance and size buckets (known answers)", {
  m <- es_microstructure(ms_trades, ms_quotes, bid_size = "bid_size", ask_size = "ask_size",
                         size_cutoffs = c(1000, 5000))
  expect_equal(nrow(m), 1)
  expect_equal(m$n_trades, 5)
  expect_equal(m$volume, 1150)
  dv <- ms_trades$price * ms_trades$size
  expect_equal(m$dollar_volume, sum(dv))
  # quotes in force 100 s and 300 s; the last quote of the day has no weight
  expect_equal(m$quoted_spread, (100 * 0.04 / 10 + 300 * 0.04 / 10.02) / 400)
  expect_equal(m$depth, 200)
  q <- c(1, -1, -1, 1, 1)
  mid <- c(10, 10, 10, 10.02, 10.04)
  mh <- c(10.02, 10.02, 10.04, 10.04, 10.04)
  eff <- 2 * q * (ms_trades$price - mid) / mid
  rea <- 2 * q * (ms_trades$price - mh) / mid
  expect_equal(m$effective_spread, sum(eff * dv) / sum(dv))
  expect_equal(m$realized_spread, sum(rea * dv) / sum(dv))
  expect_equal(m$realized_spread + m$price_impact, m$effective_spread)
  expect_equal(m$oib, (650 - 500) / 1150)
  expect_equal(m$oib_trades, 1 / 5)
  expect_equal(c(m$n_small, m$n_large, m$oib_small, m$oib_large), c(1, 1, 1, 1))
  expect_true(is.na(m$kyle_lambda))
  # tick-only: no quote-based columns
  tk <- es_microstructure(ms_trades, method = "tick")
  expect_false("effective_spread" %in% names(tk))
  expect_equal(tk$oib, (550 - 500) / 1050)
})

test_that("retail trades from sub-penny prices off exchange", {
  tr <- data.frame(firm = "A", time = t0 + 1:5, price = c(10.0072, 10.0023, 10.0050, 10.01, 10.0072),
                   size = c(100, 200, 300, 400, 500), venue = c("D", "D", "D", "D", "N"))
  m <- es_microstructure(tr, method = "tick", exchange = "venue")
  expect_equal(c(m$retail_buy, m$retail_sell), c(100, 200))
  expect_equal(m$retail_oib, -100 / 300)
})

test_that("Kyle's lambda equals the no-intercept OLS slope over intervals", {
  set.seed(5)
  n <- 40
  qt <- t0 + 300 * (0:(n - 1))
  mid <- 20 * exp(cumsum(rnorm(n, 0, 0.002)))
  quotes <- data.frame(firm = "A", time = qt, bid = mid - 0.01, ask = mid + 0.01)
  side <- sample(c(-1, 1), n, replace = TRUE)
  trades <- data.frame(firm = "A", time = qt + 10, price = mid + 0.01 * side, size = 100 * (1:n))
  m <- es_microstructure(trades, quotes)
  s <- side * sqrt(trades$price * trades$size)
  r <- diff(log(mid))
  expect_equal(m$kyle_lambda, unname(coef(lm(r ~ 0 + s[-1]))))
})

test_that("es_pin recovers the parameters of simulated order flow", {
  set.seed(11)
  sim_pin <- function(n, a, d, mu, eb, es) {
    news <- runif(n) < a
    bad <- runif(n) < d
    data.frame(buys = rpois(n, eb + mu * (news & !bad)), sells = rpois(n, es + mu * (news & bad)))
  }
  d <- rbind(cbind(firm = "A", period = "pre", sim_pin(1500, 0.4, 0.3, 50, 30, 20)),
             cbind(firm = "A", period = "post", sim_pin(1500, 0.2, 0.5, 40, 30, 30)))
  p <- es_pin(d, "buys", "sells", by = "period")
  expect_equal(p$period, c("pre", "post"))
  expect_true(all(p$converged))
  expect_equal(p$alpha, c(0.4, 0.2), tolerance = 0.15)
  expect_equal(p$mu, c(50, 40), tolerance = 0.1)
  expect_equal(p$eps_b, c(30, 30), tolerance = 0.05)
  expect_equal(p$pin, c(0.4 * 50 / (0.4 * 50 + 50), 0.2 * 40 / (0.2 * 40 + 60)), tolerance = 0.1)
  expect_true(is.na(es_pin(d[1:5, ], "buys", "sells")$pin))
  d$buys[1] <- 1.5
  expect_error(es_pin(d, "buys", "sells"), "counts")
})
