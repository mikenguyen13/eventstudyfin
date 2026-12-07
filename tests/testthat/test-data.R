test_that("es_data builds windows on the trading calendar", {
  d <- small_data()
  expect_s3_class(d, "es_data")
  expect_true(all(d$events$status == "ok"))
  ev1 <- d$panel[d$panel$event_id == d$events$event_id[1], ]
  expect_equal(range(ev1$event_time[ev1$window == "estimation"]), c(-130L, -11L))
  expect_equal(range(ev1$event_time[ev1$window == "event"]), c(-5L, 10L))
  # day 0 is the event date and relative days are consecutive trading days
  d0 <- ev1$date[ev1$event_time == 0]
  expect_equal(d0, d$events$trading_date[1])
  cal <- d$calendar
  expect_equal(match(ev1$date, cal) - match(d0, cal), ev1$event_time)
  expect_true("mktrf" %in% names(d$panel))
  expect_equal(d$panel$mktrf, d$panel$market - d$panel$rf)
})

test_that("missing columns give classed, actionable errors", {
  sim <- small_sim()
  err <- expect_error(es_data(sim$returns, sim$events, ret = "RET"),
    class = "eventstudyfin_error_missing_column"
  )
  expect_match(conditionMessage(err), "RET")
  expect_match(conditionMessage(err), "i Fix:")
  expect_error(es_data(sim$returns, sim$events, market = "vwretd"),
    class = "eventstudyfin_error_missing_column"
  )
  expect_error(es_data(sim$returns, NULL), class = "eventstudyfin_error_input")
  expect_error(es_data(as.list(sim$returns), sim$events), class = "eventstudyfin_error_input")
})

test_that("window arguments are validated", {
  sim <- small_sim()
  expect_error(
    es_data(sim$returns, sim$events,
      estimation_window = c(-100, 0),
      event_window = c(-5, 5)
    ),
    class = "eventstudyfin_error_window"
  )
  expect_error(es_data(sim$returns, sim$events, event_window = c(5, -5)),
    class = "eventstudyfin_error_window"
  )
  expect_error(es_data(sim$returns, sim$events, event_window = c(-1.5, 1)),
    class = "eventstudyfin_error_window"
  )
  expect_error(
    es_data(sim$returns, sim$events,
      estimation_window = c(-50, -11),
      min_estimation = 100
    ),
    class = "eventstudyfin_error_window"
  )
})

test_that("return scale checks catch percent and impossible returns", {
  sim <- small_sim()
  r <- sim$returns
  r$ret <- r$ret * 100
  err <- expect_error(es_data(r, sim$events), class = "eventstudyfin_error_return_scale")
  expect_match(conditionMessage(err), "percent")
  r <- sim$returns
  r$ret[1] <- -1.5
  expect_error(es_data(r, sim$events), class = "eventstudyfin_error_return_scale")
  r2 <- sim$returns
  r2$ret <- as.character(r2$ret)
  expect_error(es_data(r2, sim$events), class = "eventstudyfin_error_column_type")
})

test_that("duplicates are rejected", {
  sim <- small_sim()
  r <- rbind(sim$returns, sim$returns[1, ])
  expect_error(es_data(r, sim$events), class = "eventstudyfin_error_duplicate")
  e <- rbind(sim$events, sim$events[1, ])
  expect_error(es_data(sim$returns, e), class = "eventstudyfin_error_duplicate")
  # inconsistent market values on one date
  r3 <- sim$returns
  shared <- names(which(table(r3$date) > 1))[1]
  i <- which(r3$date == as.Date(shared))[1]
  r3$mkt[i] <- r3$mkt[i] + 0.01
  expect_error(es_data(r3, sim$events, market = "mkt"), class = "eventstudyfin_error_duplicate")
})

test_that("non-trading event dates roll as requested", {
  sim <- small_sim()
  d <- es_data(sim$returns, sim$events,
    market = "mkt", estimation_window = c(-130, -11),
    min_estimation = 60, quiet = TRUE
  )
  cal <- d$calendar
  # move event 1 to the Saturday after a Friday trading day
  fri <- cal[as.POSIXlt(cal)$wday == 5]
  target <- fri[length(fri) %/% 2]
  ev <- sim$events
  ev$event_date[1] <- target + 1
  dn <- es_data(sim$returns, ev,
    market = "mkt", estimation_window = c(-130, -11),
    min_estimation = 60, quiet = TRUE
  )
  expect_equal(dn$events$trading_date[1], cal[match(target, cal) + 1])
  dp <- es_data(sim$returns, ev,
    market = "mkt", estimation_window = c(-130, -11),
    min_estimation = 60, nontrading_event = "previous", quiet = TRUE
  )
  expect_equal(dp$events$trading_date[1], target)
  dd <- es_data(sim$returns, ev,
    market = "mkt", estimation_window = c(-130, -11),
    min_estimation = 60, nontrading_event = "drop", quiet = TRUE
  )
  expect_equal(dd$events$status[1], "dropped")
  expect_match(dd$events$reason[1], "not a trading day")
})

test_that("events are dropped with reasons and a message", {
  sim <- small_sim()
  ev <- sim$events
  ev$firm[1] <- "UNKNOWN"
  ev$event_date[2] <- as.Date("1990-01-01")
  expect_message(
    d <- es_data(sim$returns, ev,
      market = "mkt", estimation_window = c(-130, -11),
      min_estimation = 60
    ),
    "Dropped 2 of"
  )
  expect_equal(d$events$reason[1], "firm not found in returns")
  expect_equal(d$events$reason[2], "event date outside the trading calendar")
  expect_false(any(d$panel$event_id %in% d$events$event_id[1:2]))
  ev$firm <- "UNKNOWN"
  ev$event_date <- sim$events$event_date
  ev$firm <- paste0(ev$firm, seq_len(nrow(ev)))
  expect_error(es_data(sim$returns, ev, quiet = TRUE), class = "eventstudyfin_error_no_events")
})

test_that("thin trading: min_estimation and max_missing_event rules", {
  sim <- small_sim()
  r <- sim$returns
  f1 <- sim$events$firm[1]
  f2 <- sim$events$firm[2]
  e2 <- sim$events$event_date[2]
  # firm 1 loses most of its estimation history
  rows1 <- which(r$firm == f1 & r$date < sim$events$event_date[1])
  r$ret[rows1[1:100]] <- NA
  # firm 2 misses its event-day return
  r$ret[r$firm == f2 & r$date == e2] <- NA
  d <- es_data(r, sim$events,
    market = "mkt", estimation_window = c(-130, -11),
    min_estimation = 60, quiet = TRUE
  )
  expect_equal(d$events$status[1:2], c("dropped", "dropped"))
  expect_match(d$events$reason[1], "insufficient estimation data")
  expect_match(d$events$reason[2], "missing event-window returns")
  d2 <- es_data(r, sim$events,
    market = "mkt", estimation_window = c(-130, -11),
    min_estimation = 60, max_missing_event = 1, quiet = TRUE
  )
  expect_equal(d2$events$status[2], "ok")
  f <- es_fit(d2, quiet = TRUE)
  car <- es_car(f, c(-1, 1))
  expect_equal(car$n_days[car$firm == f2], 2L)
  # missing days do not shift the event clock
  p2 <- d2$panel[d2$panel$firm == f2, ]
  expect_true(is.na(p2$ret[p2$event_time == 0]))
  expect_equal(p2$date[p2$event_time == 0], e2)
})

test_that("overlapping events are flagged, dropped or rejected", {
  sim <- small_sim()
  ev <- sim$events
  extra <- ev[1, ]
  d0 <- es_data(sim$returns, sim$events,
    market = "mkt", estimation_window = c(-130, -11),
    min_estimation = 60, quiet = TRUE
  )
  cal <- d0$calendar
  extra$event_date <- cal[match(ev$event_date[1], cal) + 3]
  ev2 <- rbind(ev, extra)
  d <- es_data(sim$returns, ev2,
    market = "mkt", estimation_window = c(-130, -11),
    event_window = c(-5, 10), min_estimation = 60, quiet = TRUE
  )
  expect_equal(sum(d$events$overlap == "overlapping_event_window"), 2)
  expect_true(all(d$events$status == "ok"))
  dd <- es_data(sim$returns, ev2,
    market = "mkt", estimation_window = c(-130, -11),
    event_window = c(-5, 10), min_estimation = 60, overlap = "drop", quiet = TRUE
  )
  expect_equal(sum(dd$events$status == "dropped"), 1)
  expect_equal(dd$events$status[nrow(dd$events)], "dropped")
  expect_error(
    es_data(sim$returns, ev2,
      market = "mkt", estimation_window = c(-130, -11),
      min_estimation = 60, overlap = "error", quiet = TRUE
    ),
    class = "eventstudyfin_error_overlap"
  )
  # an event 60 days earlier sits inside the later event's estimation window
  extra$event_date <- cal[match(ev$event_date[1], cal) - 60]
  d3 <- es_data(sim$returns, rbind(ev, extra),
    market = "mkt",
    estimation_window = c(-130, -11), min_estimation = 50, quiet = TRUE
  )
  expect_equal(d3$events$overlap[1], "contaminated_estimation")
})

test_that("overlap = \"mask\" keeps the event and fits as with dummies", {
  sim <- small_sim()
  ev <- sim$events
  cal <- sort(unique(sim$returns$date))
  extra <- ev[1, ]
  extra$event_date <- cal[match(ev$event_date[1], cal) - 60]
  args <- list(sim$returns, rbind(ev, extra),
    market = "mkt",
    estimation_window = c(-130, -11), min_estimation = 50, quiet = TRUE
  )
  m <- do.call(es_data, args)
  f <- do.call(es_data, c(args, overlap = "flag"))
  expect_identical(m$spec$overlap, "mask")
  expect_true(all(m$events$status == "ok"))
  later <- m$events$event_id[1]
  gone <- m$panel$event_id == later & is.na(m$panel$ret)
  expect_equal(range(m$panel$event_time[gone]), c(-70, -50))
  expect_equal(m$events$n_estimation, f$events$n_estimation - c(21, rep(0, nrow(ev))))
  # Karafiath (1988): one dummy per contaminated day gives the same fit
  p <- f$panel[f$panel$event_id == later & f$panel$window == "estimation", ]
  dummy <- stats::relevel(factor(ifelse(p$event_time %in% -70:-50, p$event_time, 0)), "0")
  ols <- stats::coef(stats::lm(ret ~ market + dummy, data = p))[1:2]
  fit <- es_fit(m, quiet = TRUE)$params
  expect_equal(unname(ols), unlist(fit[fit$event_id == later, c("alpha", "beta_market")], use.names = FALSE))
  expect_message(do.call(es_data, utils::modifyList(args, list(quiet = FALSE))), "21 estimation-window returns")
})

test_that("market_data and repeated-column inputs give identical panels", {
  sim <- small_sim()
  fac <- unique(sim$returns[c("date", "mkt", "rf", "smb", "hml")])
  a <- es_data(sim$returns, sim$events,
    market = "mkt", rf = "rf",
    factors = c(smb = "smb", hml = "hml"), estimation_window = c(-130, -11),
    min_estimation = 60, quiet = TRUE
  )
  b <- es_data(sim$returns[c("firm", "date", "ret")], sim$events,
    market_data = fac,
    market = "mkt", rf = "rf", factors = c(smb = "smb", hml = "hml"),
    estimation_window = c(-130, -11), min_estimation = 60, quiet = TRUE
  )
  expect_equal(a$panel, b$panel)
})

test_that("event-time layout matches the calendar layout", {
  d <- small_data()
  p <- d$panel
  et <- p[!is.na(p$ret), c("firm", "event_time", "ret", "market")]
  names(et)[4] <- "mkt"
  d2 <- es_data(et,
    event_time = "event_time", market = "mkt",
    estimation_window = c(-130, -11), event_window = c(-5, 10),
    min_estimation = 60, quiet = TRUE
  )
  f1 <- es_fit(d)
  f2 <- es_fit(d2)
  expect_equal(f1$params$beta_market, f2$params$beta_market)
  expect_equal(es_car(f1)$car, es_car(f2)$car)
  expect_equal(es_test(f1, "bmp")$statistic, es_test(f2, "bmp")$statistic)
  expect_error(es_data(et, sim_events, event_time = "event_time"),
    class = "eventstudyfin_error_input"
  )
  et_dup <- rbind(et, et[1, ])
  expect_error(es_data(et_dup, event_time = "event_time"), class = "eventstudyfin_error_duplicate")
})

test_that("extra event columns are carried into CAR output", {
  d <- small_data()
  f <- es_fit(d)
  car <- es_car(f)
  expect_true(all(c("size", "true_beta") %in% names(car)))
})

test_that("factor role names are validated", {
  sim <- small_sim()
  expect_error(es_data(sim$returns, sim$events, factors = c(market = "mkt")),
    class = "eventstudyfin_error_input"
  )
  expect_error(es_data(sim$returns, sim$events, factors = c(a = "smb", a = "hml")),
    class = "eventstudyfin_error_input"
  )
})

test_that("overlap and contamination are checked independently", {
  sim <- es_simulate(n_events = 1, seed = 4, pre_days = 300, post_days = 40)
  r <- sim$returns
  cal <- sort(unique(r$date))
  # A at 160; B at 260 (A's event window sits in B's estimation window);
  # C at 265 (overlaps B and is also contaminated by A)
  ev <- data.frame(firm = "F001", event_date = cal[c(160, 260, 265)])
  d <- es_data(r, ev,
    market = "mkt", estimation_window = c(-130, -11),
    event_window = c(-5, 10), min_estimation = 30, quiet = TRUE
  )
  expect_equal(d$events$overlap, c("none", "both", "both"))
  dd <- es_data(r, ev,
    market = "mkt", estimation_window = c(-130, -11),
    event_window = c(-5, 10), min_estimation = 30, overlap = "drop", quiet = TRUE
  )
  expect_equal(dd$events$status, c("ok", "dropped", "dropped"))
  # B overlaps C but nothing contaminates B: B kept, C dropped
  ev2 <- data.frame(firm = "F001", event_date = cal[c(260, 265)])
  d2 <- es_data(r, ev2,
    market = "mkt", estimation_window = c(-130, -11),
    event_window = c(-5, 10), min_estimation = 30, overlap = "drop", quiet = TRUE
  )
  expect_equal(d2$events$status, c("ok", "dropped"))
})

test_that("date-times keep their own time zone; after_close rolls forward", {
  s <- small_sim(n = 3)
  d0 <- es_data(s$returns, s$events,
    market = "mkt", estimation_window = c(-130, -11),
    min_estimation = 60, quiet = TRUE
  )
  cal <- d0$calendar
  D <- s$events$event_date[1]
  ev <- s$events
  ev$event_date <- as.POSIXct(paste(format(s$events$event_date), "12:00:00"),
    tz = "America/New_York"
  )
  ev$event_date[1] <- as.POSIXct(paste(format(D), "21:00:00"), tz = "America/New_York")
  d1 <- es_data(s$returns, ev,
    market = "mkt", estimation_window = c(-130, -11),
    min_estimation = 60, quiet = TRUE
  )
  expect_equal(d1$events$trading_date, d0$events$trading_date)
  tk <- as.POSIXct(paste(format(D), "08:00:00"), tz = "Asia/Tokyo")
  expect_equal(posix_to_date(tk), D)
  d2 <- es_data(s$returns, ev,
    market = "mkt", estimation_window = c(-130, -11),
    min_estimation = 60, after_close = "16:00", quiet = TRUE
  )
  expect_equal(d2$events$trading_date[1], cal[match(D, cal) + 1])
  expect_equal(d2$events$trading_date[2:3], d1$events$trading_date[2:3])
  expect_error(es_data(s$returns, s$events, market = "mkt", after_close = "16:00"),
    class = "eventstudyfin_error_column_type"
  )
  expect_error(es_data(s$returns, s$events, after_close = "4pm"),
    class = "eventstudyfin_error_input"
  )
})

test_that("post-event estimation windows are allowed", {
  s <- es_simulate(n_events = 8, seed = 3, pre_days = 20, post_days = 150)
  d <- es_data(s$returns, s$events,
    market = "mkt", estimation_window = c(11, 140),
    event_window = c(-5, 10), min_estimation = 60, quiet = TRUE
  )
  f <- es_fit(d)
  expect_equal(nrow(f$params), 8)
  expect_true(all(f$ar$event_time[f$ar$window == "estimation"] >= 11))
  expect_error(
    es_data(s$returns, s$events, estimation_window = c(5, 140), event_window = c(-5, 10)),
    class = "eventstudyfin_error_window"
  )
})

test_that("es_data accepts bare column names as well as strings", {
  r <- sim_returns
  names(r)[names(r) == "mkt"] <- "vwretd"
  a <- es_data(r, sim_events, market = vwretd, quiet = TRUE)
  b <- es_data(r, sim_events, market = "vwretd", quiet = TRUE)
  expect_identical(a$panel, b$panel)
  col <- "vwretd"
  expect_identical(es_data(r, sim_events, market = col, quiet = TRUE)$panel, b$panel)
  expect_identical(
    event_study(r, sim_events, market = vwretd, quiet = TRUE)$tests,
    event_study(r, sim_events, market = "vwretd", quiet = TRUE)$tests
  )
})

test_that("an event_id column of events is used by default", {
  sim <- small_sim(n = 4)
  ev <- sim$events
  ev$event_id <- paste0("e", seq_len(nrow(ev)))
  d <- es_data(sim$returns, ev, market = "mkt", quiet = TRUE)
  expect_equal(d$events$event_id, ev$event_id)
})

test_that("per-event windows: each event is fitted on its own windows", {
  sim <- small_sim(n = 6)
  ev <- sim$events
  ev$es <- c(-200L, -150L, -250L, -120L, -200L, -180L)
  ev$ee <- c(-11L, -21L, -6L, -11L, -31L, -11L)
  ev$vs <- c(-5L, -10L, -1L, -3L, -20L, -2L)
  ev$ve <- c(5L, 10L, 1L, 3L, 20L, 2L)
  d <- es_data(sim$returns, ev,
    market = "mkt", estimation_window = c("es", "ee"),
    event_window = c("vs", "ve"), min_estimation = 60, quiet = TRUE
  )
  expect_true(d$spec$per_event)
  expect_equal(d$spec$estimation_window, c(-250L, -6L))
  expect_equal(d$spec$event_window, c(-20L, 20L))
  p <- as.data.frame(d$panel)
  rng <- function(w) t(sapply(split(p$event_time[p$window == w], p$event_id[p$window == w]), range))
  expect_equal(unname(rng("estimation")[d$events$event_id, ]), unname(cbind(ev$es, ev$ee)))
  expect_equal(unname(rng("event")[d$events$event_id, ]), unname(cbind(ev$vs, ev$ve)))
  f <- es_fit(d, quiet = TRUE)
  car <- es_car(f, d$spec$event_window)
  for (i in seq_len(nrow(ev))) {
    di <- es_data(sim$returns, ev[i, ],
      market = "mkt", estimation_window = c(ev$es[i], ev$ee[i]),
      event_window = c(ev$vs[i], ev$ve[i]), min_estimation = 60, quiet = TRUE
    )
    fi <- es_fit(di, quiet = TRUE)
    expect_equal(f$params$beta_market[i], fi$params$beta_market)
    # the span of all event windows gives each event its own full window
    expect_equal(car$car[i], es_car(fi, c(ev$vs[i], ev$ve[i]))$car)
    expect_equal(car$n_days[i], ev$ve[i] - ev$vs[i] + 1L)
  }
  # a test window keeps the days inside each event's own window
  expect_equal(es_car(f, c(-5, 5))$n_days, pmin(ev$ve, 5L) - pmax(ev$vs, -5L) + 1L)
  # a fixed window can be mixed with per-event columns
  dm <- es_data(sim$returns, ev,
    market = "mkt", estimation_window = c("es", "ee"), event_window = c(-1, 1),
    min_estimation = 60, quiet = TRUE
  )
  expect_equal(range(dm$panel$event_time[dm$panel$window == "event"]), c(-1L, 1L))
  expect_s3_class(es_test(f, window = list(c(-1, 1), c(-5, 5))), "tbl_df")
  expect_error(es_att(d), class = "eventstudyfin_error_window")
})

test_that("per-event windows are validated", {
  sim <- small_sim(n = 3)
  ev <- sim$events
  ev$es <- -200L
  ev$ee <- c(-11L, -11L, 0L)
  ev$vs <- -5L
  ev$ve <- 5L
  expect_error(
    es_data(sim$returns, ev,
      market = "mkt", estimation_window = c("es", "ee"),
      event_window = c("vs", "ve"), quiet = TRUE
    ),
    "overlap for 1 event",
    class = "eventstudyfin_error_window"
  )
  ev$ee <- -11L
  ev$vs[2] <- 6L
  expect_error(
    es_data(sim$returns, ev,
      market = "mkt", estimation_window = c("es", "ee"),
      event_window = c("vs", "ve"), quiet = TRUE
    ),
    "start <= end"
  )
  expect_error(es_data(sim$returns, ev, market = "mkt", estimation_window = c("es", "nope"), quiet = TRUE),
    class = "eventstudyfin_error_missing_column"
  )
  expect_error(es_data(sim_event_time, event_time = "event_time", estimation_window = c("es", "ee")),
    class = "eventstudyfin_error_window"
  )
})

test_that("overlap flags use each event's own windows", {
  sim <- small_sim(n = 2)
  r <- sim$returns
  ev <- data.frame(
    firm = sim$events$firm[1], event_date = sim$events$event_date[1] + c(0, 14),
    es = -150L, ee = -21L, vs = c(-1L, -1L), ve = c(1L, 1L)
  )
  ok <- es_data(r, ev,
    market = "mkt", estimation_window = c("es", "ee"), event_window = c("vs", "ve"),
    min_estimation = 60, quiet = TRUE
  )
  expect_equal(ok$events$overlap, c("none", "none"))
  ev$ve[1] <- 20L
  hit <- es_data(r, ev,
    market = "mkt", estimation_window = c("es", "ee"), event_window = c("vs", "ve"),
    min_estimation = 60, quiet = TRUE
  )
  expect_true(all(hit$events$overlap %in% c("overlapping_event_window", "both")))
})

test_that("market_by gives each event the trading calendar of its own index", {
  set.seed(9)
  days <- seq(as.Date("2021-01-04"), by = "day", length.out = 480)
  days <- days[as.POSIXlt(days)$wday %in% 1:5]
  holidays <- days[c(295, 302)]
  md <- data.frame(
    date = days, mkt = stats::rnorm(length(days), 0, 0.01),
    nikkei = stats::rnorm(length(days), 0, 0.01)
  )
  md$nikkei[days %in% holidays] <- NA
  jp_days <- days[!days %in% holidays]
  r <- rbind(
    data.frame(firm = "US1", date = days, ret = stats::rnorm(length(days), 0, 0.02)),
    data.frame(
      firm = c("JP1", "JP2"), date = rep(jp_days, each = 2),
      ret = stats::rnorm(2 * length(jp_days), 0, 0.02)
    )
  )
  ev <- data.frame(
    firm = c("US1", "JP1", "JP2"), event_date = c(days[300], days[300], holidays[2]),
    home = c("market", "jp", "jp")
  )
  build <- function(...) {
    es_data(r, ev,
      market_data = md, market = "mkt", factors = c(jp = "nikkei"), market_by = "home",
      estimation_window = c(-200, -11), event_window = c(-10, 10), quiet = TRUE, ...
    )
  }
  d <- build()
  p <- split(d$panel, d$panel$firm)
  expect_false(any(p$JP1$date %in% holidays))
  expect_true(all(holidays %in% p$US1$date))
  expect_equal(p$JP1$date[p$JP1$event_time == -10], jp_days[match(days[300], jp_days) - 10])
  expect_equal(sum(is.na(p$JP1$ret)), 0)
  # an event on a Tokyo holiday rolls to the next Tokyo session
  expect_equal(d$events$trading_date[d$events$firm == "JP2"], days[303])
  # exchange calendars supplied by hand give the same clock
  expect_equal(build(calendar = list(market = days, jp = jp_days))$panel, d$panel)
  # one shared calendar keeps the holidays as missing Tokyo returns
  shared <- build(calendar = days, max_missing_event = 2)
  expect_true(any(holidays %in% shared$panel$date[shared$panel$firm == "JP1"]))
  expect_error(build(calendar = list(market = days)), "no trading dates for `jp`",
    class = "eventstudyfin_error_calendar"
  )
  expect_error(es_data(r, ev, market_data = md, market = "mkt", calendar = list(market = days), quiet = TRUE),
    "needs `market_by`",
    class = "eventstudyfin_error_calendar"
  )
})
