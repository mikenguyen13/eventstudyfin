clustered_data <- function(missing = FALSE) {
  set.seed(3)
  days <- seq(as.Date("2021-01-04"), by = "day", length.out = 420)
  days <- days[as.POSIXlt(days)$wday %in% 1:5]
  mkt <- stats::rnorm(length(days), 0, 0.01)
  firms <- sprintf("F%02d", 1:12)
  returns <- do.call(rbind, lapply(seq_along(firms), function(j) {
    data.frame(
      firm = firms[j], date = days, mkt = mkt,
      ret = 0.0002 + (0.5 + j / 10) * mkt + stats::rnorm(length(days), 0, 0.015)
    )
  }))
  if (missing) returns$ret[returns$firm == "F01" & returns$date == days[251]] <- NA
  # F01-F06 share one date, F07-F12 another
  events <- data.frame(firm = firms, event_date = rep(days[c(250, 270)], each = 6), cap = 1:12)
  es_data(returns, events,
    market = "mkt", estimation_window = c(-200, -11), event_window = c(-5, 5),
    max_missing_event = 1, quiet = TRUE
  )
}

test_that("same-date portfolios average returns, and their ARs are the members' mean", {
  d <- clustered_data()
  p <- es_portfolio(d)
  expect_s3_class(p, "es_data")
  expect_equal(p$events$n_members, c(6L, 6L))
  expect_equal(p$events$event_date, sort(unique(d$events$event_date)))
  expect_equal(p$spec$layout, "event_time")
  g1 <- d$panel[d$panel$firm %in% sprintf("F%02d", 1:6), ]
  p1 <- p$panel[p$panel$event_id == format(p$events$event_date[1]), ]
  expect_equal(p1$ret, as.vector(tapply(g1$ret, g1$event_time, mean)))
  expect_equal(p1$date, g1$date[g1$firm == "F01"])
  # linear model, common regressor and sample: OLS is linear in y
  ar_p <- es_ar(es_fit(p))
  ar_i <- es_ar(es_fit(d))
  ar_i$portfolio <- p$members$portfolio[match(ar_i$event_id, p$members$event_id)]
  mean_ar <- aggregate(ar ~ portfolio + event_time, data = ar_i, FUN = mean)
  mean_ar <- mean_ar[order(mean_ar$portfolio, mean_ar$event_time), ]
  ar_p <- ar_p[order(ar_p$event_id, ar_p$event_time), ]
  expect_equal(ar_p$ar, mean_ar$ar, tolerance = 1e-10)
  res <- es_test(es_fit(p), test = "t", window = c(0, 0))
  expect_equal(res$n, 2)
})

test_that("pooled and firm portfolios follow their members' own benchmarks", {
  d <- clustered_data()
  p <- es_portfolio(d, by = NULL)
  expect_equal(p$events$event_id, "all")
  expect_equal(p$events$n_members, 12L)
  expect_true(all(is.na(p$panel$date)))
  expect_true(is.na(p$events$event_date))
  day0 <- d$panel[d$panel$event_time == 0, ]
  expect_equal(p$panel$ret[p$panel$event_time == 0], mean(day0$ret))
  expect_equal(p$panel$market[p$panel$event_time == 0], mean(day0$market))
  f <- es_portfolio(d, by = "firm")
  expect_equal(nrow(f$events), 12)
  expect_equal(f$panel$ret, d$panel$ret[order(d$panel$event_id, d$panel$event_time)])
  # any event column groups, and is kept on the portfolio's event row
  d$events$sector <- rep(c("a", "b"), 6)
  s <- es_portfolio(d, by = "sector")
  expect_equal(s$events$sector, c("a", "b"))
  expect_equal(s$events$n_members, c(6L, 6L))
})

test_that("weights are fixed per member and missing members drop out of the day", {
  d <- clustered_data(missing = TRUE)
  p <- es_portfolio(d, weights = "cap")
  w <- 1:6 / sum(1:6)
  expect_equal(p$members$weight[p$members$portfolio == p$events$event_id[1]], w)
  g <- d$panel[d$panel$firm %in% sprintf("F%02d", 1:6) & d$panel$event_time == 0, ]
  expect_equal(
    p$panel$ret[p$panel$event_id == p$events$event_id[1] & p$panel$event_time == 0],
    sum(w * g$ret)
  )
  # F01 has no return on day 1: the others are reweighted, return and market alike
  g <- d$panel[d$panel$firm %in% sprintf("F%02d", 2:6) & d$panel$event_time == 1, ]
  row <- p$panel$event_id == p$events$event_id[1] & p$panel$event_time == 1
  expect_equal(p$panel$ret[row], sum(2:6 * g$ret) / sum(2:6))
  expect_equal(p$panel$market[row], sum(2:6 * g$market) / sum(2:6))
})

test_that("es_portfolio rejects bad groups and weights", {
  d <- clustered_data()
  expect_error(es_portfolio(d$panel), "es_data object")
  expect_error(es_portfolio(d, by = "industry"), class = "eventstudyfin_error_missing_column")
  d2 <- d
  d2$events$cap[1] <- -1
  expect_error(es_portfolio(d2, weights = "cap"), "non-negative weights")
  d2$events$cap[1:6] <- 0
  expect_error(es_portfolio(d2, weights = "cap"), "zero total weight")
  d2$events$sector <- c(NA, rep("a", 11))
  expect_error(es_portfolio(d2, by = "sector"), class = "eventstudyfin_error_missing_value")
})

# Two firms in event time: A has weight 1 and B weight 3. B misses day -4 and day 1.
hand_portfolio_data <- function(...) {
  r <- data.frame(
    firm = rep(c("A", "B"), each = 6), event_time = rep(c(-5, -4, -3, -1, 0, 1), 2),
    ret = c(0.01, 0.02, 0.03, 0.10, -0.05, 0.02, -0.01, NA, 0.05, 0, 0.20, NA),
    mkt = rep(c(0.001, 0.002, 0.003, 0.004, 0.005, 0.006), 2)
  )
  d <- es_data(r,
    event_time = "event_time", market = "mkt", estimation_window = c(-5, -3),
    event_window = c(-1, 1), min_estimation = 2, max_missing_event = 1, quiet = TRUE, ...
  )
  d$events$cap <- c(1, 3)
  d
}

test_that("buy-and-hold weights drift with each member's return and restart in each window", {
  d <- hand_portfolio_data()
  fx <- es_portfolio(d, by = NULL, weights = "cap")
  bh <- es_portfolio(d, by = NULL, weights = "cap", rebalance = "buy_hold")
  expect_equal(fx$panel$ret, c(-0.005, 0.02, 0.045, 0.025, 0.1375, 0.02))
  # estimation window: day -3 weights 1 * 1.01 * 1.02 and 3 * 0.99 (B's missing day -4 counts as 0)
  # event window restarts at 1 and 3: day 0 weights 1.1 and 3, day 1 B is gone
  w3 <- c(1.01 * 1.02, 3 * 0.99)
  expect_equal(
    bh$panel$ret,
    c(-0.005, 0.02, sum(w3 * c(0.03, 0.05)) / sum(w3), 0.025, (1.1 * -0.05 + 3 * 0.20) / 4.1, 0.02),
    tolerance = 1e-12
  )
  # the benchmark is averaged with the same weights
  expect_equal(bh$panel$market[5], (1.1 * 0.005 + 3 * 0.005) / 4.1, tolerance = 1e-12)
  expect_equal(bh$members$weight, c(0.25, 0.75))
  expect_equal(bh$spec$portfolio$rebalance, "buy_hold")
  expect_equal(fx$spec$portfolio$rebalance, "fixed")
  # log returns compound as exp(r)
  lg <- es_portfolio(hand_portfolio_data(return_type = "log"), by = NULL, weights = "cap", rebalance = "buy_hold")
  expect_equal(lg$panel$ret[5], (1.1 * log(0.95) + 3 * log(1.2)) / 4.1, tolerance = 1e-12)
})

test_that("buy-and-hold equal weights match an independent loop and feed es_fit()", {
  d <- clustered_data(missing = TRUE)
  p <- es_portfolio(d, rebalance = "buy_hold")
  g <- d$panel[d$panel$firm %in% sprintf("F%02d", 1:6), ]
  g <- g[order(g$event_id, g$event_time), ]
  g$w <- NA
  for (e in unique(g$event_id)) {
    for (win in c("estimation", "event")) {
      j <- which(g$event_id == e & g$window == win)
      v <- 1
      for (k in j) {
        g$w[k] <- v
        if (!is.na(g$ret[k])) v <- v * (1 + g$ret[k])
      }
    }
  }
  ok <- !is.na(g$ret)
  ref <- as.vector(tapply((g$w * g$ret)[ok], g$event_time[ok], sum) / tapply(g$w[ok], g$event_time[ok], sum))
  got <- p$panel[p$panel$event_id == p$events$event_id[1], ]
  expect_equal(got$ret, ref, tolerance = 1e-12)
  # equal weights stay equal on each window's first day
  expect_equal(got$ret[got$event_time == -5], mean(g$ret[g$event_time == -5]))
  expect_s3_class(es_fit(p), "es_fit")
  expect_error(es_portfolio(d, rebalance = "monthly"), class = "eventstudyfin_error_input")
})
