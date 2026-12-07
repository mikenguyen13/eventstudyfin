# Reference values from the archived CRAN package estudy2 0.9.3, produced by
# data-raw/estudy2_reference.R on a fully clustered simulated sample (30 firms,
# one common event date, market model, estimation days -250..-11).
#
# Findings:
# * alpha/beta, cross-sectional t, Brown-Warner (1985), BMP, sign, generalized
#   sign and Corrado rank agree to machine precision for every event day.
# * Patell differs by the constant factor sqrt((M - 1) / (M - 2)), M = 240:
#   estudy2 standardises with stats::sd() of the residuals (divisor M - 1),
#   eventstudyfin with the regression standard error (divisor M - 2, as in
#   MacKinlay 1997 and Patell 1976). Both use (M - 2) / (M - 4) in the
#   denominator.
# * The estudy2 car_rank_test ranks abnormal returns over the estimation window
#   plus the CAR window only; eventstudyfin ranks over the estimation window
#   plus the whole event window (Corrado 1989; Cowan 1992). Setting
#   event_window equal to the CAR window reproduces estudy2 exactly.
# * The Lamb (1995) statistic, daily and over a CAR window, agrees to machine
#   precision.

ref_path <- test_path("fixtures", "estudy2_reference.rds")

test_that("market-model parameters match estudy2", {
  ref <- readRDS(ref_path)
  f <- es_fit(es_data(ref$returns, ref$events, market = "mkt", quiet = TRUE))
  m <- match(f$params$firm, ref$alpha_beta$firm)
  expect_equal(f$params$alpha, ref$alpha_beta$alpha[m], tolerance = 1e-10)
  expect_equal(f$params$beta_market, ref$alpha_beta$beta[m], tolerance = 1e-10)
})

test_that("daily test statistics match estudy2", {
  ref <- readRDS(ref_path)
  f <- es_fit(es_data(ref$returns, ref$events, market = "mkt", quiet = TRUE))
  dp <- ref$daily_parametric
  dn <- ref$daily_nonparametric
  M <- 240
  ours <- do.call(rbind, lapply(-10:10, function(t) {
    r <- es_test(f, c("t", "crude", "bmp", "patell", "sign", "gen_sign", "corrado"),
      window = c(t, t)
    )
    stats::setNames(r$statistic, r$test)
  }))
  expect_equal(unname(ours[, "t"]), dp$t_test_stat, tolerance = 1e-10)
  expect_equal(unname(ours[, "crude"]), dp$bw_1985_stat, tolerance = 1e-10)
  expect_equal(unname(ours[, "bmp"]), dp$bh_stat, tolerance = 1e-10)
  expect_equal(unname(ours[, "sign"]), dn$sign_stat, tolerance = 1e-10)
  expect_equal(unname(ours[, "gen_sign"]), dn$gsign_stat, tolerance = 1e-10)
  expect_equal(unname(ours[, "corrado"]), dn$rank_stat, tolerance = 1e-10)
  # documented convention difference (see header)
  expect_equal(unname(ours[, "patell"]) * sqrt((M - 1) / (M - 2)), dp$pt_stat,
    tolerance = 1e-10
  )
})

test_that("CAR statistics match estudy2", {
  ref <- readRDS(ref_path)
  f <- es_fit(es_data(ref$returns, ref$events, market = "mkt", quiet = TRUE))
  bw <- ref$car_parametric$statistic[ref$car_parametric$name == "car_brown_warner_1985"]
  expect_equal(es_test(f, "crude", window = c(0, 1))$statistic, bw, tolerance = 1e-10)
  f2 <- es_fit(es_data(ref$returns, ref$events,
    market = "mkt", event_window = c(0, 1),
    quiet = TRUE
  ))
  expect_equal(es_test(f2, "corrado", window = c(0, 1))$statistic,
    ref$car_nonparametric$statistic,
    tolerance = 1e-10
  )
})

test_that("the Lamb test matches estudy2 by day and over a CAR window", {
  ref <- readRDS(ref_path)
  f <- es_fit(es_data(ref$returns, ref$events, market = "mkt", quiet = TRUE))
  daily <- vapply(-10:10, function(t) es_test(f, "lamb", window = c(t, t))$statistic, 0)
  expect_equal(daily, ref$daily_parametric$lmb_stat, tolerance = 1e-10)
  lamb <- ref$car_parametric$statistic[ref$car_parametric$name == "car_lamb"]
  expect_equal(es_test(f, "lamb", window = c(0, 1))$statistic, lamb, tolerance = 1e-10)
})
