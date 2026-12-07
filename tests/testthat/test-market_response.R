# Rigobon-Sack data: other news z moves the policy rate and the index every
# day with the same variance; policy shocks are larger on announcement days.
rs_sim <- function(n = 3000, every = 5, beta = -2, seed = 1) {
  set.seed(seed)
  days <- seq(as.Date("2010-01-01"), by = "day", length.out = n)
  ev <- days[seq(10, n, by = every)]
  on <- days %in% ev
  z <- rnorm(n, 0, 2)
  rate <- z + rnorm(n, 0, ifelse(on, 3, 1))
  list(data = data.frame(date = days, rate = rate, index = beta * rate + z + rnorm(n)), events = ev)
}

# GKW data: a measured surprise and unmeasured news hit k outcomes on
# announcement days; independent noise every day.
gkw_sim <- function(n = 1200, k = 3, seed = 2) {
  set.seed(seed)
  days <- seq(as.Date("2015-01-01"), by = "day", length.out = n)
  ev_days <- days[seq(15, n, by = 8)]
  on <- days %in% ev_days
  ev <- data.frame(event_date = ev_days, surprise = rnorm(sum(on)))
  f <- rnorm(sum(on))
  y <- matrix(rnorm(n * k), ncol = k) %*% diag(seq(1, 0.6, length.out = k), k)
  y[on, ] <- y[on, ] + 0.3 + ev$surprise %o% seq(1, 0.2, length.out = k) + f %o% seq(2, 1, length.out = k)
  colnames(y) <- paste0("y", seq_len(k))
  list(data = data.frame(date = days, y), events = ev, news = f, on = on)
}

test_that("Rigobon-Sack: the closed form is the IV regression, with its robust diagnostics", {
  s <- rs_sim(n = 1000)
  r <- es_market_response(s$data, s$events, "index", "rate", control = -(1:3), n_boot = 199, seed = 1)
  w <- r$windows
  at <- match(w$date, s$data$date)
  e <- w$type == "event"
  x <- s$data$rate[at]
  y <- s$data$index[at]
  expect_equal(w$surprise, x)
  ne <- sum(e)
  nc <- sum(!e)
  expect_gt(nc, 2.5 * ne)
  cf <- (cov(x[e], y[e]) - cov(x[!e], y[!e])) / (var(x[e]) - var(x[!e]))
  est <- r$estimates
  expect_equal(est$estimate[est$estimator == "rigobon_sack"], cf)
  # IV: separate intercepts, instrument +x on event and -x on control windows
  de <- as.numeric(e)
  dc <- 1 - de
  z <- x * ifelse(e, 1 / (ne - 1), -1 / (nc - 1))
  Z <- cbind(de, dc, z)
  X <- cbind(de, dc, x)
  A <- solve(crossprod(Z, X))
  b <- A %*% crossprod(Z, y)
  expect_equal(b[3], cf)
  u <- drop(y - X %*% b)
  V <- A %*% crossprod(Z * u) %*% t(A) * length(y) / (length(y) - 3)
  expect_equal(r$diagnostics$iv_std_error, sqrt(V[3, 3]))
  # first stage and Anderson-Rubin: HC1 regressions on the instrument
  skip_if_not_installed("sandwich")
  hc1_t2 <- function(v) {
    m <- lm(v ~ 0 + de + dc + z)
    coef(m)[["z"]]^2 / sandwich::vcovHC(m, type = "HC1")["z", "z"]
  }
  expect_equal(r$diagnostics$effective_f, hc1_t2(x))
  expect_equal(r$diagnostics$ar_p_value, pchisq(hc1_t2(y), 1, lower.tail = FALSE))
  ratio <- var(x[e]) / var(x[!e])
  expect_equal(r$diagnostics$variance_ratio, ratio)
  expect_equal(r$diagnostics$variance_p_value, pf(ratio, ne - 1, nc - 1, lower.tail = FALSE))
  ols <- est[est$estimator == "ols", ]
  expect_equal(ols$estimate, unname(coef(lm(y[e] ~ x[e]))[2]))
  expect_equal(r$diagnostics$difference, cf - ols$estimate)
})

test_that("Rigobon-Sack recovers the response that common news biases in OLS", {
  s <- rs_sim()
  r <- es_market_response(s$data, s$events, "index", "rate", n_boot = 199, seed = 1)
  rs <- r$estimates[r$estimates$estimator == "rigobon_sack", ]
  ols <- r$estimates[r$estimates$estimator == "ols", ]
  # OLS slope tends to -2 + Var(z) / Var_E(rate) = -2 + 4 / 13
  expect_gt(ols$estimate, -1.8)
  expect_lt(ols$conf_high, -1.6)
  expect_lt(abs(rs$estimate + 2), 3 * rs$std_error)
  expect_true(rs$conf_low < -2 && rs$conf_high > -2)
  expect_lt(rs$std_error, 0.1)
  expect_lt(r$diagnostics$difference_p_value, 0.05)
  expect_lt(r$diagnostics$variance_p_boot, 0.01)
  expect_gt(r$diagnostics$effective_f, 10)
  expect_equal(r$diagnostics$n_events, length(s$events))
  expect_equal(r$diagnostics$n_control, length(s$events))
  expect_named(r$draws, "index")
  expect_equal(dim(r$draws$index), c(199L, 2L))
})

test_that("the Rigobon-Sack bootstrap is reproducible and leaves the RNG alone", {
  s <- rs_sim(n = 600)
  run <- function(...) es_market_response(s$data, s$events, "index", "rate", n_boot = 99, ...)
  set.seed(5)
  before <- .Random.seed
  a <- run(seed = 3)
  expect_identical(.Random.seed, before)
  expect_identical(a$estimates, run(seed = 3)$estimates)
  expect_false(identical(a$estimates$std_error, run(seed = 4)$estimates$std_error))
  run(seed = NULL)
  expect_false(identical(.Random.seed, before))
})

test_that("control windows: before the event window, offsets, dates or all quiet dates", {
  s <- rs_sim(n = 400, every = 20)
  ev <- s$events
  d <- s$data$date
  r3 <- es_market_response(s$data, ev, "index", "rate", window = c(-1, 1), n_boot = 99, seed = 1)
  ctl <- r3$windows$date[r3$windows$type == "control"]
  # the three days just before each three-day event window, centred on t - 3
  expect_equal(ctl, d[match(ev, d) - 3])
  at <- match(r3$windows$date, d)
  expect_equal(r3$windows$surprise, s$data$rate[at - 1] + s$data$rate[at] + s$data$rate[at + 1])

  r5 <- es_market_response(s$data, ev, "index", "rate", control = -(1:5), n_boot = 99, seed = 1)
  expect_equal(r5$diagnostics$n_control, 5 * length(ev))
  # offsets landing on another event or outside the data are dropped
  ro <- es_market_response(s$data, ev, "index", "rate", control = c(-1, 20), n_boot = 99, seed = 1)
  expect_equal(ro$diagnostics$n_control, length(ev))
  ro <- es_market_response(s$data, ev, "index", "rate", control = c(-1, -10), n_boot = 99, seed = 1)
  expect_equal(ro$diagnostics$n_control, 2 * length(ev) - 1)
  rd <- es_market_response(s$data, ev, "index", "rate", control = ev - 2, n_boot = 99, seed = 1)
  expect_equal(rd$windows$date[rd$windows$type == "control"], ev - 2)
  ra <- es_market_response(s$data, ev, "index", "rate", control = "all", n_boot = 99, seed = 1)
  expect_equal(ra$diagnostics$n_control, length(d) - length(ev))
  # with three-day windows "all" keeps non-overlapping windows clear of every event window
  ra3 <- es_market_response(s$data, ev, "index", "rate", window = c(-1, 1), control = "all", n_boot = 99, seed = 1)
  ca <- match(ra3$windows$date[ra3$windows$type == "control"], d)
  expect_true(all(diff(ca) >= 3))
  expect_false(any(outer(ca, match(ev, d), function(a, b) abs(a - b) <= 2)))
  # an event on a non-trading date moves to the next date
  gap <- s$data[-match(ev[2], d), ]
  expect_equal(es_market_response(gap, ev, "index", "rate", n_boot = 99, seed = 1)$diagnostics$n_events, length(ev))
})

test_that("es_market_response validates its input", {
  s <- rs_sim(n = 300, every = 20)
  ev <- data.frame(event_date = s$events, surprise = 1)
  expect_error(es_market_response(s$data, ev, "index", "surprise"), class = "eventstudyfin_error_missing_column")
  expect_error(es_market_response(s$data, ev, "index", "nope", method = "gkw"),
    class = "eventstudyfin_error_missing_column"
  )
  expect_error(es_market_response(s$data, c(s$events, s$events[1]), "index", "rate"),
    class = "eventstudyfin_error_duplicate"
  )
  expect_error(es_market_response(rbind(s$data, s$data), s$events, "index", "rate"), "one row per date")
  expect_error(es_market_response(s$data, s$events, "index", "rate", control = 0), "non-zero whole numbers")
  expect_error(es_market_response(s$data, s$events, "index", "rate", control = 1000),
    class = "eventstudyfin_error_no_events"
  )
  expect_error(es_market_response(s$data, s$events, "index", "rate", n_boot = 10), "n_boot")
  expect_error(es_market_response(s$data, s$events, "index", "rate", method = "ols"), "not a valid option")
})

test_that("GKW with one outcome is OLS plus the variance increase on event windows", {
  g <- gkw_sim(k = 1)
  m <- es_market_response(g$data, g$events, "y1", "surprise", method = "gkw")
  ye <- g$data$y1[g$on]
  yc <- g$data$y1[!g$on]
  ols <- lm(ye ~ g$events$surprise)
  u <- residuals(ols)
  rc <- yc - mean(yc)
  w_e <- mean(u^2)
  w_c <- mean(rc^2)
  est <- m$estimates
  gk <- est[est$estimator == "gkw", ]
  expect_equal(gk$estimate, c(unname(coef(ols)[2]), sqrt(w_e - w_c)), tolerance = 1e-8)
  expect_equal(m$diagnostics$noise_variance, w_c, tolerance = 1e-8)
  expect_equal(est$estimate[est$estimator == "ols"], gk$estimate[1])
  # QML errors: HC0 OLS for the slope, the delta method for the loading
  X <- cbind(1, g$events$surprise)
  B <- solve(crossprod(X))
  expect_equal(gk$std_error[1], sqrt((B %*% crossprod(X * u) %*% B)[2, 2]), tolerance = 1e-8)
  se_g <- sqrt(sum((u^2 - w_e)^2) / length(u)^2 + sum((rc^2 - w_c)^2) / length(rc)^2) / (2 * sqrt(w_e - w_c))
  expect_equal(gk$std_error[2], se_g, tolerance = 1e-6)
  expect_equal(m$diagnostics$n_control, sum(!g$on))
})

test_that("GKW: the EM estimates maximise the likelihood and recover the model", {
  g <- gkw_sim()
  m <- es_market_response(g$data, g$events, c("y1", "y2", "y3"), "surprise", method = "gkw")
  dg <- m$diagnostics
  expect_true(all(dg$converged))
  est <- m$estimates
  b <- est$estimate[est$estimator == "gkw" & est$term == "surprise"]
  lo <- est$estimate[est$term == "news"]
  # the measured-surprise slope is the OLS slope; the loadings are recovered
  expect_equal(b, est$estimate[est$estimator == "ols"], tolerance = 1e-6)
  expect_lt(max(abs(lo - c(2, 1.5, 1)) / est$std_error[est$term == "news"]), 3)
  expect_gt(cor(m$news$news, g$news), 0.9)
  expect_equal(m$news$date, g$events$event_date)
  expect_equal(dg$surprise_share + dg$news_share + dg$noise_share, rep(1, 3))

  # direct maximisation from another start reaches the same likelihood
  Y <- as.matrix(g$data[c(which(g$on), which(!g$on)), c("y1", "y2", "y3")])
  d <- rep(c(TRUE, FALSE), c(sum(g$on), sum(!g$on)))
  X <- cbind(1, as.numeric(d), c(g$events$surprise, rep(0, sum(!d))))
  nll <- function(p) -sum(gkw_loglik(Y, X, d, matrix(p[1:9], 3), p[10:12], exp(p[13:15])))
  op <- optim(c(rep(0, 9), rep(0.5, 3), rep(0, 3)), nll, method = "BFGS", control = list(maxit = 2000, reltol = 1e-14))
  expect_equal(-op$value, dg$log_lik[1], tolerance = 1e-9)
  expect_equal(abs(op$par[10:12]), lo, tolerance = 1e-4)
  expect_equal(exp(op$par[13:15]), dg$noise_variance, tolerance = 1e-4)
})

test_that("market-response results print, tidy and glance", {
  s <- rs_sim(n = 600)
  r <- es_market_response(s$data, s$events, "index", "rate", n_boot = 99, seed = 1)
  out <- capture.output(print(r))
  expect_match(out[1], "<es_market_response> Rigobon-Sack", fixed = TRUE)
  expect_match(out[3], "index: response", fixed = TRUE)
  expect_match(out[4], "effective F", fixed = TRUE)
  td <- tidy(r)
  expect_named(td, c(
    "outcome", "estimator", "term", "estimate", "std.error", "statistic", "p.value",
    "conf.low", "conf.high"
  ))
  expect_equal(td$estimator, c("rigobon_sack", "ols"))
  expect_equal(nrow(glance(r)), 1)
  expect_equal(glance(r)$method, "rigobon_sack")

  g <- gkw_sim(n = 600, k = 2)
  m <- es_market_response(g$data, g$events, c("y1", "y2"), "surprise", method = "gkw")
  out <- capture.output(print(m))
  expect_match(out[1], "GKW", fixed = TRUE)
  expect_match(out[3], "converged", fixed = TRUE)
  expect_match(out[5], "event-window variance", fixed = TRUE)
  expect_equal(tidy(m)$term, rep(c("surprise", "news", "surprise"), 2))
  expect_equal(glance(m)$outcome, c("y1", "y2"))
})
