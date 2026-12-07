diag_fit <- function(model = "market", n = 50, seed = 3, ...) {
  sim <- es_simulate(n_events = n, seed = seed, ...)
  es_fit(
    es_data(sim$returns, sim$events,
      market = "mkt", quiet = TRUE,
      estimation_window = c(-250, -11), event_window = c(-10, 10)
    ),
    model = model, quiet = TRUE
  )
}
flag <- function(dg) stats::setNames(dg$checks$flagged, dg$checks$check)
val <- function(dg) stats::setNames(dg$checks$value, dg$checks$check)

test_that("es_diagnose statistics match hand computations", {
  fit <- es_fit(small_data(n = 12), quiet = TRUE)
  w <- c(-2, 2)
  dg <- es_diagnose(fit, window = w)
  v <- val(dg)
  car <- es_car(fit, w)
  n <- nrow(car)

  # correlation: r_ij from aligned estimation residuals, weighted by window overlap
  est <- fit$ar[fit$ar$window == "estimation", ]
  in_window <- fit$ar$event_time >= w[1] & fit$ar$event_time <= w[2]
  evt <- fit$ar[fit$ar$window == "event" & in_window & !is.na(fit$ar$ret), ]
  ids <- car$event_id
  num <- 0
  rsum <- 0
  for (i in ids) {
    for (j in ids) {
      if (i != j) {
        a <- est[est$event_id == i, c("date", "ar")]
        b <- est[est$event_id == j, c("date", "ar")]
        m <- merge(a, b, by = "date")
        r <- if (nrow(m) >= 30) cor(m$ar.x, m$ar.y) else 0
        di <- evt$date[evt$event_id == i]
        dj <- evt$date[evt$event_id == j]
        num <- num + r * length(intersect(di, dj)) / sqrt(length(di) * length(dj))
        rsum <- rsum + r
      }
    }
  }
  rho <- num / (n * (n - 1))
  expect_equal(v[["correlation"]], (1 + (n - 1) * rho) / (1 - rho), tolerance = 1e-10)
  r_kp <- rsum / (n * (n - 1))
  expect_equal(r_kp, residual_correlation(fit), tolerance = 1e-12)
  expect_equal(v[["kp_calibration"]], (1 + (n - 1) * r_kp) / (1 - r_kp) / v[["correlation"]],
    tolerance = 1e-10
  )

  expect_equal(v[["event_variance"]], var(car$scar) / mean(car$df / (car$df - 2)), tolerance = 1e-12)
  x <- car$car
  s <- sd(x)
  expect_equal(v[["skewness"]], mean((x - mean(x))^3) / s^3, tolerance = 1e-12)
  expect_equal(v[["tails"]], mean((x - mean(x))^4) / s^4 - 3, tolerance = 1e-12)
  expect_equal(v[["sample_size"]], n)
  expect_equal(v[["event_dates"]], length(unique(fit$events$trading_date[fit$events$status == "ok"])))

  # lag-1 autocorrelation of demeaned residuals, averaged over events
  rho1 <- mean(vapply(split(est, est$event_id), function(a) {
    a <- a[order(a$event_time), ]
    e <- a$ar - mean(a$ar)
    k <- which(diff(a$event_time) == 1)
    sum(e[k + 1] * e[k]) / sum(e^2)
  }, numeric(1)))
  expect_equal(v[["autocorrelation"]], rho1, tolerance = 1e-12)
  L <- 5
  v_ac <- 1 + 2 * sum((1 - (1:(L - 1)) / L) * rho1^(1:(L - 1)))
  expect_equal(dg$checks$size[dg$checks$check == "autocorrelation"],
    2 * pnorm(-qnorm(0.975) / sqrt(v_ac)),
    tolerance = 1e-12
  )
  expect_equal(v[["thin_trading"]], mean(tapply(est$ret == 0, est$event_id, mean)))
})

test_that("a clean sample raises no flag", {
  dg <- es_diagnose(diag_fit(seed = 5))
  expect_false(any(dg$checks$flagged))
  expect_setequal(dg$recommended, names(builtin_tests()))
})

test_that("same-date correlated events are flagged and only robust tests recommended", {
  dg <- es_diagnose(diag_fit(clustered = TRUE, cross_correlation = 0.2))
  f <- flag(dg)
  expect_true(f[["correlation"]])
  expect_true(f[["event_dates"]])
  expect_false(f[["kp_calibration"]])
  expect_gt(dg$checks$size[dg$checks$check == "correlation"], 0.3)
  # the tests that keep their size under clustering in es_brown_warner()
  # kp_overlap and grank_z equal kp and grank on one date; sq's null windows
  # share calendar dates too, so they carry the same correlation; lamb
  # scales by the spread of estimation-window AARs, as crude does, and pooled
  # and fama_macbeth take their variance across calendar dates
  expect_setequal(dg$recommended, c(
    "crude", "kp", "adj_patell", "corrado", "cz_sign", "grank", "dutta",
    "date_portfolio", "kp_overlap", "grank_z", "sq", "lamb", "pooled", "fama_macbeth"
  ))
})

test_that("KP over-correction is flagged when events are spread over time", {
  dg <- es_diagnose(diag_fit(model = "mean"))
  expect_true(flag(dg)[["kp_calibration"]])
  expect_false(flag(dg)[["correlation"]])
  expect_lt(dg$checks$size[dg$checks$check == "kp_calibration"], 0.01)
  expect_false("kp" %in% dg$recommended)
})

test_that("event-induced variance is flagged", {
  dg <- es_diagnose(diag_fit(event_variance = 4), window = c(0, 0))
  expect_true(flag(dg)[["event_variance"]])
  expect_false(any(c("patell", "crude", "corrado") %in% dg$recommended))
  expect_true(all(c("t", "bmp", "grank") %in% dg$recommended))
})

test_that("small samples and skewed BHARs are flagged", {
  dg <- es_diagnose(diag_fit(n = 15))
  expect_true(flag(dg)[["sample_size"]])
  expect_false(any(c("patell", "sign", "gen_sign") %in% dg$recommended))

  fit <- diag_fit(seed = 8, abnormal = c(rep(0, 45), rep(0.4, 5)))
  dg <- es_diagnose(fit, measure = "bhar", window = c(0, 10))
  expect_setequal(dg$checks$check, c(
    "correlation", "skewness", "tails", "sample_size",
    "event_dates", "thin_trading"
  ))
  expect_true(flag(dg)[["skewness"]])
  # the plain sign test assumes half the BHARs are positive, which skew breaks
  expect_false(any(c("t", "cluster", "sign") %in% dg$recommended))
})

test_that("es_diagnose works on event_study objects and the event-time layout", {
  es <- event_study(sim_returns, sim_events, market = "mkt", quiet = TRUE)
  dg <- es_diagnose(es)
  expect_s3_class(dg, "es_diagnose")
  expect_equal(tidy(dg), dg$checks)
  expect_named(dg$checks, c("check", "statistic", "value", "size", "flagged", "affects", "detail"))
  expect_output(print(dg), "Tests robust to every flagged problem")

  d <- es_data(sim_event_time, event_time = "event_time", market = "mkt", quiet = TRUE)
  dg <- es_diagnose(es_fit(d, quiet = TRUE))
  expect_match(dg$checks$detail[dg$checks$check == "correlation"], "no dates")
  expect_true(flag(dg)[["event_dates"]])
})

test_that("es_diagnose validates its input", {
  fit <- es_fit(small_data(n = 12), quiet = TRUE)
  expect_error(es_diagnose(list()), class = "eventstudyfin_error")
  expect_error(es_diagnose(fit, alpha = 1), class = "eventstudyfin_error_input")
  expect_error(es_diagnose(fit, window = c(-50, 50)), class = "eventstudyfin_error_window")
})

test_that("es_diagnose knows the new tests", {
  fit <- es_fit(small_data(), quiet = TRUE)
  dg <- es_diagnose(fit)
  expect_true(all(c("kp_overlap", "pw", "sq", "grank_z") %in% es_list_tests()$name))
  expect_true(all(dg$recommended %in% es_list_tests()$name))
})
