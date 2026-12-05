d <- small_data(n = 6, seed = 3)

# Estimation rows (sorted, complete) and event rows of fitted event `id`.
event_rows <- function(d, id) {
  p <- as.data.frame(d$panel)
  p <- p[p$event_id == id, ]
  p <- p[order(p$event_time), ]
  list(est = p[p$window == "estimation" & !is.na(p$ret), ], evt = p[p$window == "event", ])
}

# Bivariate DCC(1,1)-GARCH(1,1) process with correlation target rho_bar.
sim_dcc <- function(n, a, b, rho_bar, seed, g1 = c(1e-5, 0.08, 0.9), g2 = c(4e-6, 0.1, 0.85)) {
  set.seed(seed)
  h <- u <- matrix(0, n, 2)
  h[1, ] <- c(g1[1] / (1 - g1[2] - g1[3]), g2[1] / (1 - g2[2] - g2[3]))
  Qb <- Q <- matrix(c(1, rho_bar, rho_bar, 1), 2)
  z <- c(0, 0)
  rho <- numeric(n)
  for (t in seq_len(n)) {
    if (t > 1) {
      h[t, ] <- c(g1[1], g2[1]) + c(g1[2], g2[2]) * u[t - 1, ]^2 + c(g1[3], g2[3]) * h[t - 1, ]
      Q <- (1 - a - b) * Qb + a * tcrossprod(z) + b * Q
    }
    R <- cov2cor(Q)
    rho[t] <- R[1, 2]
    z <- drop(t(chol(R)) %*% rnorm(2))
    u[t, ] <- z * sqrt(h[t, ])
  }
  list(u = u, h = h, rho = rho,
       data = data.frame(event_time = seq_len(n), ret = 3e-4 + u[, 1], market = 2e-4 + u[, 2]))
}

test_that("rolling model is OLS on the last `width` estimation days", {
  f <- es_fit(d, model = es_model_rolling(width = 60), quiet = TRUE)
  id <- f$params$event_id[1]
  r <- event_rows(d, id)
  m <- lm(ret ~ market, r$est[r$est$event_time > max(r$est$event_time) - 60, ])
  pr <- predict(m, r$evt, se.fit = TRUE)
  expect_equal(unlist(f$params[1, c("alpha", "beta_market")]), coef(m), ignore_attr = TRUE)
  expect_equal(f$params$sigma[1], summary(m)$sigma)
  expect_equal(f$params$df[1], 58)
  a <- f$ar[f$ar$event_id == id, ]
  expect_equal(a$expected[a$window == "event"], unname(pr$fit))
  # prediction-error variance uses the sub-sample's X'X
  expect_equal(a$var_ar[a$window == "event"], summary(m)$sigma^2 + unname(pr$se.fit)^2)
  # earlier estimation days get residuals from the same fitted model
  expect_equal(a$ar[a$window == "estimation"], unname(r$est$ret - predict(m, r$est)))
})

test_that("rolling beta path matches lm() on every window and feeds the summaries", {
  f <- es_fit(d, model = es_model_rolling(width = 60), quiet = TRUE)
  id <- f$params$event_id[1]
  est <- event_rows(d, id)$est
  b <- es_beta_path(f)
  expect_named(b, c("event_id", "firm", "event_time", "beta"))
  expect_equal(nrow(b), sum(f$params$n_estimation - 60 + 1))
  bp <- b[b$event_id == id, ]
  ref <- vapply(bp$event_time, function(t) {
    coef(lm(ret ~ market, est[est$event_time > t - 60 & est$event_time <= t, ]))[[2]]
  }, numeric(1))
  expect_equal(bp$beta, ref)
  expect_equal(bp$event_time[1], min(est$event_time) + 59)
  expect_equal(utils::tail(bp$beta, 1), f$params$beta_market[1])
  expect_equal(unlist(f$params[1, c("beta_mean", "beta_sd", "beta_min", "beta_max")]),
               c(mean(ref), sd(ref), min(ref), max(ref)), ignore_attr = TRUE)
  expect_error(es_beta_path(es_fit(d, quiet = TRUE)), "no beta path",
               class = "eventstudyfin_error_model")
})

test_that("Chow statistic equals the F test of a full interaction with lm()", {
  f <- es_fit(d, model = es_model_rolling(width = 60), quiet = TRUE)
  for (i in 1:2) {
    est <- event_rows(d, f$params$event_id[i])$est
    est$late <- est$event_time > max(est$event_time) - 60
    ref <- anova(lm(ret ~ market, est), lm(ret ~ market * late, est))
    expect_equal(f$params$chow_f[i], ref$F[2])
    expect_equal(f$params$chow_p[i], ref$`Pr(>F)`[2])
  }
  # no earlier days to compare with: no test
  short <- es_model_rolling(width = 200, min_obs = 30)$fit(est)
  expect_true(is.na(short$params$chow_f))
  expect_equal(short$coef, coef(lm(ret ~ market, est)), ignore_attr = TRUE)
})

test_that("rolling windows count days, need min_obs complete ones, and drop the event otherwise", {
  sim <- small_sim(n = 4, seed = 5)
  p <- as.data.frame(small_data(n = 4, seed = 5)$panel)
  id <- p$event_id[1]
  with_missing <- function(k) {
    days <- p$date[p$event_id == id & p$event_time %in% seq(-70, length.out = k)]
    r <- sim$returns
    r$ret[r$firm == p$firm[1] & r$date %in% days] <- NA
    es_data(r, sim$events, market = "mkt", estimation_window = c(-130, -11),
            event_window = c(-5, 10), min_estimation = 60, quiet = TRUE)
  }
  d20 <- with_missing(20)
  f <- es_fit(d20, model = es_model_rolling(width = 60, min_obs = 30), quiet = TRUE)
  est <- event_rows(d20, id)$est
  m <- lm(ret ~ market, est[est$event_time > -71, ])
  expect_equal(f$params$df[f$params$event_id == id], 38)
  expect_equal(f$params$beta_market[f$params$event_id == id], coef(m)[[2]])

  f35 <- es_fit(with_missing(35), model = es_model_rolling(width = 60, min_obs = 30), quiet = TRUE)
  expect_equal(f35$events$status[f35$events$event_id == id], "dropped")
  expect_match(f35$events$reason[f35$events$event_id == id], "25 complete days")
  expect_error(es_model_rolling(min_obs = 30)$fit(est[est$event_time > -40, ]),
               class = "eventstudyfin_error_model")

  expect_error(es_model_rolling(width = 20, min_obs = 30), "exceeds", class = "eventstudyfin_error")
  expect_error(es_model_rolling(width = 2), class = "eventstudyfin_error")
})

test_that("post-event estimation windows use the days nearest the event", {
  est <- event_rows(d, d$events$event_id[1])$est
  est$event_time <- est$event_time + 141L  # days 11..130
  f <- es_model_rolling(width = 60)$fit(est)
  expect_equal(f$coef, coef(lm(ret ~ market, est[est$event_time <= 70, ])), ignore_attr = TRUE)
  g <- es_model_dcc()$fit(est)
  fc <- dcc_forecast(g, -5:10)
  # long-run forecasts: one beta, positive residual variance
  expect_equal(fc$beta, rep(fc$beta[1], 16))
  expect_true(all(fc$h_resid > 0))
})

test_that("DCC QML recovers known a and b and tracks the true correlation", {
  s <- sim_dcc(2000, a = 0.05, b = 0.9, rho_bar = 0.5, seed = 1)
  f <- es_model_dcc()$fit(s$data)
  expect_lt(abs(f$params$dcc_a - 0.05), 0.03)
  expect_lt(abs(f$params$dcc_b - 0.9), 0.08)
  expect_gt(cor(f$dcc$rho[1:2000], s$rho), 0.9)
  expect_equal(f$params$market_arch, 0.1, tolerance = 0.3)
  expect_equal(f$params$market_garch, 0.85, tolerance = 0.1)
  expect_true(f$params$dcc_converged)
})

test_that("DCC recursion and likelihood match an explicit matrix loop", {
  s <- sim_dcc(400, a = 0.06, b = 0.88, rho_bar = 0.4, seed = 2)
  z <- s$u / sqrt(s$h)
  Qb <- cov2cor(crossprod(z))
  loop <- function(a, b) {
    Q <- Qb
    ll <- 0
    rho <- numeric(nrow(z))
    for (t in seq_len(nrow(z))) {
      if (t > 1) Q <- (1 - a - b) * Qb + a * tcrossprod(z[t - 1, ]) + b * Q
      R <- cov2cor(Q)
      rho[t] <- R[1, 2]
      ll <- ll + 0.5 * (log(det(R)) + drop(z[t, ] %*% solve(R, z[t, ])) - sum(z[t, ]^2))
    }
    list(nll = ll, rho = rho)
  }
  ref <- loop(0.06, 0.88)
  rho <- dcc_rho(0.06, 0.88, z, Qb[1, 2])
  expect_equal(rho[1:400], ref$rho)
  expect_equal(dcc_nll(rho[1:400], z) - sum(z^2) / 2, ref$nll)
  # the QML estimate is a maximum of the explicit likelihood
  est <- fit_dcc(z)
  at <- loop(est$a, est$b)$nll
  for (dv in list(c(0.01, 0), c(-0.01, 0), c(0, 0.01), c(0, -0.01))) {
    expect_lt(at, loop(est$a + dv[1], est$b + dv[2])$nll)
  }
})

test_that("DCC with a constant correlation leaves beta near OLS", {
  set.seed(3)
  m <- rnorm(1000, sd = 0.01)
  x <- 0.8 * m + rnorm(1000, sd = 0.015)
  f <- es_model_dcc()$fit(data.frame(event_time = 1:1000, ret = x, market = m))
  # this seed finds spurious dynamics (a = 0.065), yet the beta stays centred
  # on OLS and its forecasts revert there
  ols <- coef(lm(x ~ m))[[2]]
  expect_lt(abs(f$params$beta_mean - ols), 0.01)
  expect_lt(abs(dcc_forecast(f, 1100)$beta - ols), 0.01)
})

test_that("DCC with constant variances and correlation is the OLS market model", {
  local_mocked_bindings(
    fit_garch = function(e, variance) {
      v <- mean(e^2)
      list(garch_par = c(v, 0, 0), variance = "garch", h_last = v, e_last = e[length(e)],
           persistence = 0,
           params = list(omega = v, arch = 0, gamma = 0, garch = 0, persistence = 0))
    },
    dcc_nll = function(rho, z) NaN
  )
  f <- suppressWarnings(es_fit(d, model = es_model_dcc(), quiet = TRUE),
                        classes = "eventstudyfin_warning_dcc_fallback")
  mm <- es_fit(d, quiet = TRUE)
  expect_equal(f$params$beta_market, mm$params$beta_market)
  expect_equal(f$params$alpha, mm$params$alpha)
  expect_equal(f$ar$expected, mm$ar$expected)
})

test_that("DCC event-window forecasts follow the GARCH and Engle-Sheppard formulas", {
  f <- es_fit(d, model = es_model_dcc(), quiet = TRUE)
  p <- f$params[1, ]
  r <- event_rows(d, p$event_id)
  n <- nrow(r$est)
  mu <- c(mean(r$est$ret), mean(r$est$market))
  u <- cbind(r$est$ret - mu[1], r$est$market - mu[2])
  garch_h <- function(x, w, a, b) {
    h <- mean(x^2)
    for (t in seq_along(x)) h[t + 1] <- w + a * x[t]^2 + b * h[t]
    h
  }
  h <- cbind(garch_h(u[, 1], p$firm_omega, p$firm_arch, p$firm_garch),
             garch_h(u[, 2], p$market_omega, p$market_arch, p$market_garch))
  z <- u / sqrt(h[1:n, ])
  Qb <- Q <- cov2cor(crossprod(z))
  rho_t <- numeric(n)
  for (t in seq_len(n)) {
    rho_t[t] <- cov2cor(Q)[1, 2]
    Q <- (1 - p$dcc_a - p$dcc_b) * Qb + p$dcc_a * tcrossprod(z[t, ]) + p$dcc_b * Q
  }
  beta_t <- rho_t * sqrt(h[1:n, 1] / h[1:n, 2])
  e <- u[, 1] - beta_t * u[, 2]
  a <- f$ar[f$ar$event_id == p$event_id, ]
  expect_equal(a$ar[a$window == "estimation"], e)
  expect_equal(p$sigma, sqrt(sum(e^2) / (n - 2)))
  expect_equal(p$df, n - 2)
  expect_equal(p$beta_last, beta_t[n])

  k <- r$evt$event_time - max(r$est$event_time)
  ahead <- function(h1, w, pers) w / (1 - pers) + pers^(k - 1) * (h1 - w / (1 - pers))
  H1 <- ahead(h[n + 1, 1], p$firm_omega, p$firm_persistence)
  H2 <- ahead(h[n + 1, 2], p$market_omega, p$market_persistence)
  rho1 <- cov2cor(Q)[1, 2]
  rho <- Qb[1, 2] + (p$dcc_a + p$dcc_b)^(k - 1) * (rho1 - Qb[1, 2])
  beta <- rho * sqrt(H1 / H2)
  expect_equal(p$beta_market, rho1 * sqrt(h[n + 1, 1] / h[n + 1, 2]))
  expect_equal(a$expected[a$window == "event"], mu[1] + beta * (r$evt$market - mu[2]))
  X0 <- cbind(1, r$evt$market)
  est_err <- rowSums((X0 %*% solve(crossprod(cbind(1, r$est$market)))) * X0)
  # residual (not total) variance of the firm, forecast day by day
  expect_equal(a$var_ar[a$window == "event"], H1 * (1 - rho^2) + p$sigma^2 * est_err)
})

test_that("DCC residual variance is positive and forecast_cov is positive definite", {
  f <- es_fit(d, model = es_model_dcc(), quiet = TRUE)
  expect_true(all(f$ar$var_ar > 0))
  L <- diff(d$spec$event_window) + 1
  for (C in f$cov) {
    expect_equal(dim(C), c(L, L))
    expect_true(all(eigen(C, symmetric = TRUE, only.values = TRUE)$values > 0))
  }
  g <- es_model_dcc()$fit(event_rows(d, f$params$event_id[1])$est)
  expect_true(all(abs(g$dcc$rho) < 1))
  expect_true(all(dcc_forecast(g, g$last_time + c(1:500, Inf))$h_resid > 0))
  expect_equal(nrow(es_beta_path(f)), sum(f$params$n_estimation))
})

test_that("DCC falls back to a constant correlation with a warning when QML fails", {
  local_mocked_bindings(dcc_nll = function(rho, z) NaN)
  n_warn <- 0
  f <- withCallingHandlers(
    es_fit(d, model = es_model_dcc(), quiet = TRUE),
    eventstudyfin_warning_dcc_fallback = function(w) {
      n_warn <<- n_warn + 1
      invokeRestart("muffleWarning")
    }
  )
  expect_equal(n_warn, nrow(f$params))
  expect_true(all(f$params$dcc_a == 0 & f$params$dcc_b == 0 & !f$params$dcc_converged))
  expect_true(all(is.finite(f$ar$var_ar)))
})

test_that("DCC GARCH legs agree with rugarch's sGARCH(1,1)", {
  skip_if_not_installed("rugarch")
  s <- sim_dcc(1500, a = 0.04, b = 0.9, rho_bar = 0.6, seed = 4)
  f <- es_model_dcc()$fit(s$data)
  spec <- rugarch::ugarchspec(
    variance.model = list(model = "sGARCH", garchOrder = c(1, 1), variance.targeting = TRUE),
    mean.model = list(armaOrder = c(0, 0), include.mean = FALSE))
  for (leg in c("firm", "market")) {
    x <- s$data[[if (leg == "firm") "ret" else "market"]]
    ref <- rugarch::coef(rugarch::ugarchfit(spec, x - mean(x), solver = "hybrid"))
    expect_equal(unlist(f$params[paste0(leg, c("_omega", "_arch", "_garch"))]),
                 ref[c("omega", "alpha1", "beta1")], tolerance = 0.02, ignore_attr = TRUE)
  }
})

test_that("both models run through es_fit() and es_test()", {
  n_ok <- nrow(es_fit(d, quiet = TRUE)$params)
  for (m in list(es_model_rolling(), es_model_dcc())) {
    f <- es_fit(d, model = m, quiet = TRUE)
    expect_equal(nrow(f$params), n_ok)
    tt <- es_test(f, window = list(c(0, 0), c(-1, 1)))
    expect_true(all(is.finite(tt$statistic)))
    expect_true(all(is.finite(es_car(f)$var_car)))
  }
})
