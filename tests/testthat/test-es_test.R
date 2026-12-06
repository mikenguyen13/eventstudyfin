test_that("several events of one firm are tested per event, not per firm", {
  et_data <- function(et) {
    es_data(et,
      event_time = "event_time", event_id = "event_id", market = "mkt",
      estimation_window = c(-250, -11), event_window = c(-10, 10), quiet = TRUE
    )
  }
  tests <- c("t", "patell", "bmp", "kp", "corrado", "gen_sign", "grank")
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

test_that("p_adjust adjusts each test across its windows", {
  fit <- es_fit(small_data(n = 30, seed = 3), quiet = TRUE)
  ws <- list(c(0, 0), c(-1, 1), c(-5, 5))
  r <- es_test(fit, test = c("t", "bmp"), window = ws, p_adjust = "holm")
  for (tt in c("t", "bmp")) {
    s <- r[r$test == tt, ]
    expect_equal(s$p_adjusted, stats::p.adjust(s$p_value, "holm"))
  }
  expect_false("p_adjusted" %in% names(es_test(fit, test = "t", window = ws)))
  expect_error(es_test(fit, p_adjust = "nope"), class = "eventstudyfin_error")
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

test_that("window = 'daily' and 'cumulative' expand the event window", {
  fit <- es_fit(small_data(), quiet = TRUE)
  daily <- es_test(fit, test = "t", window = "daily")
  expect_equal(nrow(daily), 16)
  expect_equal(
    daily$statistic[daily$window_start == 0],
    es_test(fit, test = "t", window = c(0, 0))$statistic
  )
  cum <- es_test(fit, test = "bmp", window = "cumulative")
  expect_equal(cum$window_start, rep(-5L, 16))
  expect_equal(cum$statistic[16], es_test(fit, test = "bmp", window = c(-5, 10))$statistic)
  expect_error(es_test(fit, window = "weekly"), "not a valid option")
})
