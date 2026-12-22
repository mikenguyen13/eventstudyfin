test_that("es_simulate is reproducible and leaves the RNG untouched", {
  set.seed(5)
  before <- .Random.seed
  a <- es_simulate(n_events = 5, seed = 3, pre_days = 50, post_days = 5)
  expect_identical(.Random.seed, before)
  b <- es_simulate(n_events = 5, seed = 3, pre_days = 50, post_days = 5)
  expect_identical(a, b)
  expect_equal(nrow(a$events), 5)
  expect_true(all(as.POSIXlt(a$returns$date)$wday %in% 1:5))
})

test_that("es_simulate injects the abnormal return on the event day", {
  s <- es_simulate(n_events = 200, abnormal = 0.05, seed = 1, pre_days = 130, post_days = 5)
  d <- es_data(s$returns, s$events,
    market = "mkt", estimation_window = c(-120, -11),
    event_window = c(-2, 2), min_estimation = 60, quiet = TRUE
  )
  a <- es_aar(es_fit(d))
  expect_gt(a$aar[a$event_time == 0], 0.04)
  expect_lt(abs(a$aar[a$event_time == 1]), 0.01)
  sc <- es_simulate(n_events = 4, clustered = TRUE, seed = 1, pre_days = 20, post_days = 2)
  expect_equal(length(unique(sc$events$event_date)), 1)
  ft <- es_simulate(
    n_events = 50, dist = "t", t_df = 2.05, event_variance = 50,
    abnormal_window = c(-20, 20), seed = 2, pre_days = 60, post_days = 20
  )
  expect_gte(min(ft$returns$ret), -0.99)
  expect_error(es_simulate(cross_correlation = 1), class = "eventstudyfin_error_input")
  expect_error(es_simulate(dist = "t", t_df = 2), class = "eventstudyfin_error_input")
})

test_that("es_brown_warner returns a summary and plots", {
  bw <- es_brown_warner(
    n_sims = 3, n_events = 10, abnormal = c(0, 0.01),
    test = c("t", "bmp"), estimation_window = c(-120, -11),
    event_window = c(-3, 3), seed = 1
  )
  expect_s3_class(bw, "es_brown_warner")
  expect_equal(nrow(bw$summary), 4)
  expect_equal(nrow(bw$raw), 12)
  expect_output(print(bw), "Rejection rates")
  expect_s3_class(autoplot(bw), "ggplot")
  expect_identical(tidy(bw), bw$summary)
  bh <- es_brown_warner(
    n_sims = 2, n_events = 10, abnormal = 0, measure = "bhar",
    window = c(0, 3), estimation_window = c(-120, -11),
    event_window = c(-3, 3), seed = 1
  )
  expect_equal(bh$summary$test, es_default_tests("bhar"))
  expect_equal(bh$settings$measure, "bhar")
})

test_that("es_simulate injects one abnormal return per event", {
  a <- es_simulate(n_events = 3, abnormal = c(0.01, 0.02, 0.03), seed = 9, pre_days = 30, post_days = 2)
  b <- es_simulate(n_events = 3, abnormal = 0, seed = 9, pre_days = 30, post_days = 2)
  d0 <- match(paste(a$events$firm, a$events$event_date), paste(a$returns$firm, a$returns$date))
  expect_equal(a$returns$ret[d0] - b$returns$ret[d0], c(0.01, 0.02, 0.03))
  expect_error(es_simulate(n_events = 3, abnormal = c(0.01, 0.02)), "one per event")
})

test_that("es_simulate spaces repeated events of a firm", {
  s <- es_simulate(
    n_events = 7, events_per_firm = 3, event_spacing = 40, abnormal = 0.05,
    volume = TRUE, abnormal_volume = 1, seed = 2, pre_days = 130, post_days = 5
  )
  expect_equal(as.vector(table(s$events$firm)), c(3, 3, 1))
  expect_equal(nrow(s$params), 3)
  expect_equal(s$events$true_beta, round(s$params$beta[match(s$events$firm, s$params$firm)], 3))
  pos <- match(paste(s$events$firm, s$events$event_date), paste(s$returns$firm, s$returns$date))
  expect_true(all(diff(pos)[s$events$firm[-1] == s$events$firm[-7]] == 40))
  expect_equal(pos[1:3] - match("F001", s$returns$firm), c(130, 170, 210))
  # every event, not only a firm's first, gets the abnormal return and volume
  expect_gt(mean(s$returns$ret[pos]), 0.04)
  expect_gt(mean(log(s$returns$turnover[pos])) - mean(log(s$returns$turnover)), 0.7)
})

test_that("es_simulate delays announcements and prices the silence", {
  a <- c(-0.04, -0.02, 0.01, 0.03)
  d <- c(6, 3, 0, 0)
  sim <- function(...) {
    es_simulate(
      n_events = 4, delay = d, abnormal_window = c(0, 1), seed = 4,
      pre_days = 30, post_days = 3, ...
    )
  }
  s <- sim(abnormal = a)
  expect_named(s$events, c("firm", "event_date", "size", "true_beta", "expected_date", "delay"))
  cal <- sort(unique(s$returns$date))
  expect_equal(match(s$events$event_date, cal) - match(s$events$expected_date, cal), d)
  # the draws do not depend on `abnormal`, so the difference is what was injected
  injected <- s$returns$ret - sim(abnormal = 0)$returns$ret
  row <- function(date) match(paste(s$events$firm, date), paste(s$returns$firm, s$returns$date))
  from <- row(s$events$expected_date)
  to <- row(s$events$event_date)
  silent <- lapply(seq_along(a), function(j) seq_len(to[j] - from[j]) + from[j] - 1L)
  expect_equal(vapply(seq_along(a), function(j) sum(injected[from[j]:(to[j] + 1)]), 0), a)
  # late firms drift by the mean news of late firms, -0.03, before announcing
  expect_equal(vapply(silent, function(i) sum(injected[i]), 0), c(-0.03, -0.03, 0, 0))
  shifted <- sim(abnormal = a, beta_shift = 0.5)$returns$ret - s$returns$ret
  excess <- s$returns$mkt - s$returns$rf
  expect_equal(shifted[unlist(silent)], 0.5 * excess[unlist(silent)])
  expect_true(all(shifted[-unlist(silent)] == 0))

  q <- es_simulate(
    n_events = 4, events_per_firm = 2, event_spacing = 20, delay = c(5, 0, 5, 0),
    seed = 2, pre_days = 30, post_days = 3
  )
  expect_equal(as.numeric(q$events$event_date - q$events$expected_date) > 0, c(TRUE, FALSE, TRUE, FALSE))
  expect_named(es_simulate(n_events = 2, seed = 1, pre_days = 20, post_days = 2)$events,
    c("firm", "event_date", "size", "true_beta")
  )
  expect_error(es_simulate(n_events = 2, delay = c(1.5, 0)), class = "eventstudyfin_error_input")
  expect_error(es_simulate(n_events = 2, delay = -1), class = "eventstudyfin_error_input")
  expect_error(es_simulate(n_events = 3, delay = c(1, 2)), "one per event")
  expect_error(
    es_simulate(n_events = 4, events_per_firm = 2, event_spacing = 10, delay = 10),
    "event_spacing"
  )
  expect_error(es_simulate(beta_shift = NA), class = "eventstudyfin_error_input")
})

test_that("tests keep nominal size under clustering and event-induced variance", {
  skip_on_cran()
  base <- list(n_events = 30, estimation_window = c(-130, -11), event_window = c(-5, 5))
  run <- function(...) do.call(es_brown_warner, c(base, list(...)))$summary
  # clustered, correlated events
  cl <- run(
    n_sims = 120, abnormal = 0, clustered = TRUE, cross_correlation = 0.2,
    test = c("t", "bmp", "kp", "crude", "corrado", "grank"), seed = 21
  )
  rate <- stats::setNames(cl$rejection_rate, cl$test)
  # 120 replications: a 5% rate has a Monte Carlo sd of 2%
  expect_true(all(rate[c("kp", "crude", "corrado", "grank")] <= 0.11))
  expect_gt(rate[["bmp"]], 0.15) # ignoring correlation over-rejects
  # event-induced variance (x3) without correlation
  ev <- run(
    n_sims = 120, abnormal = 0, event_variance = 3,
    test = c("patell", "bmp", "t", "grank"), seed = 22
  )
  rate2 <- stats::setNames(ev$rejection_rate, ev$test)
  expect_true(all(rate2[c("bmp", "t", "grank")] <= 0.11))
  expect_gt(rate2[["patell"]], 0.15) # Boehmer et al. (1991)
  # power: a 1% event-day abnormal return is detected most of the time
  pw <- run(n_sims = 60, abnormal = 0.01, test = c("t", "bmp", "grank"), seed = 23)
  expect_true(all(pw$rejection_rate > 0.6))
  expect_true(all(pw$rejection_rate < 1))
})
