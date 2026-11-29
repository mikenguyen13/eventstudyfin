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
    list(id = id, car = car, scar = car / sqrt(v), df = h$n - 2, resid = residuals(h$model),
         est_time = h$est$event_time, est_date = h$est$date, sigma = h$sigma,
         ar_event = unname(h$ar), event_time = h$evt$event_time)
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
                 tolerance = 1e-10)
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
  S <- sqrt(mean(ub^2))          # balanced panel: N_t / N = 1
  Z <- ub[["999"]] / S
  tg <- Z * sqrt((Tn - 2) / (Tn - 1 - Z^2))
  tt <- es_test(f, "grank", window = c(0, 1))
  expect_equal(tt$statistic, tg, tolerance = 1e-12)
  expect_equal(tt$df, Tn - 2)
  expect_equal(tt$distribution, "t")
})

test_that("p-values respect the alternative", {
  f <- es_fit(small_data(n = 20, sim_args = list(abnormal = 0.02)))
  two <- es_test(f, "t", window = c(0, 0))
  gr <- es_test(f, "t", window = c(0, 0), alternative = "greater")
  ls <- es_test(f, "t", window = c(0, 0), alternative = "less")
  expect_equal(gr$p_value, two$p_value / 2, tolerance = 1e-12)
  expect_equal(ls$p_value, 1 - gr$p_value, tolerance = 1e-12)
  expect_equal(two$stars, sig_stars(two$p_value))
})

test_that("es_test handles windows lists, BHAR measure and bad inputs", {
  f <- es_fit(small_data())
  tt <- es_test(f, c("t", "bmp"), window = list(c(0, 0), c(-1, 1)))
  expect_equal(nrow(tt), 4)
  expect_equal(tt$window, c("(0,0)", "(0,0)", "(-1,1)", "(-1,1)"))
  b <- es_test(f, measure = "bhar", window = c(0, 5))
  expect_equal(b$test, es_default_tests("bhar"))
  expect_equal(b$estimate[1], mean(es_bhar(f, c(0, 5))$bhar))
  expect_error(es_test(f, "bmp", measure = "bhar"), class = "eventstudyfin_error_test")
  expect_error(es_test(f, "nope"), class = "eventstudyfin_error_test")
  expect_error(es_test(f, window = c(-20, 1)), class = "eventstudyfin_error_window")
  expect_error(es_test(f, alternative = "both"), class = "eventstudyfin_error_input")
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
               class = "eventstudyfin_error_registry")
  bad <- es_test_method("bad", function(ctx) list(statistic = 1, distribution = "cauchy"))
  expect_error(es_test(f, list(bad)), class = "eventstudyfin_error_test")
  bad2 <- es_test_method("bad2", function(ctx) list(statistic = 1, distribution = "t"))
  expect_error(es_test(f, list(bad2)), class = "eventstudyfin_error_test")
})

test_that("tests are well sized under the null (light Monte Carlo)", {
  skip_on_cran()
  bw <- es_brown_warner(n_sims = 60, n_events = 30, abnormal = 0,
                        test = c("t", "patell", "bmp", "corrado", "gen_sign", "grank"),
                        estimation_window = c(-130, -11), event_window = c(-5, 5),
                        seed = 11)
  rr <- bw$summary$rejection_rate
  # 60 replications: nominal 5% has a Monte Carlo sd of about 2.8%
  expect_true(all(rr <= 0.15))
  bw1 <- es_brown_warner(n_sims = 30, n_events = 30, abnormal = 0.02,
                         test = c("t", "bmp"), estimation_window = c(-130, -11),
                         event_window = c(-5, 5), seed = 12)
  expect_true(all(bw1$summary$rejection_rate > 0.8))
})
