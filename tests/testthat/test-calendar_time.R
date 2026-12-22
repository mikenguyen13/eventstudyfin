test_that("calendar-time portfolios keep IPOs and delisted firms", {
  s <- small_sim(n = 12)
  r <- s$returns
  f1 <- s$events$firm[1]
  f2 <- s$events$firm[2]
  cal0 <- sort(unique(s$returns$date))
  # firm 1 lists on its event date (no estimation history); firm 2 delists at +5
  r <- r[!(r$firm == f1 & r$date < s$events$event_date[1]), ]
  r <- r[!(r$firm == f2 & r$date > cal0[match(s$events$event_date[2], cal0) + 5]), ]
  d <- es_data(r, s$events,
    market = "mkt", rf = "rf", estimation_window = c(-130, -11),
    event_window = c(-5, 10), min_estimation = 60, quiet = TRUE
  )
  expect_equal(d$events$status[1:2], c("dropped", "dropped"))
  ct <- es_calendar_time(d, window = c(1, 20), model = "market")
  expect_equal(ct$n_events, 12L)
  # hand-built portfolio from the raw returns on the same trading calendar
  cal <- d$calendar
  rows <- do.call(rbind, lapply(seq_len(nrow(s$events)), function(i) {
    e <- match(s$events$event_date[i], cal)
    x <- r[r$firm == s$events$firm[i], ]
    rel <- match(x$date, cal) - e
    x[!is.na(rel) & rel >= 1 & rel <= 20, ]
  }))
  expect_true(f1 %in% rows$firm && f2 %in% rows$firm)
  port <- aggregate(ret ~ date, data = rows, FUN = mean)
  mk <- unique(s$returns[c("date", "mkt", "rf")])
  port <- merge(port, mk, by = "date")
  m <- lm(I(ret - rf) ~ I(mkt - rf), data = port)
  expect_equal(ct$coef$estimate, unname(coef(m)), tolerance = 1e-10)
  expect_true(ct$excess)
  expect_equal(ct$model$name, "market_excess")
  # without rf: raw returns, flagged as such
  d_raw <- es_data(r, s$events,
    market = "mkt", estimation_window = c(-130, -11),
    min_estimation = 60, quiet = TRUE
  )
  ct_raw <- es_calendar_time(d_raw, window = c(1, 20), model = "market")
  expect_false(ct_raw$excess)
  expect_output(print(ct_raw), "raw returns")
})

test_that("calendar-time WLS weights days by portfolio size", {
  d <- es_data(sim_returns, sim_events, market = "mkt", rf = "rf", quiet = TRUE)
  ct <- es_calendar_time(d, window = c(1, 60), model = "market", regression = "wls")
  p <- ct$portfolio[ct$used, ]
  ref <- lm(I(ret - rf) ~ mktrf, data = p, weights = n_firms)
  expect_equal(ct$coef$estimate, unname(coef(ref)))
  expect_equal(ct$coef$std_error, unname(sqrt(diag(vcov(ref)))))
  expect_equal(glance(ct)$regression, "wls")
})

test_that("firm loadings net out each member's own pre-event betas", {
  d <- es_data(sim_returns, sim_events, market = "mkt", rf = "rf", quiet = TRUE)
  ct <- es_calendar_time(d, window = c(1, 40), model = "market", loadings = "firm")
  jensen <- es_linear_model("market_excess", regressors = "mktrf", excess = TRUE)
  prm <- es_fit(d, model = jensen, quiet = TRUE)$params
  cal <- d$calendar
  rows <- do.call(rbind, lapply(seq_len(nrow(d$events)), function(i) {
    e <- d$events[i, ]
    x <- d$returns[d$returns$firm == e$firm & !is.na(d$returns$ret), ]
    rel <- match(x$date, cal) - match(e$trading_date, cal)
    x <- x[rel >= 1 & rel <= 40, ]
    mk <- d$market[match(x$date, d$market$date), ]
    b <- prm$beta_mktrf[prm$event_id == e$event_id]
    data.frame(date = x$date, ar = x$ret - mk$rf - b * mk$mktrf)
  }))
  port <- aggregate(ar ~ date, data = rows, FUN = mean)
  expect_equal(ct$coef$term, "alpha")
  expect_equal(ct$coef$estimate, mean(port$ar), tolerance = 1e-12)
  expect_equal(ct$coef$statistic, mean(port$ar) / (sd(port$ar) / sqrt(nrow(port))), tolerance = 1e-10)
  expect_equal(ct$portfolio$ar, port$ar, tolerance = 1e-12)
  expect_true(is.na(ct$r_squared))
  hac <- es_calendar_time(d, window = c(1, 40), model = "market", loadings = "firm", se = "HAC")
  expect_equal(hac$coef$estimate, ct$coef$estimate)
  expect_false(isTRUE(all.equal(hac$coef$std_error, ct$coef$std_error)))
})

test_that("firm loadings leave out events without an estimation window and say so", {
  s <- small_sim(n = 12)
  r <- s$returns
  # the first firm lists on its event date, so it has no pre-event loadings
  r <- r[!(r$firm == s$events$firm[1] & r$date < s$events$event_date[1]), ]
  d <- es_data(r, s$events,
    market = "mkt", rf = "rf", estimation_window = c(-130, -11),
    event_window = c(-5, 10), min_estimation = 60, quiet = TRUE
  )
  ct <- es_calendar_time(d, window = c(1, 20), model = "market", loadings = "firm")
  expect_equal(ct$n_no_loadings, 1L)
  expect_equal(ct$n_events, 11L)
  expect_output(print(ct), "1 event without an estimation window")
  expect_equal(glance(ct)$loadings, "firm")
  expect_s3_class(autoplot(ct), "ggplot")
  expect_equal(nrow(augment(ct)), ct$n_days)
  expect_error(es_calendar_time(d, model = "market", loadings = "rolling"),
    class = "eventstudyfin_error_input"
  )
})

# Three firms on month-end dates. C has no return in month 4.
hand_calendar_data <- function() {
  dates <- seq(as.Date("2020-02-01"), by = "month", length.out = 8) - 1
  ret <- c(
    0.01, 0.02, 0.10, -0.10, 0.05, 0.03, 0, 0,
    0, 0.01, 0.03, 0.02, 0.04, -0.01, 0.02, 0,
    0, -0.02, -0.20, NA, 0.10, 0.01, 0, 0
  )
  returns <- data.frame(
    firm = rep(c("A", "B", "C"), each = 8), date = rep(dates, 3), ret = ret,
    mkt = rep(c(0.01, -0.01, 0.02, 0, 0.01, -0.02, 0.01, 0), 3)
  )
  events <- data.frame(firm = c("A", "B", "C"), event_date = dates[c(2, 3, 2)], cap = c(1, 2, 4))
  es_data(returns, events,
    market = "mkt", estimation_window = c(-1, -1), event_window = c(0, 1),
    min_estimation = 1, quiet = TRUE
  )
}

test_that("calendar-time weights drift by hand on a monthly panel", {
  d <- hand_calendar_data()
  ret <- function(...) es_calendar_time(d, window = c(1, 3), model = "market", ...)$portfolio$ret
  # months 3-6 hold A and C, then A, B and C, then B alone, and C sits out month 4
  expect_equal(ret(), c(-0.05, -0.04, 0.19 / 3, -0.01))
  # equal at entry, then A grows to 1.1 and 0.99, B to 1.02, C keeps 0.8 over its missing month
  expect_equal(ret(rebalance = "buy_hold"), c(-0.05, -0.09 / 2.1, 0.1703 / 2.81, -0.01), tolerance = 1e-12)
  expect_equal(
    ret(weights = "cap", rebalance = "buy_hold"), c(-0.14, -0.07 / 3.1, 0.4511 / 6.23, -0.01),
    tolerance = 1e-12
  )
  # lagged weights: the latest weight dated before each month, none for C before month 3
  dates <- d$calendar
  wt <- data.frame(firm = c("A", "A", "B", "C"), date = dates[c(1, 4, 2, 3)], weight = c(10, 20, 5, 8))
  expect_equal(ret(weights = wt), c(0.10, -0.06, 2 / 33, -0.01), tolerance = 1e-12)
  # buy-and-hold from each weight's date, through returns before entry too:
  # month 4 A = 10 * 1.02 * 1.10 and B = 5 * 1.03, month 5 B = 5 * 1.03 * 1.02
  expect_equal(
    ret(weights = wt, rebalance = "buy_hold"),
    c(0.10, (11.22 * -0.10 + 5.15 * 0.02) / 16.37, (20 * 0.05 + 5.253 * 0.04 + 8 * 0.10) / 33.253, -0.01),
    tolerance = 1e-12
  )
  ct <- es_calendar_time(d, window = c(1, 3), model = "market", weights = wt, rebalance = "buy_hold")
  expect_output(print(ct), "value \\(`table`, lagged\\)-weighted, buy-and-hold")
  expect_equal(glance(ct)$rebalance, "buy_hold")
  expect_equal(glance(es_calendar_time(d, window = c(1, 3), model = "market"))$rebalance, "fixed")
})

test_that("buy-and-hold calendar portfolios match an independent loop, with OLS, WLS and firm loadings", {
  d <- es_data(sim_returns, sim_events, market = "mkt", rf = "rf", quiet = TRUE)
  jensen <- es_linear_model("market_excess", regressors = "mktrf", excess = TRUE)
  prm <- es_fit(d, model = jensen, quiet = TRUE)$params
  cal <- d$calendar
  rows <- do.call(rbind, lapply(seq_len(nrow(d$events)), function(i) {
    e <- d$events[i, ]
    x <- d$returns[d$returns$firm == e$firm & !is.na(d$returns$ret), ]
    x <- x[order(x$date), ]
    rel <- match(x$date, cal) - match(e$trading_date, cal)
    x <- x[rel >= 1 & rel <= 40, ]
    mk <- d$market[match(x$date, d$market$date), ]
    b <- prm$beta_mktrf[prm$event_id == e$event_id]
    data.frame(date = x$date, ret = x$ret, w = cumprod(c(1, 1 + x$ret))[seq_len(nrow(x))],
      ar = x$ret - mk$rf - b * mk$mktrf)
  }))
  ref <- function(v) as.vector(tapply(rows$w * rows[[v]], rows$date, sum) / tapply(rows$w, rows$date, sum))
  ct <- es_calendar_time(d, window = c(1, 40), model = "market", rebalance = "buy_hold")
  expect_equal(ct$portfolio$ret, ref("ret"), tolerance = 1e-12)
  expect_false(isTRUE(all.equal(ct$portfolio$ret, es_calendar_time(d, window = c(1, 40), model = "market")$portfolio$ret)))
  wls <- es_calendar_time(d, window = c(1, 40), model = "market", rebalance = "buy_hold", regression = "wls")
  m <- lm(I(ret - rf) ~ mktrf, data = wls$portfolio[wls$used, ], weights = n_firms)
  expect_equal(wls$coef$estimate, unname(coef(m)), tolerance = 1e-10)
  fl <- es_calendar_time(d, window = c(1, 40), model = "market", rebalance = "buy_hold", loadings = "firm")
  expect_equal(fl$portfolio$ar, ref("ar"), tolerance = 1e-12)
})

test_that("time-varying weights are lagged and agree with event weights where they should", {
  d <- es_data(sim_returns, sim_events, market = "mkt", rf = "rf", quiet = TRUE)
  d$events$mcap <- exp(d$events$size)
  ct <- function(...) es_calendar_time(d, window = c(1, 40), model = "market", ...)$portfolio$ret
  # one weight dated at the event: lagged, it opens the holding window at day 1
  at_event <- data.frame(firm = d$events$firm, date = d$events$trading_date, weight = d$events$mcap)
  expect_equal(ct(weights = at_event, rebalance = "buy_hold"), ct(weights = "mcap", rebalance = "buy_hold"),
    tolerance = 1e-12
  )
  expect_equal(ct(weights = at_event), ct(weights = "mcap"), tolerance = 1e-12)
  # daily market values: buy-and-hold over one day is the lagged value itself
  mv <- d$returns[order(d$returns$firm, d$returns$date), ]
  mv$weight <- d$events$mcap[match(mv$firm, d$events$firm)] * stats::ave(1 + mv$ret, mv$firm, FUN = cumprod)
  expect_equal(ct(weights = mv, rebalance = "buy_hold"), ct(weights = mv), tolerance = 1e-12)
  # a weight dated on the return date itself is not used for that date
  p <- es_calendar_time(d, window = c(1, 40), model = "market", weights = mv)$portfolio[5, ]
  inw <- mv[mv$date == p$date, ]
  inw <- inw[inw$firm %in% d$events$firm[(match(p$date, d$calendar) - match(d$events$trading_date, d$calendar)) %in% 1:40], ]
  prev <- mv[match(paste(inw$firm, d$calendar[match(p$date, d$calendar) - 1]), paste(mv$firm, mv$date)), ]
  expect_equal(p$ret, sum(prev$weight * inw$ret) / sum(prev$weight), tolerance = 1e-12)
})

test_that("es_calendar_time rejects bad rebalancing and weight tables", {
  d <- hand_calendar_data()
  ct <- function(...) es_calendar_time(d, window = c(1, 3), model = "market", ...)
  wt <- data.frame(firm = c("A", "B", "C"), date = d$calendar[1], weight = c(1, 2, 3))
  expect_error(ct(rebalance = "monthly"), class = "eventstudyfin_error_input")
  expect_error(ct(weights = 3), class = "eventstudyfin_error_input")
  expect_error(ct(weights = wt[c("firm", "date")]), class = "eventstudyfin_error_missing_column")
  expect_error(ct(weights = transform(wt, weight = -1)), "positive")
  expect_error(ct(weights = rbind(wt, wt)), class = "eventstudyfin_error_duplicate")
  expect_error(ct(weights = "nope"), class = "eventstudyfin_error_missing_column")
})
