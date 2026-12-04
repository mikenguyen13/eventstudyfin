# Regression tests for defects reported in other event-study software, so
# the same mistakes cannot creep in here.

et_data <- function(et) {
  es_data(et, event_time = "event_time", event_id = "event_id", market = "mkt",
          estimation_window = c(-250, -11), event_window = c(-10, 10), quiet = TRUE)
}
tests <- c("t", "patell", "bmp", "kp", "corrado", "gen_sign", "grank")

test_that("several events of one firm are tested per event, not per firm", {
  # EventStudy (sipemu) issue #7 joined event-level inputs on firm, so N grew
  # from 9,255 to 61,757 when firms had repeated events.
  et <- sim_event_time
  et$event_id <- et$firm
  same <- et
  same$firm[same$firm %in% c("F002", "F003")] <- "F001"
  a <- es_test(es_fit(et_data(et), quiet = TRUE), test = tests)
  b <- es_test(es_fit(et_data(same), quiet = TRUE), test = tests)
  expect_equal(b$n, rep(length(unique(et$event_id)), length(tests)))
  expect_equal(b$statistic, a$statistic)
  expect_equal(b$p_value, a$p_value)
})

test_that("standardised tests are invariant to the scale of returns", {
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

test_that("simple returns from prices divide by the previous price", {
  # EventStudy issue #5 divided by P_t instead of P_{t-1}.
  p <- data.frame(firm = "A", date = as.Date("2020-01-01") + 0:2, price = c(100, 110, 99))
  r <- es_returns_from_prices(p)
  expect_equal(r$ret[!is.na(r$ret)], c(0.1, -0.1))
})

test_that("Kolari-Pynnonen correlation averages off-diagonal pairs only", {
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
  # EventStudy 0.66.0 fixed rank and generalized-sign tests grouped by firm.
  et <- sim_event_time
  et$event_id <- et$firm
  one <- et
  one$firm <- "F001"
  a <- es_test(es_fit(et_data(et), quiet = TRUE), test = c("corrado", "gen_sign", "grank"))
  b <- es_test(es_fit(et_data(one), quiet = TRUE), test = c("corrado", "gen_sign", "grank"))
  expect_equal(b$statistic, a$statistic)
})
