# Reference values from the CRAN package erer 4.0, produced by
# data-raw/erer_reference.R on a simulated sample (20 firms, staggered event
# dates, market model, estimation days -205..-6, event window -5..5). erer
# rounds its output to 12 digits.
#
# Findings:
# * alpha/beta, daily abnormal returns and CARs agree to rounding.
# * erer's CAR standard error is sqrt(L) * sigma (L days in the window). It
#   leaves out the estimation-error term of the forecast variance, so it is a
#   little smaller than eventstudyfin's `sd_car` (MacKinlay 1997, eq. 13).
#   Rebuilt from eventstudyfin's residual standard errors, erer's per-firm t
#   and its pooled z (mean CAR over sqrt(sum of variances) / N) agree.

ref_path <- test_path("fixtures", "erer_reference.rds")

fit_erer_sample <- function(ref) {
  es_fit(es_data(ref$returns, ref$events, market = "mkt", estimation_window = ref$estimation_window,
                 event_window = ref$event_window, quiet = TRUE))
}

test_that("market-model parameters and abnormal returns match erer", {
  ref <- readRDS(ref_path)
  f <- fit_erer_sample(ref)
  m <- match(f$params$firm, ref$alpha_beta$firm)
  expect_equal(f$params$alpha, ref$alpha_beta$alpha[m], tolerance = 1e-9)
  expect_equal(f$params$beta_market, ref$alpha_beta$beta[m], tolerance = 1e-9)
  ar <- f$ar[f$ar$event_time %in% ref$ar$day, ]
  expected <- ref$ar[cbind(match(ar$event_time, ref$ar$day), match(paste0("Ait.", ar$firm), names(ref$ar)))]
  expect_equal(ar$ar, expected, tolerance = 1e-9)
})

test_that("CARs and erer's test statistics match", {
  ref <- readRDS(ref_path)
  f <- fit_erer_sample(ref)
  car <- es_car(f, ref$event_window)
  firms <- ref$car[ref$car$firm != "GNT", ]
  m <- match(car$firm, firms$firm)
  expect_equal(car$car, firms$car[m], tolerance = 1e-9)
  sigma <- f$params$sigma[match(car$event_id, f$params$event_id)]
  err <- sqrt(car$n_days) * sigma
  expect_equal(err, firms$error[m], tolerance = 1e-9)
  expect_equal(car$car / err, firms$t[m], tolerance = 1e-9)
  expect_true(all(car$sd_car > err))
  gnt <- ref$car[ref$car$firm == "GNT", ]
  expect_equal(mean(car$car) / (sqrt(sum(err^2)) / nrow(car)), gnt$t, tolerance = 1e-9)
})
