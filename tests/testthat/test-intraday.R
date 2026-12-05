# Minute bars 10:00 onwards on consecutive days, one firm.
minute_bars <- function(n_days = 40, minutes = 0:59, sd = 1e-3, firm = "A") {
  g <- expand.grid(minute = minutes, day = as.Date("2024-01-01") + seq_len(n_days) - 1)
  data.frame(firm = firm, time = as.POSIXct(paste(g$day, "10:00"), tz = "UTC") + 60 * g$minute,
             ret = stats::rnorm(nrow(g), 0, sd), stringsAsFactors = FALSE)
}
at <- function(x, tz = "UTC") as.POSIXct(x, tz = tz)

# Nine control days with a constant return (i - 5) / 1000 per bar, and an
# event day whose CAR from 10:02 is 0.010, 0.011, 0.002, 0.002.
hand_bars <- function() {
  days <- as.Date("2024-01-01") + 0:9
  ret <- c(outer(rep(1, 6), (1:9 - 5) / 1000), c(0, 0, 0.010, 0.001, -0.009, 0))
  data.frame(firm = "A", time = as.POSIXct(paste(rep(days, each = 6), "10:00"), tz = "UTC") + 60 * (0:5),
             ret = ret)
}

test_that("es_intraday_returns: per-day returns, NA first bars, sorted output", {
  p <- data.frame(firm = c("B", "A", "A", "A", "A", "B"),
                  time = at(c("2024-01-02 09:31", "2024-01-03 09:30", "2024-01-02 09:30",
                              "2024-01-02 09:31", "2024-01-03 09:31", "2024-01-02 09:30")),
                  price = c(51, 99, 100, 101, 98, 50))
  r <- es_intraday_returns(p)
  expect_s3_class(r, "tbl_df")
  expect_equal(r$firm, c("A", "A", "A", "A", "B", "B"))
  expect_equal(r$time, at(c("2024-01-02 09:30", "2024-01-02 09:31", "2024-01-03 09:30",
                            "2024-01-03 09:31", "2024-01-02 09:30", "2024-01-02 09:31")))
  expect_equal(r$ret, c(NA, log(101 / 100), NA, log(98 / 99), NA, log(51 / 50)))
  o <- es_intraday_returns(p, type = "simple", overnight = TRUE)
  expect_equal(o$ret, c(NA, 0.01, 99 / 101 - 1, 98 / 99 - 1, NA, 0.02))
  # trading days are dates in the time stamps' own time zone
  # (18:59 and 19:00 in New York straddle midnight UTC)
  ny <- data.frame(firm = "A", time = at(c("2024-01-02 18:59", "2024-01-02 19:00"), "America/New_York"),
                   price = c(10, 11))
  expect_equal(es_intraday_returns(ny)$ret, c(NA, log(1.1)))
  # a missing price voids its own return and the next
  p$price[4] <- NA
  expect_equal(es_intraday_returns(p)$ret[1:2], c(NA_real_, NA_real_))
})

test_that("hand-computed thresholds, p-values and data-driven window", {
  b <- hand_bars()
  ev <- data.frame(firm = "A", event_time = at("2024-01-10 10:02"))
  it <- es_intraday_test(b, ev, init_window = 1, p = 0.2)
  e <- it$events
  # N = 9 controls, j = floor(0.1 * 10) = 1: thresholds are the control min and max, +-0.004 k
  expect_equal(it$path$lower, -0.004 * 1:4)
  expect_equal(it$path$upper, 0.004 * 1:4)
  expect_equal(it$path$car, c(0.010, 0.011, 0.002, 0.002))
  expect_equal(it$path$n_control, rep(9L, 4))
  # p = 2 min((1 + #C <= car), (1 + #C >= car)) / 10
  expect_equal(it$path$p_value, c(0.2, 0.2, 1, 1))
  expect_equal(it$path$significant, c(TRUE, TRUE, FALSE, FALSE))
  expect_equal(it$path$in_window, c(TRUE, TRUE, FALSE, FALSE))
  expect_true(e$significant)
  expect_equal(e$duration, 2L)
  expect_equal(e$duration_minutes, 2)
  expect_equal(e$car, 0.011)
  expect_equal(c(e$lower, e$upper, e$p_value), c(-0.008, 0.008, 0.2))
  expect_equal(e$stop, "not_significant")
  expect_equal(c(e$start, e$end), at(c("2024-01-10 10:02", "2024-01-10 10:03")))
  expect_equal(e$event_id, paste0("A_", format(ev$event_time)))
  # one-sided tests: only the relevant threshold
  g <- es_intraday_test(b, ev, init_window = 1, p = 0.1, alternative = "greater")
  expect_equal(g$path$upper, 0.004 * 1:4)
  expect_true(all(is.na(g$path$lower)))
  expect_equal(g$path$p_value, c(0.1, 0.1, 0.5, 0.5))
  expect_equal(g$events$duration, 2L)
  l <- es_intraday_test(b, ev, init_window = 1, p = 0.1, alternative = "less")
  expect_false(l$events$significant)
  expect_equal(l$events$p_value, 1)
  expect_equal(l$events$duration, 0L)
  expect_equal(l$events$n_bars, 1L)
  # with a 2-bar initial window the first test is at bar 1
  expect_equal(es_intraday_test(b, ev, init_window = 2, p = 0.2)$events$duration, 2L)
})

test_that("detects injected effects and recovers their duration; no effect, no detection", {
  set.seed(42)
  durs <- c(A = 6, B = 10, C = 25)
  bars <- do.call(rbind, lapply(names(durs), function(f) minute_bars(minutes = 0:119, firm = f)))
  bars <- rbind(bars, minute_bars(minutes = 0:119, firm = "D"))
  ev <- data.frame(firm = c(names(durs), "D"), event_time = at("2024-01-20 10:30"))
  # temporary price impact: +2% at the event bar, given back `dur` bars later
  for (f in names(durs)) {
    i <- which(bars$firm == f & bars$time %in% (ev$event_time[1] + 60 * c(0, durs[[f]])))
    bars$ret[i] <- bars$ret[i] + c(0.02, -0.02)
  }
  it <- es_intraday_test(bars, ev)
  e <- it$events
  expect_equal(e$firm, c("A", "B", "C", "D"))
  expect_equal(e$significant, c(TRUE, TRUE, TRUE, FALSE))
  expect_equal(e$duration, c(6L, 10L, 25L, 0L))
  expect_equal(e$duration_minutes, c(6, 10, 25, 0))
  expect_equal(e$stop[1:3], rep("not_significant", 3))
  expect_equal(e$n_control, rep(39L, 4))
  expect_true(all(abs(e$car[1:3] - 0.02) < 0.01))
  # the reported CAR is the event-day sum over the significant window
  w <- bars$firm == "B" & bars$time >= ev$event_time[1] & bars$time < ev$event_time[1] + 600
  expect_equal(e$car[2], sum(bars$ret[w]))
  expect_true(all(it$path$p_value[it$path$in_window] <= 0.05))
})

test_that("size equals p under the null on control-day pseudo-events", {
  set.seed(7)
  one <- minute_bars(n_days = 40, minutes = 0:29)
  days <- unique(as.Date(one$time))
  # pseudo-firm k: the same series with events on day k; the other 39 days are controls
  bars <- do.call(rbind, lapply(seq_along(days), function(k) transform(one, firm = sprintf("f%02d", k))))
  ev <- data.frame(firm = rep(sprintf("f%02d", seq_along(days)), each = 2),
                   event_time = as.POSIXct(paste(rep(days, each = 2), c("10:05", "10:20")), tz = "UTC"))
  two <- es_intraday_test(bars, ev, p = 0.05)$events
  # leave-one-day-out: exactly the minimum and maximum day reject at each clock time
  expect_equal(mean(two$significant), 0.05)
  expect_equal(as.vector(table(format(two$event_time, "%H:%M"), two$significant)[, "TRUE"]), c(2L, 2L))
  less <- es_intraday_test(bars, ev, p = 0.05, alternative = "less")
  expect_equal(mean(less$events$significant), 0.05)
  # initial-window p-values are the ranks of the 40 days: exactly uniform
  pa <- less$path
  expect_equal(sort(pa$p_value[pa$bar == 4 & format(pa$time, "%H:%M") == "10:24"]), (1:40) / 40)
  great <- es_intraday_test(bars, ev, p = 0.05, alternative = "greater")$events
  expect_equal(mean(great$significant), 0.05)
})

test_that("bars are aligned by clock time, missing bars count as zero", {
  set.seed(3)
  b <- minute_bars()
  ev <- data.frame(firm = "A", event_time = at("2024-01-20 10:30"))
  b$ret[b$time == at("2024-01-20 10:30")] <- 0.01
  full <- es_intraday_test(b, ev)
  # removing a control day's first bars changes nothing; position-based
  # alignment would shift that day by two bars
  early <- b$time %in% at(c("2024-01-05 10:00", "2024-01-05 10:01"))
  expect_equal(es_intraday_test(b[!early, ], ev)$path, full$path)
  # a missing bar inside the day (control or event day) is a zero return
  gaps <- b$time %in% at(c("2024-01-06 10:33", "2024-01-20 10:31", "2024-01-25 10:30"))
  zero <- b
  zero$ret[gaps] <- 0
  expect_equal(es_intraday_test(b[!gaps, ], ev)$path, es_intraday_test(zero, ev)$path)
  # NA values within the day are zeros too
  na <- b
  na$ret[gaps] <- NA
  expect_equal(es_intraday_test(na, ev)$path, es_intraday_test(zero, ev)$path)
  # a control day that closes early leaves the reference after its last bar
  short <- !(as.Date(b$time) == as.Date("2024-01-08") & b$time > at("2024-01-08 10:40"))
  pa <- es_intraday_test(b[short, ], ev)$path
  expect_equal(unique(pa$n_control[pa$time <= at("2024-01-20 10:40")]), 39L)
  expect_equal(unique(pa$n_control[pa$time > at("2024-01-20 10:40")]), 38L)
})

test_that("windows never cross a day boundary", {
  set.seed(5)
  b <- minute_bars(n_days = 40, minutes = 0:59)
  # huge returns at the next morning's open must not enter the window
  b$ret[b$time %in% at(c("2024-01-21 10:00", "2024-01-21 10:01"))] <- 0.5
  b$ret[b$time == at("2024-01-20 10:57")] <- 0.05
  ev <- data.frame(firm = "A", event_time = at("2024-01-20 10:57"))
  it <- es_intraday_test(b, ev, init_window = 2)
  e <- it$events
  expect_equal(e$stop, "day_end")
  expect_equal(e$duration, 3L)
  expect_equal(it$path$bar, 0:2)
  expect_equal(e$car, sum(b$ret[b$time >= at("2024-01-20 10:57") & b$time <= at("2024-01-20 10:59")]))
  # and on control days: every control CAR stays within its own day
  expect_equal(unique(it$path$n_control), 39L)
  # an event before the open is tested from the first bar; one too close to
  # the close, or after it, is not tested
  late <- data.frame(firm = "A", event_time = at(c("2024-01-20 10:58", "2024-01-20 12:00",
                                                   "2024-01-20 08:00")))
  expect_warning(x <- es_intraday_test(b, late, init_window = 3), class = "eventstudyfin_warning_not_tested")
  expect_equal(x$events$status, c("ok", "short_window", "after_close"))
  expect_equal(x$events$start[1], at("2024-01-20 10:00"))
  # the untestable 10:58 event still ends the 08:00 event's window
  expect_equal(max(x$path$time), at("2024-01-20 10:57"))
})

test_that("several events a day: a window stops at the next event", {
  set.seed(11)
  b <- minute_bars()
  b$ret[b$time == at("2024-01-20 10:10")] <- 0.03
  ev <- data.frame(firm = "A", event_time = at(c("2024-01-20 10:10:00", "2024-01-20 10:16:30")),
                   id = c("first", "second"))
  it <- es_intraday_test(b, ev, event_id = "id")
  e <- it$events
  # the second event at 10:16:30 starts at the 10:17 bar
  expect_equal(e$start, at(c("2024-01-20 10:10", "2024-01-20 10:17")))
  # event times in another time zone are read on the data's clock
  ny <- es_intraday_test(b, data.frame(firm = "A", event_time = at("2024-01-20 05:10", "America/New_York")))
  expect_equal(ny$events$start, e$start[1])
  expect_equal(ny$path$car[1:7], it$path$car[it$path$event_id == "first"])
  expect_equal(e$duration[1], 7L)
  expect_equal(e$stop[1], "next_event")
  expect_equal(max(it$path$bar[it$path$event_id == "first"]), 6L)
  # both event days of the firm are removed from the controls
  expect_equal(e$n_control, c(39L, 39L))
  # an event on another day removes that day too; 38 controls cannot reject
  # a two-sided 5% test (that needs 39), but can at 10%
  ev2 <- data.frame(firm = "A", event_time = at(c("2024-01-20 10:10", "2024-01-25 10:10")))
  expect_warning(es_intraday_test(b, ev2), class = "eventstudyfin_warning_few_controls")
  expect_equal(es_intraday_test(b, ev2, p = 0.1)$events$n_control, c(38L, 38L))
  cd <- es_intraday_test(b, ev, control_days = as.Date("2024-01-01") + 0:19, init_window = 3, p = 0.1)
  expect_equal(cd$control_days$date, as.Date("2024-01-01") + 0:18)
  per_firm <- data.frame(firm = "A", date = as.Date("2024-01-01") + 0:19)
  expect_equal(es_intraday_test(b, ev, control_days = per_firm, init_window = 3, p = 0.1)$events,
               cd$events)
})

test_that("market benchmarks are estimated on control days only", {
  set.seed(9)
  b <- minute_bars()
  b$mkt <- stats::rnorm(nrow(b), 0, 1e-3)
  b$ret <- 1e-4 + 1.5 * b$mkt + b$ret
  ev <- data.frame(firm = "A", event_time = at("2024-01-20 10:30"))
  # an extreme event day must not move the benchmark
  b$ret[as.Date(b$time) == as.Date("2024-01-20")] <- 0.05
  it <- es_intraday_test(b, ev, market = "mkt")
  ctrl <- as.Date(b$time) != as.Date("2024-01-20")
  ols <- stats::coef(stats::lm(ret ~ mkt, data = b[ctrl, ]))
  expect_equal(c(it$models$alpha, it$models$beta), unname(ols))
  expect_equal(it$model, "market")
  ar <- transform(b, ar = ret - ols[1] - ols[2] * mkt)
  expect_equal(it$path, es_intraday_test(ar, ev, value = "ar")$path)
  adj <- es_intraday_test(b, ev, market = "mkt", model = "market_adjusted")
  expect_equal(adj$path, es_intraday_test(transform(b, ar = ret - mkt), ev, value = "ar")$path)
})

test_that("print, tidy, glance and autoplot", {
  b <- hand_bars()
  ev <- data.frame(firm = "A", event_time = at("2024-01-10 10:02"))
  it <- es_intraday_test(b, ev, init_window = 1, p = 0.2)
  expect_output(print(it), "Rinaudo-Saha")
  td <- tidy(it)
  expect_equal(td$estimate, 0.011)
  expect_equal(td$p.value, 0.2)
  gl <- glance(it)
  expect_equal(nrow(gl), 1)
  expect_equal(gl$n_significant, 1L)
  expect_equal(gl$median_duration, 2)
  expect_s3_class(autoplot(it), "ggplot")
  expect_s3_class(autoplot(it, bars = 2), "ggplot")
})

test_that("input validation", {
  p <- data.frame(firm = "A", time = at(c("2024-01-02 09:30", "2024-01-02 09:31")), price = c(1, 2))
  expect_error(es_intraday_returns(transform(p, time = as.Date(time))), class = "eventstudyfin_error_column_type")
  expect_error(es_intraday_returns(transform(p, price = -price)), class = "eventstudyfin_error_column_type")
  expect_error(es_intraday_returns(p, price = "close"), class = "eventstudyfin_error_missing_column")
  expect_error(es_intraday_returns(rbind(p, p)), class = "eventstudyfin_error_duplicate")
  expect_error(es_intraday_returns(p, type = "pct"), class = "eventstudyfin_error_input")
  expect_error(es_intraday_returns(p, overnight = NA), class = "eventstudyfin_error_input")

  b <- hand_bars()
  ev <- data.frame(firm = "A", event_time = at("2024-01-10 10:02"))
  expect_error(es_intraday_test(b, ev, p = 1.5), class = "eventstudyfin_error_input")
  expect_error(es_intraday_test(b, ev, alternative = "both"), class = "eventstudyfin_error_input")
  expect_error(es_intraday_test(b, ev, init_window = 0), class = "eventstudyfin_error_input")
  expect_error(es_intraday_test(b, ev, model = "market"), class = "eventstudyfin_error_missing_role")
  expect_error(es_intraday_test(b, ev, value = "ar"), class = "eventstudyfin_error_missing_column")
  expect_error(es_intraday_test(b, transform(ev, event_time = "2024-01-10 10:02")),
               class = "eventstudyfin_error_column_type")
  expect_error(es_intraday_test(b, ev, control_days = 1:3), class = "eventstudyfin_error_input")
  expect_error(es_intraday_test(rbind(b, b), ev), class = "eventstudyfin_error_duplicate")
  expect_error(es_intraday_test(b, rbind(ev, ev)), class = "eventstudyfin_error_duplicate")
  expect_error(es_intraday_test(b, data.frame(firm = "Z", event_time = ev$event_time)),
               class = "eventstudyfin_error_no_events")
  # too few control days to ever reject is a warning
  expect_warning(es_intraday_test(b, ev, init_window = 1, p = 0.05),
                 class = "eventstudyfin_warning_few_controls")
})

test_that("squared returns detect an intraday volatility shock", {
  set.seed(11)
  b <- minute_bars(n_days = 40)
  shock <- b$time >= at("2024-02-09 10:10") & b$time < at("2024-02-09 10:30")
  b$ret[shock] <- b$ret[shock] * 5
  b$sq <- b$ret^2
  ev <- data.frame(firm = "A", event_time = at(c("2024-02-09 10:10", "2024-02-09 10:40")))
  it <- es_intraday_test(b, ev, value = "sq", alternative = "greater", init_window = 5)
  expect_true(it$events$significant[1])
  expect_equal(it$events$stop[1], "next_event")
  expect_false(it$events$significant[2])
})
