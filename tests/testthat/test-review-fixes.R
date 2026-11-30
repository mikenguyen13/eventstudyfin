# Regression tests for issues found in the independent review of PR #1.

test_that("overlap and contamination are checked independently (bug 1)", {
  sim <- es_simulate(n_events = 1, seed = 4, pre_days = 300, post_days = 40)
  r <- sim$returns
  cal <- sort(unique(r$date))
  # A at 160; B at 260 (A's event window sits in B's estimation window);
  # C at 265 (overlaps B and is also contaminated by A)
  ev <- data.frame(firm = "F001", event_date = cal[c(160, 260, 265)])
  d <- es_data(r, ev, market = "mkt", estimation_window = c(-130, -11),
               event_window = c(-5, 10), min_estimation = 30, quiet = TRUE)
  expect_equal(d$events$overlap, c("none", "both", "both"))
  dd <- es_data(r, ev, market = "mkt", estimation_window = c(-130, -11),
                event_window = c(-5, 10), min_estimation = 30, overlap = "drop", quiet = TRUE)
  expect_equal(dd$events$status, c("ok", "dropped", "dropped"))
  # B overlaps C but nothing contaminates B: B kept, C dropped
  ev2 <- data.frame(firm = "F001", event_date = cal[c(260, 265)])
  d2 <- es_data(r, ev2, market = "mkt", estimation_window = c(-130, -11),
                event_window = c(-5, 10), min_estimation = 30, overlap = "drop", quiet = TRUE)
  expect_equal(d2$events$status, c("ok", "dropped"))
})

test_that("date-times keep their own time zone; after_close rolls forward (bug 2)", {
  s <- small_sim(n = 3)
  d0 <- es_data(s$returns, s$events, market = "mkt", estimation_window = c(-130, -11),
                min_estimation = 60, quiet = TRUE)
  cal <- d0$calendar
  D <- s$events$event_date[1]
  ev <- s$events
  ev$event_date <- as.POSIXct(paste(format(s$events$event_date), "12:00:00"),
                              tz = "America/New_York")
  ev$event_date[1] <- as.POSIXct(paste(format(D), "21:00:00"), tz = "America/New_York")
  d1 <- es_data(s$returns, ev, market = "mkt", estimation_window = c(-130, -11),
                min_estimation = 60, quiet = TRUE)
  expect_equal(d1$events$trading_date, d0$events$trading_date)
  tk <- as.POSIXct(paste(format(D), "08:00:00"), tz = "Asia/Tokyo")
  expect_equal(posix_to_date(tk), D)
  d2 <- es_data(s$returns, ev, market = "mkt", estimation_window = c(-130, -11),
                min_estimation = 60, after_close = "16:00", quiet = TRUE)
  expect_equal(d2$events$trading_date[1], cal[match(D, cal) + 1])
  expect_equal(d2$events$trading_date[2:3], d1$events$trading_date[2:3])
  expect_error(es_data(s$returns, s$events, market = "mkt", after_close = "16:00"),
               class = "eventstudyfin_error_column_type")
  expect_error(es_data(s$returns, s$events, after_close = "4pm"),
               class = "eventstudyfin_error_input")
})

test_that("CAR/BHAR are NA for windows without returns; tests share one event set (bug 3)", {
  s <- small_sim(n = 10)
  r <- s$returns
  f2 <- s$events$firm[2]
  d0 <- es_data(r, s$events, market = "mkt", estimation_window = c(-130, -11),
                min_estimation = 60, quiet = TRUE)
  cal <- d0$calendar
  e2 <- match(s$events$event_date[2], cal)
  r$ret[r$firm == f2 & r$date %in% cal[e2 + (-1:1)]] <- NA
  d <- es_data(r, s$events, market = "mkt", estimation_window = c(-130, -11),
               event_window = c(-5, 10), min_estimation = 60, max_missing_event = 3,
               quiet = TRUE)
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
  expect_equal(b_fill$bhar[i], 0)   # all three days filled with the benchmark
  expect_equal(b_fill$n_days[i], 3L)
})

test_that("calendar-time portfolios keep IPOs and delisted firms (bug 4)", {
  s <- small_sim(n = 12)
  r <- s$returns
  f1 <- s$events$firm[1]
  f2 <- s$events$firm[2]
  cal0 <- sort(unique(s$returns$date))
  # firm 1 lists on its event date (no estimation history); firm 2 delists at +5
  r <- r[!(r$firm == f1 & r$date < s$events$event_date[1]), ]
  r <- r[!(r$firm == f2 & r$date > cal0[match(s$events$event_date[2], cal0) + 5]), ]
  d <- es_data(r, s$events, market = "mkt", rf = "rf", estimation_window = c(-130, -11),
               event_window = c(-5, 10), min_estimation = 60, quiet = TRUE)
  expect_equal(d$events$status[1:2], c("dropped", "dropped"))
  ct <- es_calendar_time(d, window = c(1, 20), model = "market")
  expect_equal(ct$n_events, 12L)
  # hand-built portfolio from the raw returns on the same trading calendar
  cal <- d$calendar
  rows <- do.call(rbind, lapply(seq_len(nrow(s$events)), function(i) {
    e <- match(s$events$event_date[i], cal)
    x <- r[r$firm == s$events$firm[i], ]
    rel <- match(x$date, cal) - e
    x[!is.na(rel) & rel >= 1 & rel <= 20, ]
  }))
  expect_true(f1 %in% rows$firm && f2 %in% rows$firm)
  port <- aggregate(ret ~ date, data = rows, FUN = mean)
  mk <- unique(s$returns[c("date", "mkt", "rf")])
  port <- merge(port, mk, by = "date")
  m <- lm(I(ret - rf) ~ I(mkt - rf), data = port)
  expect_equal(ct$coef$estimate, unname(coef(m)), tolerance = 1e-10)
  expect_true(ct$excess)
  expect_equal(ct$model$name, "market_excess")
  # without rf: raw returns, flagged as such
  d_raw <- es_data(r, s$events, market = "mkt", estimation_window = c(-130, -11),
                   min_estimation = 60, quiet = TRUE)
  ct_raw <- es_calendar_time(d_raw, window = c(1, 20), model = "market")
  expect_false(ct_raw$excess)
  expect_output(print(ct_raw), "raw returns")
})

test_that("KP correlation uses calendar dates for partially clustered samples (bug 6)", {
  # dispersed event dates: estimation windows overlap only partly
  s <- es_simulate(n_events = 8, cross_correlation = 0.4, seed = 8,
                   pre_days = 140, post_days = 20)
  d <- es_data(s$returns, s$events, market = "mkt", estimation_window = c(-130, -11),
               event_window = c(-5, 5), min_estimation = 60, quiet = TRUE)
  f <- es_fit(d)
  est <- f$ar[f$ar$window == "estimation" & !is.na(f$ar$ar), ]
  ids <- f$params$event_id
  tot <- 0
  shared <- c()
  for (a in ids) for (b in ids) if (a != b) {
    z <- merge(est[est$event_id == a, c("date", "ar")],
               est[est$event_id == b, c("date", "ar")], by = "date")
    shared <- c(shared, nrow(z))
    if (nrow(z) >= 30) tot <- tot + cor(z$ar.x, z$ar.y)
  }
  expect_true(any(shared > 0 & shared < 120))   # genuinely partial overlap
  n <- length(ids)
  expect_equal(residual_correlation(f), tot / (n * (n - 1)), tolerance = 1e-10)
  # relative-day alignment would differ
  expect_gt(residual_correlation(f), 0.05)
  expect_warning(residual_correlation(f, min_overlap = 500),
                 class = "eventstudyfin_warning_min_overlap")
})

test_that("KP statistic is NA with a warning when the adjustment is undefined (bug 8)", {
  set.seed(1)
  n_t <- 160
  tt <- -150:9
  mkt <- rnorm(n_t, 0, 0.01)
  e <- rnorm(n_t, 0, 0.01)
  et <- data.frame(firm = rep(c("A", "B"), each = n_t), event_time = rep(tt, 2),
                   ret = c(mkt + e, mkt - e), mkt = rep(mkt, 2))
  d <- es_data(et, event_time = "event_time", market = "mkt",
               estimation_window = c(-150, -11), event_window = c(-5, 9),
               min_estimation = 60, quiet = TRUE)
  f <- es_fit(d)
  expect_lt(residual_correlation(f), -0.99)
  expect_warning(res <- es_test(f, "kp", window = c(0, 0)),
                 class = "eventstudyfin_warning_kp_undefined")
  expect_true(is.na(res$statistic))
})

test_that("BHAR defaults: es_test and es_bhar share the post-event window", {
  f <- es_fit(small_data())
  tt <- es_test(f, measure = "bhar")
  expect_equal(tt$window[1], "(0,10)")
  expect_equal(tt$estimate[1], mean(es_bhar(f)$bhar))
  es <- event_study(sim_returns, sim_events, market = "mkt", measure = "bhar",
                    benchmark = "market", quiet = TRUE)
  expect_equal(es$window, c(0L, 10L))
  expect_equal(es$bhar, es_bhar(es$fit, benchmark = "market"))
  expect_output(print(es), "Mean BHAR")
  expect_true("mean_bhar" %in% names(glance(es)))
})

test_that("post-event estimation windows are allowed", {
  s <- es_simulate(n_events = 8, seed = 3, pre_days = 20, post_days = 150)
  d <- es_data(s$returns, s$events, market = "mkt", estimation_window = c(11, 140),
               event_window = c(-5, 10), min_estimation = 60, quiet = TRUE)
  f <- es_fit(d)
  expect_equal(nrow(f$params), 8)
  expect_true(all(f$ar$event_time[f$ar$window == "estimation"] >= 11))
  expect_error(es_data(s$returns, s$events, estimation_window = c(5, 140),
                       event_window = c(-5, 10)), class = "eventstudyfin_error_window")
})

test_that("Corrado and grank weight days by N_t on unbalanced data", {
  s <- small_sim(n = 12, abnormal = 0.01)
  r <- s$returns
  set.seed(3)
  r$ret[sample(nrow(r), 300)] <- NA   # holes, mostly in estimation windows
  d <- es_data(r, s$events, market = "mkt", estimation_window = c(-130, -11),
               event_window = c(-5, 10), min_estimation = 60, max_missing_event = 16,
               quiet = TRUE)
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
               tolerance = 1e-12)

  car <- es_car(f, c(0, 1))
  car <- car[!is.na(car$scar), ]
  g0 <- car$scar / sd(car$scar)
  est <- f$ar[f$ar$window == "estimation" & !is.na(f$ar$ar) & f$ar$event_id %in% car$event_id, ]
  all <- rbind(data.frame(id = est$event_id, t = est$event_time, g = est$sar),
               data.frame(id = car$event_id, t = 999L, g = g0))
  all$u <- ave(all$g, all$id, FUN = function(a) rank(a) / (length(a) + 1) - 0.5)
  ub2 <- tapply(all$u, all$t, mean)
  nt2 <- tapply(all$u, all$t, length)
  expect_true(any(nt2 < nrow(car)))
  Tn <- length(ub2)
  S2 <- sqrt(sum((nt2 / nrow(car)) * ub2^2) / Tn)
  Z <- ub2[["999"]] / S2
  expect_equal(es_test(f, "grank", window = c(0, 1))$statistic,
               Z * sqrt((Tn - 2) / (Tn - 1 - Z^2)), tolerance = 1e-12)
})

test_that("CAAR is the mean cumulative AR on unbalanced panels", {
  s <- small_sim(n = 10)
  r <- s$returns
  d0 <- es_data(r, s$events, market = "mkt", estimation_window = c(-130, -11),
                min_estimation = 60, quiet = TRUE)
  cal <- d0$calendar
  e1 <- match(s$events$event_date[1], cal)
  r$ret[r$firm == s$events$firm[1] & r$date == cal[e1 + 2]] <- NA
  d <- es_data(r, s$events, market = "mkt", estimation_window = c(-130, -11),
               event_window = c(-5, 10), min_estimation = 60, max_missing_event = 1,
               quiet = TRUE)
  f <- es_fit(d)
  a <- es_aar(f, window = c(0, 5))
  car05 <- es_car(f, c(0, 5))
  expect_equal(a$caar[a$event_time == 5], mean(car05$car), tolerance = 1e-12)
  expect_equal(a$n[a$event_time == 2], 9L)
})

test_that("tests keep nominal size under clustering and event-induced variance", {
  skip_on_cran()
  base <- list(n_events = 30, estimation_window = c(-130, -11), event_window = c(-5, 5))
  run <- function(...) do.call(es_brown_warner, c(base, list(...)))$summary
  # clustered, correlated events
  cl <- run(n_sims = 120, abnormal = 0, clustered = TRUE, cross_correlation = 0.2,
            test = c("t", "bmp", "kp", "crude", "corrado", "grank"), seed = 21)
  rate <- stats::setNames(cl$rejection_rate, cl$test)
  # 120 replications: a 5% rate has a Monte Carlo sd of 2%
  expect_true(all(rate[c("kp", "crude", "corrado", "grank")] <= 0.11))
  expect_gt(rate[["bmp"]], 0.15)       # ignoring correlation over-rejects
  # event-induced variance (x3) without correlation
  ev <- run(n_sims = 120, abnormal = 0, event_variance = 3,
            test = c("patell", "bmp", "t", "grank"), seed = 22)
  rate2 <- stats::setNames(ev$rejection_rate, ev$test)
  expect_true(all(rate2[c("bmp", "t", "grank")] <= 0.11))
  expect_gt(rate2[["patell"]], 0.15)   # Boehmer et al. (1991)
  # power: a 1% event-day abnormal return is detected most of the time
  pw <- run(n_sims = 60, abnormal = 0.01, test = c("t", "bmp", "grank"), seed = 23)
  expect_true(all(pw$rejection_rate > 0.6))
  expect_true(all(pw$rejection_rate < 1))
})
