rob_data <- function(...) small_data(n = 20, seed = 8, ...)

test_that("es_bootstrap: estimate, standard errors and p-values (known answers)", {
  f <- es_fit(rob_data())
  car <- es_car(f, c(-1, 1))
  b <- es_bootstrap(f, window = c(-1, 1), n_boot = 199, seed = 1)
  r <- b$result
  expect_equal(r$estimate, mean(car$car))
  expect_equal(r$std_error, sd(car$car) / sqrt(nrow(car)))
  expect_equal(r$statistic, mean(car$car) / (sd(car$car) / sqrt(nrow(car))))
  expect_true(r$p_value >= 1 / 200 && r$p_value <= 1)
  expect_true(r$conf_low < r$estimate && r$estimate < r$conf_high)
  # reproducible, and the global RNG state is left alone
  set.seed(5)
  before <- runif(1)
  set.seed(5)
  b2 <- es_bootstrap(f, window = c(-1, 1), n_boot = 199, seed = 1)
  expect_equal(runif(1), before)
  expect_equal(b2$result, b$result)
  expect_output(print(b), "Bootstrap-t of the mean CAR")
  expect_s3_class(autoplot(b), "ggplot")
})

test_that("date-clustered bootstrap uses the clustered standard error", {
  s <- small_sim(n = 24, seed = 2)
  s$events$event_date <- s$events$event_date[rep(1:6, 4)]
  d <- es_data(s$returns, s$events,
    market = "mkt", estimation_window = c(-130, -11),
    event_window = c(-5, 10), min_estimation = 60, quiet = TRUE
  )
  f <- es_fit(d)
  car <- es_car(f, c(0, 0))
  cl <- format(f$events$trading_date[match(car$event_id, f$events$event_id)])
  b <- es_bootstrap(f, window = c(0, 0), cluster = "date", n_boot = 199, seed = 3)
  expect_equal(b$result$n_clusters, 6L)
  expect_equal(b$result$std_error, cluster_se(car$car, rep(1, nrow(car)), cl))
  p <- es_bootstrap(f, window = c(0, 0), method = "percentile", n_boot = 199, seed = 3)
  expect_equal(p$result$conf_low, unname(quantile(p$draws[[1]], 0.025)))
})

test_that("skewness-adjusted bootstrap matches the skew_adj_t statistic", {
  f <- es_fit(rob_data())
  b <- es_bootstrap(f,
    window = c(0, 5), measure = "bhar", method = "skew_adj",
    n_boot = 199, seed = 4
  )
  ref <- es_test(f, test = "skew_adj_t", window = c(0, 5), measure = "bhar")
  expect_equal(b$result$statistic, ref$statistic)
  expect_true(is.na(b$result$conf_low))
  expect_equal(boot_p(c(TRUE, FALSE, FALSE)), 2 / 4)
})

test_that("rebuild_es_data reproduces the original study", {
  d <- rob_data(return_type = "log", excess = TRUE)
  ev <- d$events[c("event_id", "firm", "event_date", "size")]
  d2 <- rebuild_es_data(d, ev)
  expect_equal(d2$panel$ret, d$panel$ret)
  expect_equal(d2$spec$return_type, "log")
  expect_equal(es_car(es_fit(d2), c(-1, 1))$car, es_car(es_fit(d), c(-1, 1))$car)
})

test_that("rebuilt multi-country samples keep each event's index and calendar", {
  set.seed(9)
  days <- seq(as.Date("2021-01-04"), by = "day", length.out = 480)
  days <- days[as.POSIXlt(days)$wday %in% 1:5]
  md <- data.frame(
    date = days, mkt = stats::rnorm(length(days), 0, 0.01),
    nikkei = stats::rnorm(length(days), 0, 0.01)
  )
  md$nikkei[c(295, 302)] <- NA
  r <- data.frame(
    firm = rep(c("US1", "JP1"), each = length(days)), date = days,
    ret = stats::rnorm(2 * length(days), 0, 0.02)
  )
  r$ret[r$firm == "JP1" & is.na(md$nikkei[match(r$date, md$date)])] <- NA
  ev <- data.frame(firm = c("US1", "JP1"), event_date = days[300], home = c("market", "jp"))
  d <- es_data(r, ev,
    market_data = md, market = "mkt", factors = c(jp = "nikkei"), market_by = "home",
    estimation_window = c(-200, -11), event_window = c(-10, 10), quiet = TRUE
  )
  ev2 <- d$events[c("event_id", "firm", "event_date", "home")]
  expect_equal(rebuild_es_data(d, ev2)$panel, d$panel)
  expect_s3_class(es_placebo(d, n_sims = 3, seed = 1, test = "t", window = c(0, 0)), "es_placebo")
})

test_that("es_placebo(cluster = 'date') moves the events of a date together", {
  s <- es_simulate(n_events = 12, seed = 3, pre_days = 300, post_days = 120, clustered = TRUE)
  cal <- sort(unique(s$returns$date))
  s$events$event_date[7:12] <- cal[match(s$events$event_date[1], cal) + 40]
  d <- es_data(s$returns, s$events,
    market = "mkt", estimation_window = c(-130, -11),
    event_window = c(-5, 10), min_estimation = 60, quiet = TRUE
  )
  draws <- function(cluster) {
    seen <- list()
    local_mocked_bindings(rebuild_es_data = function(x, events, ...) {
      seen[[length(seen) + 1]] <<- events
      stop("only the draws are needed")
    })
    expect_error(es_placebo(d, n_sims = 3, test = "t", cluster = cluster, seed = 2), "could be fitted")
    lapply(seen, function(pe) {
      orig <- d$events$trading_date[match(sub("_p[0-9]+$", "", pe$event_id), d$events$event_id)]
      tapply(pe$event_date, format(orig), function(v) length(unique(v)))
    })
  }
  # one pseudo-date per actual date, and each group stays away from its firms' events
  for (n in draws("date")) expect_equal(unname(c(n)), c(1L, 1L))
  expect_true(any(vapply(draws("event"), function(n) any(n > 1), NA)))
  expect_error(es_placebo(d, cluster = "firm"), "not a valid option")
})

test_that("es_placebo draws pseudo-dates where es_data() has min_estimation days", {
  s <- es_simulate(n_events = 4, seed = 7, pre_days = 300, post_days = 50, clustered = TRUE)
  ev_day <- match(s$events$event_date[1], sort(unique(s$returns$date)))
  # one firm listed 150 days before the event: enough for es_data(), not for
  # a full 190-day estimation window
  late <- s$returns$firm == s$events$firm[1] & match(s$returns$date, sort(unique(s$returns$date))) < ev_day - 150
  s$returns <- s$returns[!late, ]
  d <- es_data(s$returns, s$events,
    market = "mkt", estimation_window = c(-200, -11),
    event_window = c(-5, 10), min_estimation = 100, quiet = TRUE
  )
  expect_equal(sum(d$events$status == "ok"), 4)
  pl <- es_placebo(d, n_sims = 3, test = "t", window = c(0, 1), cluster = "date", seed = 1)
  expect_equal(sum(!is.na(pl$raw$statistic)), 3)
})

test_that("es_placebo: injected abnormal returns shift placebo CARs exactly", {
  s <- es_simulate(n_events = 10, seed = 6, pre_days = 140, post_days = 120)
  d <- es_data(s$returns, s$events,
    market = "mkt", estimation_window = c(-130, -11),
    event_window = c(-5, 10), min_estimation = 60, quiet = TRUE
  )
  pl <- es_placebo(d,
    n_sims = 4, abnormal = c(0, 0.02), test = "t", window = c(-1, 1),
    seed = 9
  )
  r <- pl$raw
  diff <- r$estimate[r$abnormal == 0.02] - r$estimate[r$abnormal == 0]
  expect_equal(diff, rep(0.02, 4))
  expect_equal(nrow(pl$summary), 2)
  expect_true(all(c("empirical_p") %in% names(pl$actual)))
  expect_s3_class(pl, "es_brown_warner")
  expect_output(print(pl), "placebo samples")
  et <- es_data(sim_event_time, event_time = "event_time", market = "mkt", quiet = TRUE)
  expect_error(es_placebo(et), "calendar layout")
})

test_that("es_sensitivity reproduces the base specification", {
  d <- rob_data()
  s <- es_sensitivity(d,
    lengths = c(80, 120), gaps = c(0, 5), test = "t",
    windows = list(c(-1, 1)), common_events = FALSE
  )
  expect_equal(unique(tidy(s)$model), c("L=80, gap=0", "L=120, gap=0", "L=80, gap=5", "L=120, gap=5"))
  # (-130, -11) with event window (-5, 10) is L = 120, gap = 5
  base <- es_test(es_fit(d), test = "t", window = c(-1, 1))
  got <- tidy(s)[tidy(s)$model == "L=120, gap=5", ]
  expect_equal(got$statistic, base$statistic)
})

test_that("es_power stacks Brown-Warner summaries by sample size", {
  pw <- es_power(
    n_events = c(5, 8), abnormal = c(0, 0.02), n_sims = 2, test = "t",
    estimation_window = c(-120, -11), seed = 1
  )
  expect_equal(sort(unique(pw$summary$n_events)), c(5L, 8L))
  expect_equal(nrow(pw$summary), 4)
  expect_output(print(pw), "AR=0.02")
  expect_s3_class(autoplot(pw), "ggplot")
})

test_that("calendar time: value weights and HC/HAC errors (known answers)", {
  skip_if_not_installed("sandwich")
  d <- es_data(sim_returns, sim_events, market = "mkt", rf = "rf", quiet = TRUE)
  d$events$mcap <- exp(d$events$size)
  vw <- es_calendar_time(d, window = c(1, 30), model = "market", weights = "mcap")
  # portfolio return on one date by hand
  p <- vw$portfolio[10, ]
  cal <- d$calendar
  ev <- d$events
  rel <- match(p$date, cal) - match(ev$trading_date, cal)
  inw <- ev[rel >= 1 & rel <= 30, ]
  r <- d$returns[d$returns$date == p$date & d$returns$firm %in% inw$firm, ]
  w <- inw$mcap[match(r$firm, inw$firm)]
  expect_equal(p$ret, sum(r$ret * w) / sum(w))
  ew <- es_calendar_time(d, window = c(1, 30), model = "market")
  reg <- ew$portfolio
  m <- lm(I(ret - rf) ~ mktrf, data = reg)
  expect_equal(ew$coef$std_error, unname(coef(summary(m))[, 2]))
  hc <- es_calendar_time(d, window = c(1, 30), model = "market", se = "HC1")
  expect_equal(hc$coef$std_error, unname(sqrt(diag(sandwich::vcovHC(m, type = "HC1")))))
  hac <- es_calendar_time(d, window = c(1, 30), model = "market", se = "HAC", lag = 5)
  expect_equal(
    hac$coef$std_error,
    unname(sqrt(diag(sandwich::NeweyWest(m, lag = 5, prewhite = FALSE, adjust = TRUE))))
  )
  expect_output(print(hac), "HAC standard errors \\(5 lags\\)")
  d$events$bad <- -1
  expect_error(es_calendar_time(d, model = "market", weights = "bad"), "positive")
})

test_that("wild bootstrap imposes the null and is reproducible", {
  d <- es_data(sim_returns, sim_events, market = "mkt", rf = "rf", quiet = TRUE)
  f <- es_fit(d, quiet = TRUE)
  b <- es_bootstrap(f, window = c(-1, 1), method = "wild", cluster = "date", n_boot = 499, seed = 2)
  expect_identical(b, es_bootstrap(f,
    window = c(-1, 1), method = "wild", cluster = "date",
    n_boot = 499, seed = 2
  ))
  t <- es_bootstrap(f, window = c(-1, 1), method = "t", cluster = "date", n_boot = 499, seed = 2)
  expect_equal(b$result$statistic, t$result$statistic)
  expect_lt(abs(mean(b$draws[[1]])), 0.2)
  expect_true(b$result$conf_low < b$result$estimate && b$result$estimate < b$result$conf_high)
  # few clusters switch to Webb weights, which take six values
  few <- f
  few$events$trading_date <- rep(few$events$trading_date[1:5], length.out = nrow(few$events))
  bf <- es_bootstrap(few, window = c(-1, 1), method = "wild", cluster = "date", n_boot = 199, seed = 1)
  expect_gt(length(unique(round(bf$draws[[1]], 10))), 2^5)
})

test_that("wild bootstrap prints and supports Mammen weights", {
  fit <- es_fit(small_data(), quiet = TRUE)
  b <- es_bootstrap(fit, method = "wild", weights = "mammen", n_boot = 199, seed = 1)
  expect_output(print(b), "Wild bootstrap-t")
  expect_true(b$result$p_value > 0 && b$result$p_value <= 1)
  b2 <- es_bootstrap(fit, method = "wild", weights = "mammen", n_boot = 199, seed = 1)
  expect_identical(b$result, b2$result)
  b3 <- es_bootstrap(fit, method = "wild", weights = "rademacher", n_boot = 199, seed = 1)
  expect_false(identical(b3$result$p_value, b$result$p_value + 1))
  expect_error(es_bootstrap(fit, method = "wild", weights = "normal"), "not a valid option")
})

test_that("Mammen weights have mean 0, variance 1, third moment 1", {
  pts <- c(-(sqrt(5) - 1) / 2, (sqrt(5) + 1) / 2)
  prob <- c(sqrt(5) + 1, sqrt(5) - 1) / (2 * sqrt(5))
  expect_equal(c(sum(prob * pts), sum(prob * pts^2), sum(prob * pts^3)), c(0, 1, 1), tolerance = 1e-12)
})

test_that("es_mde solves the noncentral-t power equation", {
  fit <- es_fit(small_data(), quiet = TRUE)
  m <- es_mde(fit, n = c(12, 50))
  s <- sd(es_car(fit, window = c(-1, 1))$car)
  pw <- power.t.test(n = 12, delta = m$mde[1], sd = s, type = "one.sample")$power
  expect_equal(pw, 0.8, tolerance = 1e-6)
  expect_lt(m$mde[2], m$mde[1])
  mm <- es_mde(fit, variance = "model")
  expect_equal(mm$sd, sqrt(mean(es_car(fit, window = c(-1, 1))$var_car)))
  expect_gte(es_mde(fit, correlation = TRUE)$mde, 0)
})
