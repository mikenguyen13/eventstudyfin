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
  d <- es_data(sim$returns, sim$events, market = "mkt", rf = "rf",
               factors = c(smb = "smb", hml = "hml"), estimation_window = c(-130, -11),
               event_window = c(-5, 20), min_estimation = 60, quiet = TRUE)
  ct <- es_calendar_time(d, window = c(1, 20), model = "ff3")
  p <- d$panel[d$panel$window == "event" & d$panel$event_time >= 1 &
                 d$panel$event_time <= 20, ]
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
  d <- es_data(sim$returns, sim$events, market = "mkt", rf = "rf",
               factors = c(smb = "smb", hml = "hml"), estimation_window = c(-130, -11),
               event_window = c(-5, 20), min_estimation = 60, quiet = TRUE)
  ct <- es_calendar_time(d, window = c(1, 20), model = "ff3")
  p <- autoplot(ct)
  expect_s3_class(p, "ggplot")
  # OLS residuals sum to zero, so the path ends where the alpha drift does
  expect_equal(tail(p$data$cum, 1), tail(p$data$drift, 1), tolerance = 1e-10)
})
