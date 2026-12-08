# One firm on a Monday-to-Friday market (or any set of weekdays), with the
# market return in a separate table.
cal_market <- function(wdays = 1:5, from = "2023-01-02", to = "2024-06-28", seed = 1) {
  set.seed(seed)
  days <- seq(as.Date(from), as.Date(to), by = "day")
  td <- days[as.POSIXlt(days)$wday %in% wdays]
  mk <- data.frame(date = td, mkt = stats::rnorm(length(td), 0, 0.01))
  r <- data.frame(firm = "A", date = td, ret = mk$mkt + stats::rnorm(length(td), 0, 0.01))
  list(days = days, td = td, mk = mk, r = r)
}
cal_data <- function(r, ev, mk, ...) {
  es_data(r, ev, market_data = mk, market = "mkt", min_estimation = 50, quiet = TRUE, ...)
}
ev1 <- data.frame(firm = "A", event_date = as.Date("2024-03-20"))

test_that("es_check_calendar() flags filled weekends, zero returns and long gaps", {
  m <- cal_market()
  ok <- es_check_calendar(m$td, market = m$mk$mkt)
  expect_s3_class(ok, "es_source_check")
  expect_equal(ok$status, rep("pass", 3))
  expect_equal(es_check_calendar(m$td)$status, c("pass", "skip", "pass"))
  expect_equal(es_check_calendar(m$days)$status[1], "fail")

  z <- m$mk$mkt
  z[seq(5, length(z), by = 25)] <- 0 # holidays carried at the last close
  expect_equal(es_check_calendar(m$td, market = z)$status[2], "fail")
  expect_match(es_check_calendar(m$td, market = z)$message[2], "exactly 0")
  # two zeros are an index that closed unchanged, not a pattern
  z2 <- m$mk$mkt
  z2[c(10, 200)] <- 0
  expect_equal(es_check_calendar(m$td, market = z2)$status[2], "pass")

  gap <- m$td[m$td < as.Date("2023-06-01") | m$td > as.Date("2023-07-15")]
  expect_equal(es_check_calendar(gap)$status[3], "fail")
  expect_equal(es_check_calendar(gap, max_gap = 60)$status[3], "pass")

  expect_error(es_check_calendar(c(m$td, m$td[1])), class = "eventstudyfin_error_calendar")
  expect_error(es_check_calendar(m$td, market = 1:3), class = "eventstudyfin_error_calendar")
})

test_that("calendar checks hold for any weekend and allow sparse weekend sessions", {
  # Sunday to Thursday (Egypt, Bangladesh), and a Monday-to-Friday market
  # with a few Saturday sessions (makeup days, India's Diwali session)
  sun_thu <- cal_market(wdays = 0:4)$td
  expect_equal(es_check_calendar(sun_thu)$status[1], "pass")
  m <- cal_market()
  sat <- m$days[as.POSIXlt(m$days)$wday == 6][c(3, 20, 40, 60)]
  expect_equal(es_check_calendar(sort(c(m$td, sat)))$status[1], "pass")
  # a six-day week (Saturday sessions, as many markets once had) is a real week
  expect_equal(es_check_calendar(cal_market(wdays = 1:6)$td)$status[1], "pass")
})

test_that("a day missing from the market data is reported, not silently dropped", {
  m <- cal_market()
  d0 <- cal_data(m$r, ev1, m$mk)
  expect_no_warning(cal_data(m$r, ev1, m$mk))
  gap <- as.Date("2024-03-15")
  expect_warning(d1 <- cal_data(m$r, ev1, m$mk[m$mk$date != gap, ]),
    "1 firm return falls on dates missing from the trading calendar",
    class = "eventstudyfin_warning_calendar"
  )
  # the lost day shifts every earlier event day
  expect_equal(
    d1$panel$date[d1$panel$event_time == -10],
    d0$panel$date[d0$panel$event_time == -11]
  )
})

test_that("weekends and holidays filled by a vendor are flagged", {
  m <- cal_market()
  wk <- m$days[!as.POSIXlt(m$days)$wday %in% 1:5]
  mk <- rbind(m$mk, data.frame(date = wk, mkt = 0))
  r <- rbind(m$r, data.frame(firm = "A", date = wk, ret = 0))
  w <- character()
  withCallingHandlers(cal_data(r, ev1, mk), eventstudyfin_warning_calendar = function(c) {
    w <<- c(w, conditionMessage(c))
    invokeRestart("muffleWarning")
  })
  expect_length(w, 2)
  expect_match(w[1], "all seven days of the week")
  expect_match(w[2], "exactly 0 on 154 of")

  # holidays filled with the last close, and a calendar you pass taken as given
  mk <- m$mk
  mk$mkt[seq(5, nrow(mk), by = 25)] <- 0
  expect_warning(cal_data(m$r, ev1, mk), "exactly 0", class = "eventstudyfin_warning_calendar")
  expect_no_warning(cal_data(m$r, ev1, mk, calendar = m$td))
})

test_that("a long gap in the market data is flagged", {
  m <- cal_market()
  keep <- m$mk$date < as.Date("2023-06-01") | m$mk$date > as.Date("2023-07-15")
  r <- m$r[keep, ]
  expect_warning(cal_data(r, ev1, m$mk[keep, ]), "skips more than 20 calendar days",
    class = "eventstudyfin_warning_calendar"
  )
})

test_that("drop reasons name windows that leave the trading calendar", {
  m <- cal_market()
  ev <- data.frame(firm = "A", event_date = as.Date(c("2023-02-15", "2024-03-20", "2024-06-24")))
  d <- cal_data(m$r, ev, m$mk, estimation_window = c(-100, -11))
  expect_equal(d$events$status, c("dropped", "ok", "dropped"))
  expect_match(d$events$reason[1], "insufficient estimation data \\(22 < min_estimation = 50, 68 days outside")
  expect_match(d$events$reason[3], "missing event-window returns \\(6 > max_missing_event = 0, 6 days outside")
})

test_that("exchange reads announcement times in the exchange's time zone", {
  m <- cal_market()
  ev <- data.frame(firm = "A")
  # 15:30 in Ho Chi Minh City is after the HOSE close (14:45), but 08:30 UTC
  ev$event_date <- as.POSIXct("2024-03-20 08:30", tz = "UTC")
  expect_warning(d <- cal_data(m$r, ev, m$mk, after_close = "14:45"),
    "in UTC", class = "eventstudyfin_warning_timezone"
  )
  expect_equal(d$events$trading_date, as.Date("2024-03-20"))
  expect_message(
    d <- es_data(m$r, ev, market_data = m$mk, market = "mkt", min_estimation = 50, exchange = "HOSE"),
    "XSTC 14:45 Asia/Ho_Chi_Minh"
  )
  expect_equal(d$events$trading_date, as.Date("2024-03-21"))
  expect_identical(cal_data(m$r, ev, m$mk, exchange = es_exchange("XSTC"))$events$trading_date, d$events$trading_date)
  # an explicit close wins over the profile
  d <- cal_data(m$r, ev, m$mk, exchange = "HOSE", after_close = "16:00")
  expect_equal(d$events$trading_date, as.Date("2024-03-20"))
  # a time without a zone is the exchange's local clock
  ev$event_date <- as.POSIXct("2024-03-20 15:30")
  expect_equal(cal_data(m$r, ev, m$mk, exchange = "HOSE")$events$trading_date, as.Date("2024-03-21"))
  ev$event_date <- as.POSIXct("2024-03-20 14:30")
  expect_equal(cal_data(m$r, ev, m$mk, exchange = "HOSE")$events$trading_date, as.Date("2024-03-20"))
  # dates carry no clock, so `exchange` leaves them alone
  expect_equal(cal_data(m$r, ev1, m$mk, exchange = "HOSE")$events$trading_date, as.Date("2024-03-20"))
})

test_that("exchange and after_close can differ by event", {
  m <- cal_market()
  ev <- data.frame(
    firm = "A", listing = c("HOSE", "NYSE", "NYSE", NA),
    close = c(NA, "13:00", NA, NA)
  )
  ev$event_date <- as.POSIXct(c(
    "2024-03-20 08:00", # 15:00 Ho Chi Minh: after the close
    "2023-11-24 18:30", # 13:30 New York on a half day: after its 13:00 close
    "2023-07-10 19:30", # 15:30 New York (summer time): before the close
    "2023-05-10 23:00" # no exchange: read in UTC, no close rule
  ), tz = "UTC")
  d <- cal_data(m$r, ev, m$mk, exchange = "listing", after_close = "close", overlap = "flag")
  expect_equal(d$events$event_date, as.Date(c("2024-03-21", "2023-11-25", "2023-07-10", "2023-05-10")))
  expect_equal(d$events$trading_date[2], as.Date("2023-11-27"))

  ev$close[1] <- "3pm"
  expect_error(cal_data(m$r, ev, m$mk, exchange = "listing", after_close = "close"),
    class = "eventstudyfin_error_column_type"
  )
  expect_error(cal_data(m$r, ev, m$mk, exchange = "NOPE"), class = "eventstudyfin_error_exchange")
  ev$listing[1] <- "NOPE"
  expect_error(cal_data(m$r, ev, m$mk, exchange = "listing"), class = "eventstudyfin_error_exchange")
})

test_that("an exchange without a recorded close is not given one", {
  m <- cal_market()
  ev <- data.frame(firm = "A", event_date = as.POSIXct("2024-03-20 17:00", tz = "Pacific/Auckland"))
  expect_true(is.na(es_exchange("XNZE")$close))
  expect_warning(d <- cal_data(m$r, ev, m$mk, exchange = "XNZE"),
    "No closing time is recorded for `XNZE`", class = "eventstudyfin_warning_exchange"
  )
  expect_equal(d$events$trading_date, as.Date("2024-03-20"))
})

test_that("zero_volume = 'missing' treats zero-volume days as days without a trade", {
  m <- cal_market()
  r <- m$r
  r$vol <- ifelse(seq_len(nrow(r)) %% 7 == 0, 0, 1e-3)
  keep <- cal_data(r, ev1, m$mk, volume = "vol")
  miss <- cal_data(r, ev1, m$mk, volume = "vol", zero_volume = "missing", max_missing_event = 5)
  zero <- match(r$date[r$vol == 0], miss$panel$date)
  zero <- zero[!is.na(zero)]
  expect_true(all(is.na(miss$panel$ret[zero])))
  expect_false(anyNA(keep$panel$ret[zero]))
  expect_lt(miss$events$n_estimation, keep$events$n_estimation)

  # with prices, the zero-volume price is no trade, so the next return is missing too
  r$price <- 100 * cumprod(1 + r$ret)
  p <- cal_data(r, ev1, m$mk,
    price = "price", volume = "vol", zero_volume = "missing",
    max_missing_event = 10
  )
  after <- match(r$date[which(r$vol == 0) + 1], p$panel$date)
  expect_true(all(is.na(p$panel$ret[after[!is.na(after)]])))
  expect_error(cal_data(r, ev1, m$mk, zero_volume = "missing"), class = "eventstudyfin_error_missing_role")
})

test_that("overlaps compare dates when a firm's events use different calendars", {
  # `vn` lacks the first 30 trading days, so its day counts trail `us` by 30:
  # comparing positions instead of dates would miss this overlap
  m <- cal_market()
  mk <- data.frame(date = m$td, us = m$mk$mkt, vn = m$mk$mkt)
  mk$vn[1:30] <- NA
  ev <- data.frame(firm = "A", event_date = m$td[c(250, 253)], index = c("us", "vn"))
  d <- es_data(m$r, ev,
    market_data = mk, factors = c(us = "us", vn = "vn"), market_by = "index",
    estimation_window = c(-100, -11), event_window = c(-5, 10), min_estimation = 50,
    overlap = "flag", quiet = TRUE
  )
  expect_equal(d$events$overlap, rep("overlapping_event_window", 2))
})

test_that("weekly and monthly calendars skip the gap rule", {
  months <- seq(as.Date("2015-02-01"), by = "month", length.out = 60) - 1
  expect_equal(es_check_calendar(months)$status, c("pass", "skip", "skip"))
  weeks <- seq(as.Date("2015-01-02"), by = "week", length.out = 200)
  expect_equal(es_check_calendar(weeks)$status[3], "skip")
})

test_that("news after the close goes to the next session under every nontrading rule", {
  m <- cal_market()
  ev <- data.frame(firm = "A", event_date = as.POSIXct("2024-03-22 17:00", tz = "America/New_York"))
  for (rule in c("next", "previous", "drop")) {
    d <- cal_data(m$r, ev, m$mk, exchange = "NYSE", nontrading_event = rule)
    expect_equal(d$events$trading_date, as.Date("2024-03-25"), info = rule)
  }
  # a weekend date without a clock still follows the rule
  sat <- data.frame(firm = "A", event_date = as.Date("2024-03-23"))
  expect_equal(cal_data(m$r, sat, m$mk, nontrading_event = "previous")$events$trading_date, as.Date("2024-03-22"))
})
