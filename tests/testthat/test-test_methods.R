# Every statistic is recomputed here from scratch with base R (lm(),
# predict(se.fit = TRUE), rank()), independently of the package internals.

hand_car_inputs <- function(d, window) {
  ids <- d$events$event_id[d$events$status == "ok"]
  out <- lapply(ids, function(id) {
    h <- hand_market_model(d, id)
    inw <- h$evt$event_time >= window[1] & h$evt$event_time <= window[2]
    X0 <- h$X0[inw, , drop = FALSE]
    L <- sum(inw)
    car <- sum(h$ar[inw])
    # MacKinlay (1997) eq. 13: var(CAR) = sigma^2 (L + 1' X0 (X'X)^-1 X0' 1)
    v <- h$sigma^2 * (L + sum(X0 %*% h$XtX_inv %*% t(X0)))
    list(
      id = id, car = car, scar = car / sqrt(v), df = h$n - 2, resid = residuals(h$model),
      est_time = h$est$event_time, est_date = h$est$date, sigma = h$sigma,
      ar_event = unname(h$ar), event_time = h$evt$event_time
    )
  })
  out
}

test_that("CAR, its variance and SCAR match MacKinlay (1997)", {
  d <- small_data()
  f <- es_fit(d)
  for (w in list(c(0, 0), c(-1, 1), c(-5, 10))) {
    hc <- hand_car_inputs(d, w)
    car <- es_car(f, w)
    expect_equal(car$car, vapply(hc, `[[`, 0, "car"), tolerance = 1e-12)
    expect_equal(car$scar, vapply(hc, `[[`, 0, "scar"), tolerance = 1e-10)
  }
})

test_that("cross-sectional t, sign and skewness-adjusted t", {
  d <- small_data(n = 25, sim_args = list(abnormal = 0.01))
  f <- es_fit(d)
  car <- vapply(hand_car_inputs(d, c(-1, 1)), `[[`, 0, "car")
  tt <- es_test(f, c("t", "sign", "skew_adj_t"), window = c(-1, 1))
  ref <- t.test(car)
  expect_equal(tt$statistic[1], unname(ref$statistic), tolerance = 1e-12)
  expect_equal(tt$p_value[1], ref$p.value, tolerance = 1e-12)
  n <- length(car)
  expect_equal(tt$statistic[2], (sum(car > 0) - n / 2) / sqrt(n / 4))
  S <- mean(car) / sd(car)
  g <- mean((car - mean(car))^3) / sd(car)^3
  expect_equal(tt$statistic[3], sqrt(n) * (S + g * S^2 / 3 + g / (6 * n)), tolerance = 1e-12)
  expect_equal(tt$estimate, rep(mean(car), 3))
})

test_that("Patell (1976) and BMP (1991)", {
  d <- small_data(n = 20, sim_args = list(abnormal = 0.01))
  f <- es_fit(d)
  for (w in list(c(0, 0), c(-1, 2))) {
    hc <- hand_car_inputs(d, w)
    scar <- vapply(hc, `[[`, 0, "scar")
    df <- vapply(hc, `[[`, 0, "df")
    tt <- es_test(f, c("patell", "bmp"), window = w)
    expect_equal(tt$statistic[1], sum(scar) / sqrt(sum(df / (df - 2))), tolerance = 1e-10)
    expect_equal(tt$statistic[2], mean(scar) / (sd(scar) / sqrt(length(scar))),
      tolerance = 1e-10
    )
    expect_equal(tt$df[2], length(scar) - 1)
  }
})

test_that("Kolari-Pynnonen (2010) adjustment uses the mean residual correlation", {
  d <- small_data(n = 15, sim_args = list(clustered = TRUE, cross_correlation = 0.3))
  f <- es_fit(d)
  hc <- hand_car_inputs(d, c(-1, 1))
  R <- cor(sapply(hc, `[[`, "resid"))
  rbar <- mean(R[upper.tri(R)])
  expect_equal(residual_correlation(f), rbar, tolerance = 1e-12)
  expect_gt(rbar, 0.15)
  scar <- vapply(hc, `[[`, 0, "scar")
  n <- length(scar)
  bmp <- mean(scar) / (sd(scar) / sqrt(n))
  tt <- es_test(f, "kp", window = c(-1, 1))
  expect_equal(tt$statistic, bmp * sqrt((1 - rbar) / (1 + (n - 1) * rbar)), tolerance = 1e-10)
  # with dispersed event dates the estimation windows barely overlap
  d2 <- small_data(n = 15)
  expect_lt(abs(residual_correlation(es_fit(d2))), 0.05)
})

test_that("Brown-Warner crude dependence adjustment", {
  d <- small_data(n = 15)
  f <- es_fit(d)
  hc <- hand_car_inputs(d, c(-1, 1))
  est <- do.call(rbind, lapply(hc, function(h) data.frame(t = h$est_time, e = h$resid)))
  aar <- tapply(est$e, est$t, mean)
  caar <- mean(vapply(hc, `[[`, 0, "car"))
  tt <- es_test(f, "crude", window = c(-1, 1))
  expect_equal(tt$statistic, caar / (sqrt(3) * sd(aar)), tolerance = 1e-10)
  expect_equal(tt$df, length(aar) - 1)
})

test_that("Corrado (1989) rank test with Corrado-Zivney ranks", {
  d <- small_data(n = 15, sim_args = list(abnormal = 0.02))
  f <- es_fit(d)
  hc <- hand_car_inputs(d, c(0, 0))
  U <- do.call(rbind, lapply(hc, function(h) {
    a <- c(h$resid, h$ar_event)
    tt <- c(h$est_time, h$event_time)
    data.frame(t = tt, u = rank(a) / (length(a) + 1) - 0.5)
  }))
  ub <- tapply(U$u, U$t, mean)
  S <- sqrt(mean(ub^2))
  tt <- es_test(f, "corrado", window = c(0, 0))
  expect_equal(tt$statistic, ub[["0"]] / S, tolerance = 1e-12)
  tt3 <- es_test(f, "corrado", window = c(-1, 1))
  expect_equal(tt3$statistic, sum(ub[c("-1", "0", "1")]) / (sqrt(3) * S), tolerance = 1e-12)
})

test_that("Cowan (1992) generalized sign test", {
  d <- small_data(n = 30, sim_args = list(abnormal = 0.01))
  f <- es_fit(d)
  hc <- hand_car_inputs(d, c(-1, 1))
  p <- mean(vapply(hc, function(h) mean(h$resid > 0), 0))
  car <- vapply(hc, `[[`, 0, "car")
  n <- length(car)
  tt <- es_test(f, "gen_sign", window = c(-1, 1))
  expect_equal(tt$statistic, (sum(car > 0) - n * p) / sqrt(n * p * (1 - p)), tolerance = 1e-12)
})

test_that("Kolari-Pynnonen (2011) generalized rank test", {
  d <- small_data(n = 20, sim_args = list(abnormal = 0.015, abnormal_window = c(0, 1)))
  f <- es_fit(d)
  hc <- hand_car_inputs(d, c(0, 1))
  scar <- vapply(hc, `[[`, 0, "scar")
  g0 <- scar / sd(scar)
  U <- do.call(rbind, lapply(seq_along(hc), function(i) {
    h <- hc[[i]]
    g <- c(h$resid / h$sigma, g0[i])
    data.frame(t = c(h$est_time, 999L), u = rank(g) / (length(g) + 1) - 0.5)
  }))
  ub <- tapply(U$u, U$t, mean)
  Tn <- length(ub)
  S <- sqrt(mean(ub^2)) # balanced panel: N_t / N = 1
  Z <- ub[["999"]] / S
  tg <- Z * sqrt((Tn - 2) / (Tn - 1 - Z^2))
  tt <- es_test(f, "grank", window = c(0, 1))
  expect_equal(tt$statistic, tg, tolerance = 1e-12)
  expect_equal(tt$df, Tn - 2)
  expect_equal(tt$distribution, "t")
})

test_that("custom test methods and test registry", {
  f <- es_fit(small_data())
  med <- es_test_method("median_z", function(ctx) {
    list(statistic = median(ctx$values) / mad(ctx$values), distribution = "normal")
  }, measures = c("car", "bhar"))
  tt <- es_test(f, list(med, "t"))
  expect_equal(tt$test, c("median_z", "t"))
  car <- es_car(f)$car
  expect_equal(tt$statistic[1], median(car) / mad(car))
  on.exit(es_unregister("median_z", "test"))
  es_register_test(med)
  expect_true("median_z" %in% es_list_tests()$name)
  expect_equal(es_test(f, "median_z")$statistic, tt$statistic[1])
  expect_error(es_register_test(es_test_method("t", function(ctx) NULL)),
    class = "eventstudyfin_error_registry"
  )
  bad <- es_test_method("bad", function(ctx) list(statistic = 1, distribution = "cauchy"))
  expect_error(es_test(f, list(bad)), class = "eventstudyfin_error_test")
  bad2 <- es_test_method("bad2", function(ctx) list(statistic = 1, distribution = "t"))
  expect_error(es_test(f, list(bad2)), class = "eventstudyfin_error_test")
})

test_that("tests are well sized under the null (light Monte Carlo)", {
  skip_on_cran()
  bw <- es_brown_warner(
    n_sims = 60, n_events = 30, abnormal = 0,
    test = c("t", "patell", "bmp", "corrado", "gen_sign", "grank"),
    estimation_window = c(-130, -11), event_window = c(-5, 5),
    seed = 11
  )
  rr <- bw$summary$rejection_rate
  # 60 replications: nominal 5% has a Monte Carlo sd of about 2.8%
  expect_true(all(rr <= 0.15))
  bw1 <- es_brown_warner(
    n_sims = 30, n_events = 30, abnormal = 0.02,
    test = c("t", "bmp"), estimation_window = c(-130, -11),
    event_window = c(-5, 5), seed = 12
  )
  expect_true(all(bw1$summary$rejection_rate > 0.8))
})

test_that("KP correlation uses calendar dates for partially clustered samples", {
  # dispersed event dates: estimation windows overlap only partly
  s <- es_simulate(
    n_events = 8, cross_correlation = 0.4, seed = 8,
    pre_days = 140, post_days = 20
  )
  d <- es_data(s$returns, s$events,
    market = "mkt", estimation_window = c(-130, -11),
    event_window = c(-5, 5), min_estimation = 60, quiet = TRUE
  )
  f <- es_fit(d)
  est <- f$ar[f$ar$window == "estimation" & !is.na(f$ar$ar), ]
  ids <- f$params$event_id
  tot <- 0
  shared <- c()
  for (a in ids) {
    for (b in ids) {
      if (a != b) {
        z <- merge(est[est$event_id == a, c("date", "ar")],
          est[est$event_id == b, c("date", "ar")],
          by = "date"
        )
        shared <- c(shared, nrow(z))
        if (nrow(z) >= 30) tot <- tot + cor(z$ar.x, z$ar.y)
      }
    }
  }
  expect_true(any(shared > 0 & shared < 120)) # genuinely partial overlap
  n <- length(ids)
  expect_equal(residual_correlation(f), tot / (n * (n - 1)), tolerance = 1e-10)
  # relative-day alignment would differ
  expect_gt(residual_correlation(f), 0.05)
  expect_warning(residual_correlation(f, min_overlap = 500),
    class = "eventstudyfin_warning_min_overlap"
  )
})

test_that("KP statistic is NA with a warning when the adjustment is undefined", {
  set.seed(1)
  n_t <- 160
  tt <- -150:9
  mkt <- rnorm(n_t, 0, 0.01)
  e <- rnorm(n_t, 0, 0.01)
  et <- data.frame(
    firm = rep(c("A", "B"), each = n_t), event_time = rep(tt, 2),
    ret = c(mkt + e, mkt - e), mkt = rep(mkt, 2)
  )
  d <- es_data(et,
    event_time = "event_time", market = "mkt",
    estimation_window = c(-150, -11), event_window = c(-5, 9),
    min_estimation = 60, quiet = TRUE
  )
  f <- es_fit(d)
  expect_lt(residual_correlation(f), -0.99)
  expect_warning(res <- es_test(f, "kp", window = c(0, 0)),
    class = "eventstudyfin_warning_kp_undefined"
  )
  expect_true(is.na(res$statistic))
})

test_that("Corrado and grank weight days by N_t on unbalanced data", {
  s <- small_sim(n = 12, abnormal = 0.01)
  r <- s$returns
  set.seed(3)
  r$ret[sample(nrow(r), 300)] <- NA # holes, mostly in estimation windows
  d <- es_data(r, s$events,
    market = "mkt", estimation_window = c(-130, -11),
    event_window = c(-5, 10), min_estimation = 60, max_missing_event = 16,
    quiet = TRUE
  )
  f <- es_fit(d)
  ok0 <- es_car(f, c(0, 0))
  ids0 <- ok0$event_id[!is.na(ok0$scar)]
  ar <- f$ar[!is.na(f$ar$ar) & f$ar$event_id %in% ids0, ]
  N <- length(unique(ar$event_id))
  U <- ave(ar$ar, ar$event_id, FUN = function(a) rank(a) / (length(a) + 1) - 0.5)
  ub <- tapply(U, ar$event_time, mean)
  nt <- tapply(U, ar$event_time, length)
  expect_true(any(nt < N))
  S <- sqrt(mean((nt / N) * ub^2))
  expect_equal(es_test(f, "corrado", window = c(0, 0))$statistic, ub[["0"]] / S,
    tolerance = 1e-12
  )

  car <- es_car(f, c(0, 1))
  car <- car[!is.na(car$scar), ]
  g0 <- car$scar / sd(car$scar)
  est <- f$ar[f$ar$window == "estimation" & !is.na(f$ar$ar) & f$ar$event_id %in% car$event_id, ]
  all <- rbind(
    data.frame(id = est$event_id, t = est$event_time, g = est$sar),
    data.frame(id = car$event_id, t = 999L, g = g0)
  )
  all$u <- ave(all$g, all$id, FUN = function(a) rank(a) / (length(a) + 1) - 0.5)
  ub2 <- tapply(all$u, all$t, mean)
  nt2 <- tapply(all$u, all$t, length)
  expect_true(any(nt2 < nrow(car)))
  Tn <- length(ub2)
  S2 <- sqrt(sum((nt2 / nrow(car)) * ub2^2) / Tn)
  Z <- ub2[["999"]] / S2
  expect_equal(es_test(f, "grank", window = c(0, 1))$statistic,
    Z * sqrt((Tn - 2) / (Tn - 1 - Z^2)),
    tolerance = 1e-12
  )
})

test_that("the crude test is not defined when every AAR is zero by construction", {
  s <- es_simulate(n_events = 10, seed = 2, pre_days = 300, post_days = 60, clustered = TRUE)
  ew <- aggregate(ret ~ date, s$returns, mean)
  names(ew)[2] <- "ew"
  d <- es_data(s$returns, s$events,
    market_data = ew, market = "ew", estimation_window = c(-130, -11),
    event_window = c(-5, 10), min_estimation = 60, quiet = TRUE
  )
  tt <- es_test(es_fit(d, "market_adjusted"), c("crude", "t"), window = c(0, 3))
  expect_lt(abs(tt$estimate[1]), 1e-12)
  expect_true(is.na(tt$statistic[tt$test == "crude"]))
  expect_false(is.na(tt$statistic[tt$test == "t"]))
})

test_that("grank is not defined for one event", {
  s <- es_simulate(n_events = 1, seed = 5, pre_days = 400, post_days = 60)
  d <- es_data(s$returns, s$events,
    market = "mkt", estimation_window = c(-130, -11),
    event_window = c(-5, 10), min_estimation = 60, quiet = TRUE
  )
  tt <- es_test(es_fit(d), c("grank", "grank_z"), window = c(0, 1))
  expect_true(all(is.na(tt$statistic) & is.na(tt$p_value)))
})

test_that("date-portfolio test: equals crude for one date, hand computation for several", {
  d <- es_data(sim_returns, sim_events, market = "mkt", rf = "rf", quiet = TRUE)
  f <- es_fit(d, quiet = TRUE)
  one <- sim_events
  one$event_date <- one$event_date[1]
  f1 <- es_fit(es_data(sim_returns, one, market = "mkt", quiet = TRUE), quiet = TRUE)
  r1 <- es_test(f1, test = c("crude", "date_portfolio"), window = c(-1, 1))
  expect_equal(r1$statistic[2], r1$statistic[1])
  expect_equal(r1$df[2], r1$df[1])

  r <- es_test(f, test = "date_portfolio", window = c(-1, 1))
  car <- es_car(f, window = c(-1, 1))
  g <- format(f$events$trading_date[match(car$event_id, f$events$event_id)])
  est <- f$ar[f$ar$window == "estimation", ]
  per <- sapply(split(seq_len(nrow(car)), g), function(ix) {
    p <- tapply(
      est$ar[est$event_id %in% car$event_id[ix]],
      est$event_time[est$event_id %in% car$event_id[ix]], mean
    )
    c(mean(car$car[ix]) / (sqrt(3) * sd(p)), length(p) - 1)
  })
  expect_equal(r$statistic, sum(per[1, ]) / sqrt(sum(per[2, ] / (per[2, ] - 2))))
  expect_equal(r$distribution, "normal")
  # the event-time layout has no dates to group by
  ft <- es_fit(es_data(sim_event_time, event_time = "event_time", market = "mkt", quiet = TRUE), quiet = TRUE)
  expect_error(es_test(ft, test = "date_portfolio", window = c(-1, 1)), class = "eventstudyfin_error_test")
})

test_that("Corrado rank averages over the firms present each day (estudy2 inflates by N/N_t)", {
  d <- es_data(sim_returns, sim_events, market = "mkt", rf = "rf", quiet = TRUE)
  f <- es_fit(d, quiet = TRUE)
  f2 <- f
  set.seed(5)
  f2$ar$ar[sample(nrow(f2$ar), 400)] <- NA
  r <- es_test(f2, test = "corrado", window = c(-1, 1))
  a <- f2$ar[!is.na(f2$ar$ar), ]
  U <- ave(a$ar, a$event_id, FUN = function(x) rank(x) / (length(x) + 1) - 0.5)
  Ub <- tapply(U, a$event_time, mean)
  Nt <- tapply(U, a$event_time, length)
  S <- sqrt(mean(Nt / length(unique(a$event_id)) * Ub^2))
  inw <- as.integer(names(Ub)) %in% -1:1
  expect_equal(r$statistic, sum(Ub[inw]) / (sqrt(3) * S))
})

test_that("Dutta et al. statistic: pooled ASR with two-way clustered SE", {
  d <- es_data(sim_returns, sim_events[1:10, ], market = "mkt", event_window = c(-10, 20), quiet = TRUE)
  f <- es_fit(d, quiet = TRUE)
  w <- c(0, 20)
  r <- es_test(f, test = "dutta", window = w)
  a <- f$ar[f$ar$window == "event" & f$ar$event_time >= 0 & !is.na(f$ar$ret), ]
  sc <- function(x) x / ave(x, a$event_id, FUN = sd)
  asr <- sc(log1p(a$ret)) - sc(log1p(a$expected))
  expect_equal(r$estimate, mean(asr))
  skip_if_not_installed("sandwich")
  m <- lm(asr ~ 1)
  v <- sandwich::vcovCL(m, cluster = data.frame(format(a$date), a$firm), type = "HC1")
  expect_equal(r$statistic, unname(coef(m) / sqrt(v[1, 1])))
})

test_that("standardised tests are invariant to the scale of returns", {
  et_data <- function(et) {
    es_data(et,
      event_time = "event_time", event_id = "event_id", market = "mkt",
      estimation_window = c(-250, -11), event_window = c(-10, 10), quiet = TRUE
    )
  }
  tests <- c("t", "patell", "bmp", "kp", "corrado", "gen_sign", "grank")
  # EventStudy issue #6 standardised by sqrt(sigma) instead of sigma.
  et <- sim_event_time
  et$event_id <- et$firm
  big <- et
  big[c("ret", "mkt")] <- 3 * big[c("ret", "mkt")]
  a <- es_test(es_fit(et_data(et), quiet = TRUE), test = tests)
  b <- es_test(es_fit(et_data(big), quiet = TRUE), test = tests)
  expect_equal(b$statistic, a$statistic)
  expect_equal(b$estimate, 3 * a$estimate)
})

test_that("Kolari-Pynnonen correlation averages off-diagonal pairs only", {
  et_data <- function(et) {
    es_data(et,
      event_time = "event_time", event_id = "event_id", market = "mkt",
      estimation_window = c(-250, -11), event_window = c(-10, 10), quiet = TRUE
    )
  }
  # eventstudy2 (Stata) counted the i = j diagonal, overstating correlation.
  et <- sim_event_time[sim_event_time$firm %in% c("F001", "F002", "F003"), ]
  et$event_id <- et$firm
  fit <- es_fit(et_data(et), quiet = TRUE)
  est <- fit$ar[fit$ar$window == "estimation", ]
  m <- tapply(est$ar, list(est$event_time, est$event_id), sum)
  C <- stats::cor(m, use = "pairwise.complete.obs")
  expect_equal(residual_correlation(fit), mean(C[upper.tri(C)]))
})

test_that("ranks and signs are formed per event, not per firm", {
  et_data <- function(et) {
    es_data(et,
      event_time = "event_time", event_id = "event_id", market = "mkt",
      estimation_window = c(-250, -11), event_window = c(-10, 10), quiet = TRUE
    )
  }
  # EventStudy 0.66.0 fixed rank and generalized-sign tests grouped by firm.
  et <- sim_event_time
  et$event_id <- et$firm
  one <- et
  one$firm <- "F001"
  a <- es_test(es_fit(et_data(et), quiet = TRUE), test = c("corrado", "gen_sign", "grank"))
  b <- es_test(es_fit(et_data(one), quiet = TRUE), test = c("corrado", "gen_sign", "grank"))
  expect_equal(b$statistic, a$statistic)
})

test_that("Wilcoxon signed-rank matches wilcox.test", {
  fit <- es_fit(small_data(n = 30, seed = 3), quiet = TRUE)
  w <- c(-1, 1)
  one <- function(test, ...) es_test(fit, test = test, window = w, ...)
  car <- es_car(fit, w)$car
  r <- one("wilcoxon")
  ref <- stats::wilcox.test(car, exact = FALSE, correct = FALSE)
  expect_equal(r$p_value, ref$p.value)
  expect_equal(r$estimate, stats::median(car))
  expect_error(es_test(fit, test = "wilcoxon", measure = "bhar", window = c(0, 5)), NA)
})

test_that("adjusted Patell scales Patell by the correlation factor", {
  fit <- es_fit(small_data(n = 30, seed = 3), quiet = TRUE)
  w <- c(-1, 1)
  one <- function(test, ...) es_test(fit, test = test, window = w, ...)
  p <- one("patell")$statistic
  r <- residual_correlation(fit)
  expect_equal(one("adj_patell")$statistic, p / sqrt(1 + (nrow(fit$params) - 1) * r))
})

test_that("Corrado-Zivney sign test (hand computation)", {
  fit <- es_fit(small_data(n = 30, seed = 3), quiet = TRUE)
  w <- c(-1, 1)
  one <- function(test, ...) es_test(fit, test = test, window = w, ...)
  ar <- fit$ar[!is.na(fit$ar$ar), ]
  ar$G <- stats::ave(ar$ar, ar$event_id, FUN = function(a) sign(rank(a) / (length(a) + 1) - 0.5))
  Gbar <- tapply(ar$G, ar$event_time, mean)
  Nt <- tapply(ar$G, ar$event_time, length)
  S <- sqrt(mean(Nt / nrow(fit$params) * Gbar^2))
  inw <- as.integer(names(Gbar)) %in% (-1:1)
  expect_equal(one("cz_sign")$statistic, sum(Gbar[inw]) / (sqrt(3) * S))
})

test_that("Hall (1992) skewness-corrected statistic (hand computation)", {
  fit <- es_fit(small_data(n = 30, seed = 3), quiet = TRUE)
  w <- c(-1, 1)
  one <- function(test, ...) es_test(fit, test = test, window = w, ...)
  x <- es_car(fit, w)$car
  n <- length(x)
  S <- mean(x) / sd(x)
  g <- n / ((n - 1) * (n - 2)) * sum((x - mean(x))^3) / sd(x)^3
  expect_equal(one("hall")$statistic, sqrt(n) * (S + g * S^2 / 3 + g^2 * S^3 / 27 + g / (6 * n)))
})

test_that("permutation test is reproducible and agrees with the t test", {
  fit <- es_fit(small_data(n = 30, seed = 3), quiet = TRUE)
  w <- c(-1, 1)
  one <- function(test, ...) es_test(fit, test = test, window = w, ...)
  a <- one("permutation")
  expect_identical(a$statistic, one("permutation")$statistic)
  expect_equal(a$p_value, one("t")$p_value, tolerance = 0.03)
  set.seed(5)
  before <- .Random.seed
  es_test(fit, test = es_test_permutation(n_perm = 199, seed = 9), window = w)
  expect_identical(.Random.seed, before)
  g <- es_test(fit, test = "permutation", window = w, alternative = "greater")$p_value
  l <- es_test(fit, test = "permutation", window = w, alternative = "less")$p_value
  expect_equal(g + l, 1, tolerance = 0.01)
})

test_that("es_test_permutation keeps the pre-1.0 B argument working", {
  lifecycle::expect_deprecated(m <- es_test_permutation(B = 199))
  expect_equal(m$name, es_test_permutation(n_perm = 199)$name)
})

test_that("new tests are registered", {
  added <- c("adj_patell", "cz_sign", "wilcoxon", "hall", "permutation")
  expect_true(all(added %in% es_list_tests()$name))
})

test_that("grank_z is the Z behind the GRANK-T statistic", {
  fit <- es_fit(small_data(), quiet = TRUE)
  r <- es_test(fit, test = c("grank", "grank_z"), window = c(-1, 1))
  z <- r$statistic[r$test == "grank_z"]
  Tn <- r$df[r$test == "grank"] + 2
  expect_equal(z * sqrt((Tn - 2) / (Tn - 1 - z^2)), r$statistic[r$test == "grank"], tolerance = 1e-10)
  expect_equal(r$distribution[r$test == "grank_z"], "normal")
})

test_that("pw is the precision-weighted CAAR over its cross-sectional SE", {
  fit <- es_fit(small_data(), quiet = TRUE)
  car <- es_car(fit, window = c(-1, 1))
  w <- (1 / car$var_car) / sum(1 / car$var_car)
  est <- sum(w * car$car)
  se <- sqrt(nrow(car) / (nrow(car) - 1) * sum(w^2 * (car$car - est)^2))
  r <- es_test(fit, test = "pw", window = c(-1, 1))
  expect_equal(r$estimate, est, tolerance = 1e-12)
  expect_equal(r$statistic, est / se, tolerance = 1e-10)
})

test_that("egls and egls_z are the Sanders-Robins EGLS mean tests", {
  fit <- es_fit(small_data(), quiet = TRUE)
  car <- es_car(fit, window = c(-1, 1))
  w <- 1 / car$var_car
  est <- sum(w * car$car) / sum(w)
  n <- nrow(car)
  r <- es_test(fit, test = c("egls", "egls_z", "pw"), window = c(-1, 1))
  expect_equal(r$estimate, rep(est, 3), tolerance = 1e-12)
  expect_equal(r$statistic[r$test == "egls_z"], est / sqrt(1 / sum(w)), tolerance = 1e-10)
  s2 <- sum(w * (car$car - est)^2) / ((n - 1) * sum(w))
  expect_equal(r$statistic[r$test == "egls"], est / sqrt(s2), tolerance = 1e-10)
  expect_equal(r$df[r$test == "egls"], n - 1)
  expect_true(all(c("egls", "egls_z", "lamb") %in% es_list_tests()$name))
})

test_that("sq ranks the mean CAR among estimation-window portfolio CARs", {
  fit <- es_fit(small_data(), quiet = TRUE)
  r <- es_test(fit, test = "sq", window = c(-1, 1))
  car <- es_car(fit, window = c(-1, 1))
  est <- es_ar(fit, estimation = TRUE)
  est <- est[est$window == "estimation" & !is.na(est$ar), ]
  days <- seq(min(est$event_time), max(est$event_time))
  ref <- vapply(days[1:(length(days) - 2)], function(s) {
    cars <- vapply(split(est, est$event_id), function(e) {
      x <- e$ar[match(s:(s + 2), e$event_time)]
      if (anyNA(x)) NA_real_ else sum(x)
    }, 0)
    mean(cars, na.rm = TRUE)
  }, 0)
  up <- (1 + sum(ref >= mean(car$car))) / (1 + length(ref))
  lo <- (1 + sum(ref <= mean(car$car))) / (1 + length(ref))
  expect_equal(r$statistic, if (up <= lo) qnorm(1 - up) else qnorm(lo), tolerance = 1e-10)
})

test_that("sq floors the p-value at 2/(S+1) in both tails", {
  set.seed(1)
  dates <- seq(as.Date("2020-01-01"), by = "day", length.out = 300)
  mkt <- data.frame(date = dates, mkt = rnorm(300, 0, 0.01))
  ret <- data.frame(firm = "A", date = dates, ret = mkt$mkt + rnorm(300, 0, 0.01))
  p <- vapply(c(-0.5, 0.5), function(shock) {
    ret$ret[280] <- shock
    d <- es_data(ret, data.frame(firm = "A", event_date = dates[280]), market_data = mkt, market = "mkt", quiet = TRUE)
    r <- es_test(es_fit(d, quiet = TRUE), test = "sq", window = c(0, 0))
    expect_true(is.finite(r$statistic))
    r$p_value
  }, 0)
  expect_equal(p[1], p[2])
  expect_true(all(p > 0 & p < 0.02))
})

test_that("sq has about nominal size and needs enough windows", {
  skip_on_cran()
  p <- vapply(1:30, function(s) {
    es_test(es_fit(small_data(n = 5, seed = s), quiet = TRUE), test = "sq", window = c(0, 0))$p_value
  }, 0)
  expect_lt(abs(mean(p < 0.10) - 0.10), 0.12)
  sim <- small_sim()
  d <- es_data(sim$returns, sim$events,
    market = "mkt", estimation_window = c(-40, -11),
    event_window = c(-5, 10), min_estimation = 25, quiet = TRUE
  )
  expect_error(es_test(es_fit(d, quiet = TRUE), test = "sq", window = c(-5, 10)), "at least 19")
})

test_that("kp_overlap equals kp under full clustering and BMP without overlap", {
  sim <- es_simulate(
    n_events = 10, clustered = TRUE, cross_correlation = 0.2, pre_days = 140,
    post_days = 20, seed = 2
  )
  d <- es_data(sim$returns, sim$events,
    market = "mkt", estimation_window = c(-130, -11),
    event_window = c(-5, 5), quiet = TRUE
  )
  fit <- es_fit(d, quiet = TRUE)
  r <- es_test(fit, test = c("kp", "kp_overlap"), window = c(-1, 1))
  expect_equal(r$statistic[1], r$statistic[2], tolerance = 1e-10)
  # spread events: keep a subset whose test windows share no calendar day
  fit2 <- es_fit(small_data(n = 20), quiet = TRUE)
  ids <- fit2$params$event_id
  O <- attr(eventstudyfin:::window_overlap(fit2, ids, c(-1, 1)), "shared")
  keep <- integer()
  for (i in seq_along(ids)) if (all(O[i, keep] == 0)) keep <- c(keep, i)
  fit2 <- eventstudyfin:::subset_fit(fit2, ids[keep])
  r2 <- es_test(fit2, test = c("kp_overlap", "bmp"), window = c(-1, 1))
  expect_gt(length(keep), 5)
  expect_equal(r2$statistic[1], r2$statistic[2], tolerance = 1e-10)
})

crs_ctx <- function(values, dates) {
  ev <- data.frame(event_id = seq_along(values), trading_date = dates)
  list(values = values, table = ev["event_id"], fit = list(events = ev))
}

test_that("CRS sign changes over event dates match a hand computation", {
  ev <- sim_events
  u <- sort(unique(ev$event_date))
  ev$event_date <- u[c(20, 24, 28, 32)][rep(1:4, length.out = nrow(ev))]
  fit <- es_fit(es_data(sim_returns, ev, market = "mkt", quiet = TRUE), quiet = TRUE)
  car <- es_car(fit, window = c(-1, 1))
  S <- as.vector(tapply(car$car, fit$events$trading_date[match(car$event_id, fit$events$event_id)], mean))
  expect_length(S, 4)
  tq <- function(s) sqrt(4) * mean(s) / sd(s)
  tg <- apply(as.matrix(expand.grid(rep(list(c(-1, 1)), 4))), 1, function(e) tq(e * S))
  p <- mean(abs(tg) >= abs(tq(S)) - 1e-12)
  one <- function(...) es_test(fit, test = "crs", window = c(-1, 1), ...)
  r <- one()
  expect_equal(r$estimate, mean(S))
  expect_equal(r$statistic, sign(tq(S)) * qnorm(1 - p / 2))
  expect_equal(r$p_value, p)
  up <- if (tq(S) > 0) p / 2 else 1 - p / 2
  expect_equal(one(alternative = "greater")$p_value, up)
  expect_equal(one(alternative = "less")$p_value, 1 - up)
})

test_that("CRS keeps its size when returns share a shock within each date", {
  skip_on_cran()
  fn <- es_test_crs()$fn
  g <- rep(1:8, each = 5)
  set.seed(11)
  p <- vapply(1:1000, function(i) {
    x <- (rnorm(8) * c(1, 1, 2, 2, 3, 3, 4, 4))[g] + rnorm(40, sd = 0.3)
    c(crs = 2 * pnorm(-abs(fn(crs_ctx(x, g))$statistic)), t = t.test(x)$p.value)
  }, c(crs = 0, t = 0))
  expect_gt(mean(p["crs", ] < 0.05), 0.02)
  expect_lt(mean(p["crs", ] < 0.05), 0.08)
  expect_gt(mean(p["t", ] < 0.05), 0.25)
})

test_that("CRS draws random sign changes reproducibly and needs two dates", {
  g <- rep(1:8, each = 3)
  x <- rnorm(24) + 0.5
  fn <- es_test_crs(n_perm = 199, seed = 4)$fn
  set.seed(5)
  before <- .Random.seed
  a <- fn(crs_ctx(x, g))
  expect_identical(.Random.seed, before)
  expect_identical(a, fn(crs_ctx(x, g)))
  expect_false(a$extra$exact)
  expect_equal(a$extra$n_clusters, 8)
  expect_true(es_test_crs()$fn(crs_ctx(x, g))$extra$exact)
  expect_warning(one <- fn(crs_ctx(x, rep(1, 24))), "at least two event dates")
  expect_true(is.na(one$statistic))
  ctx <- crs_ctx(x, g)
  ctx$fit$events$trading_date <- NULL
  expect_error(fn(ctx), class = "eventstudyfin_error_test")
  expect_true("crs" %in% es_list_tests()$name)
})
