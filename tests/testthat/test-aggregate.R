test_that("AAR and CAAR are cross-sectional means with correct bands", {
  d <- small_data(n = 15)
  f <- es_fit(d)
  ar <- es_ar(f)
  a <- es_aar(f, level = 0.9)
  expect_equal(a$event_time, -5:10)
  for (t in c(-5L, 0L, 7L)) {
    x <- ar$ar[ar$event_time == t]
    expect_equal(a$aar[a$event_time == t], mean(x))
    expect_equal(a$se[a$event_time == t], sd(x) / sqrt(length(x)))
    q <- qt(0.95, length(x) - 1)
    expect_equal(a$conf_low[a$event_time == t], mean(x) - q * sd(x) / sqrt(length(x)))
  }
  expect_equal(a$caar, cumsum(a$aar), tolerance = 1e-12)
  # CAAR band from the cross-section of cumulative ARs (Brown-Warner 1985)
  car_m5_3 <- es_car(f, c(-5, 3))$car
  i <- which(a$event_time == 3)
  expect_equal(a$caar_se[i], sd(car_m5_3) / sqrt(length(car_m5_3)), tolerance = 1e-12)
  a2 <- es_aar(f, window = c(-1, 1))
  expect_equal(a2$caar[3], mean(es_car(f, c(-1, 1))$car), tolerance = 1e-12)
  expect_error(es_aar(f, level = 2), class = "eventstudyfin_error_input")
})

test_that("es_ar filters windows and optionally returns residuals", {
  f <- es_fit(small_data())
  expect_true(all(es_ar(f)$window == "event"))
  expect_true(any(es_ar(f, estimation = TRUE)$window == "estimation"))
  expect_true(all(es_ar(f, window = c(0, 1))$event_time %in% 0:1))
  expect_error(es_ar(f, window = c(0, 50)), class = "eventstudyfin_error_window")
})

test_that("es_ar keeps the event table's columns after its own", {
  d <- small_data()
  d$events$group <- rep(c("a", "b"), length.out = nrow(d$events))
  d$events$surprise <- seq_len(nrow(d$events)) / 10
  d$events$expected <- "an event column named like an AR column"
  f <- es_fit(d)
  own <- c(names(f$ar), "p_value")
  for (ar in list(es_ar(f), es_ar(f, window = c(0, 1), estimation = TRUE))) {
    expect_identical(names(ar), c(own, setdiff(names(d$events), c(own, reserved_event_cols))))
    i <- match(ar$event_id, d$events$event_id)
    expect_identical(ar$group, d$events$group[i])
    expect_identical(ar$surprise, d$events$surprise[i])
    expect_type(ar$expected, "double")
  }
})

test_that("BHAR compounds returns and benchmarks", {
  d <- small_data()
  f <- es_fit(d)
  b <- es_bhar(f, c(0, 5))
  id <- f$params$event_id[2]
  ar <- f$ar[f$ar$event_id == id & f$ar$window == "event" & f$ar$event_time %in% 0:5, ]
  expect_equal(b$bhar[2], prod(1 + ar$ret) - prod(1 + ar$expected), tolerance = 1e-12)
  bm <- es_bhar(f, c(0, 5), benchmark = "market")
  expect_equal(bm$bhar[2], prod(1 + ar$ret) - prod(1 + ar$market), tolerance = 1e-12)
  expect_equal(es_bhar(f)$window_start[1], 0L)
  expect_equal(es_bhar(f)$window_end[1], 10L)
})

test_that("calendar-time portfolio alpha equals lm() on the portfolio", {
  sim <- small_sim(n = 20)
  d <- es_data(sim$returns, sim$events,
    market = "mkt", rf = "rf",
    factors = c(smb = "smb", hml = "hml"), estimation_window = c(-130, -11),
    event_window = c(-5, 20), min_estimation = 60, quiet = TRUE
  )
  ct <- es_calendar_time(d, window = c(1, 20), model = "ff3")
  p <- d$panel[d$panel$window == "event" & d$panel$event_time >= 1 & d$panel$event_time <= 20, ]
  port <- aggregate(ret ~ date, data = p, FUN = mean)
  fac <- unique(p[c("date", "rf", "mktrf", "smb", "hml")])
  port <- merge(port, fac, by = "date")
  m <- lm(I(ret - rf) ~ mktrf + smb + hml, data = port)
  expect_equal(ct$coef$estimate, unname(coef(m)), tolerance = 1e-10)
  expect_equal(ct$coef$std_error, unname(sqrt(diag(vcov(m)))), tolerance = 1e-10)
  expect_equal(ct$r_squared, summary(m)$r.squared, tolerance = 1e-10)
  expect_s3_class(tidy(ct), "tbl_df")
  expect_equal(nrow(glance(ct)), 1)
  expect_output(print(ct), "alpha")
  expect_error(es_calendar_time(d, model = "market_adjusted"), class = "eventstudyfin_error_model")
  expect_error(es_calendar_time(d, model = "carhart"), class = "eventstudyfin_error_missing_role")
})

test_that("calendar-time autoplot accumulates alpha plus residuals", {
  sim <- small_sim(n = 20)
  d <- es_data(sim$returns, sim$events,
    market = "mkt", rf = "rf",
    factors = c(smb = "smb", hml = "hml"), estimation_window = c(-130, -11),
    event_window = c(-5, 20), min_estimation = 60, quiet = TRUE
  )
  ct <- es_calendar_time(d, window = c(1, 20), model = "ff3")
  p <- autoplot(ct)
  expect_s3_class(p, "ggplot")
  # OLS residuals sum to zero, so the path ends where the alpha drift does
  expect_equal(tail(p$data$cum, 1), tail(p$data$drift, 1), tolerance = 1e-10)
})

test_that("CAR/BHAR are NA for windows without returns; tests share one event set", {
  s <- small_sim(n = 10)
  r <- s$returns
  f2 <- s$events$firm[2]
  d0 <- es_data(r, s$events,
    market = "mkt", estimation_window = c(-130, -11),
    min_estimation = 60, quiet = TRUE
  )
  cal <- d0$calendar
  e2 <- match(s$events$event_date[2], cal)
  r$ret[r$firm == f2 & r$date %in% cal[e2 + (-1:1)]] <- NA
  d <- es_data(r, s$events,
    market = "mkt", estimation_window = c(-130, -11),
    event_window = c(-5, 10), min_estimation = 60, max_missing_event = 3,
    quiet = TRUE
  )
  f <- es_fit(d)
  car <- es_car(f, c(-1, 1))
  i <- which(car$firm == f2)
  expect_equal(car$n_days[i], 0L)
  expect_true(is.na(car$car[i]) && is.na(car$scar[i]) && is.na(car$var_car[i]))
  tt <- es_test(f, c("t", "bmp", "patell", "kp", "grank"), window = c(-1, 1))
  expect_equal(unique(tt$n), 9L)
  expect_equal(unique(tt$estimate), mean(car$car, na.rm = TRUE))
  b_drop <- es_bhar(f, c(-1, 1), missing = "drop")
  expect_true(is.na(b_drop$bhar[i]))
  b_fill <- es_bhar(f, c(-1, 1))
  expect_equal(b_fill$bhar[i], 0) # all three days filled with the benchmark
  expect_equal(b_fill$n_days[i], 3L)
})

test_that("BHAR defaults: es_test and es_bhar share the post-event window", {
  f <- es_fit(small_data())
  tt <- es_test(f, measure = "bhar")
  expect_equal(tt$window[1], "(0,10)")
  expect_equal(tt$estimate[1], mean(es_bhar(f)$bhar))
  es <- event_study(sim_returns, sim_events,
    market = "mkt", measure = "bhar",
    benchmark = "market", quiet = TRUE
  )
  expect_equal(es$window, c(0L, 10L))
  expect_equal(es$bhar, es_bhar(es$fit, benchmark = "market"))
  expect_output(print(es), "Mean BHAR")
  expect_true("mean_bhar" %in% names(glance(es)))
})

test_that("CAAR is the mean cumulative AR on unbalanced panels", {
  s <- small_sim(n = 10)
  r <- s$returns
  d0 <- es_data(r, s$events,
    market = "mkt", estimation_window = c(-130, -11),
    min_estimation = 60, quiet = TRUE
  )
  cal <- d0$calendar
  e1 <- match(s$events$event_date[1], cal)
  r$ret[r$firm == s$events$firm[1] & r$date == cal[e1 + 2]] <- NA
  d <- es_data(r, s$events,
    market = "mkt", estimation_window = c(-130, -11),
    event_window = c(-5, 10), min_estimation = 60, max_missing_event = 1,
    quiet = TRUE
  )
  f <- es_fit(d)
  a <- es_aar(f, window = c(0, 5))
  car05 <- es_car(f, c(0, 5))
  expect_equal(a$caar[a$event_time == 5], mean(car05$car), tolerance = 1e-12)
  expect_equal(a$n[a$event_time == 2], 9L)
})

test_that("BHAR straight from es_data() matches the fitted path and keeps IPOs", {
  d <- es_data(sim_returns, sim_events, market = "mkt", rf = "rf", quiet = TRUE)
  f <- es_fit(d, quiet = TRUE)
  a <- es_bhar(f, window = c(0, 10), benchmark = "market")
  b <- es_bhar(d, window = c(0, 10))
  expect_equal(b$bhar[match(a$event_id, b$event_id)], a$bhar)
  ipo <- as.data.frame(sim_events[1, ])
  ipo$firm <- "IPO"
  keep <- sim_returns$firm == sim_events$firm[1] & sim_returns$date >= ipo$event_date
  r <- as.data.frame(sim_returns[keep, ])
  r$firm <- "IPO"
  d2 <- es_data(rbind(as.data.frame(sim_returns), r), rbind(as.data.frame(sim_events), ipo),
    market = "mkt", quiet = TRUE
  )
  expect_false("IPO" %in% d2$panel$firm)
  bi <- es_bhar(d2, window = c(0, 20))
  row <- bi[bi$firm == "IPO", ]
  m <- sim_returns$mkt[match(r$date[1:21], sim_returns$date)]
  expect_equal(row$bhar, prod(1 + r$ret[1:21]) - prod(1 + m))
  expect_error(es_bhar(d, benchmark = "nope"), class = "eventstudyfin_error_missing_role")
})

test_that("uniform bands contain the pointwise bands and are reproducible", {
  fit <- es_fit(small_data(n = 30, seed = 3), quiet = TRUE)
  p <- es_aar(fit)
  u <- es_aar(fit, band = "uniform", seed = 1)
  expect_identical(u, es_aar(fit, band = "uniform", seed = 1))
  expect_true(all(u$caar_high - u$caar_low >= p$caar_high - p$caar_low - 1e-12))
  expect_true(all(u$conf_high - u$conf_low >= p$conf_high - p$conf_low - 1e-12, na.rm = TRUE))
  # sup-t lies between pointwise and Bonferroni critical values
  k <- (u$caar_high - u$caar) / u$caar_se
  bonf <- stats::qnorm(1 - 0.025 / nrow(u))
  expect_lt(k[1], bonf + 0.5)
  expect_s3_class(autoplot(fit, band = "uniform", seed = 1), "ggplot")
})

test_that("uniform bands have close to nominal joint coverage", {
  skip_on_cran()
  hits <- vapply(1:40, function(s) {
    f <- es_fit(small_data(n = 40, seed = 100 + s), quiet = TRUE)
    u <- es_aar(f, band = "uniform", n_boot = 299, seed = s)
    all(u$caar_low <= 0 & u$caar_high >= 0)
  }, TRUE)
  expect_gt(mean(hits), 0.8)
})

test_that("per-event p-values follow t(df)", {
  fit <- es_fit(small_data(), quiet = TRUE)
  car <- es_car(fit, window = c(-1, 1))
  expect_equal(car$p_value, 2 * pt(-abs(car$scar), car$df))
  ar <- es_ar(fit, estimation = TRUE)
  expect_true(all(is.na(ar$p_value[ar$window == "estimation"])))
  evt <- ar[ar$window == "event", ]
  expect_equal(evt$p_value, 2 * pt(-abs(evt$sar), fit$params$df[match(evt$event_id, fit$params$event_id)]))
})
