outcome_data <- function() {
  sim <- es_simulate(n_events = 15, abnormal_volume = 0.7, volume = TRUE, seed = 4,
                     pre_days = 140, post_days = 25)
  list(sim = sim, d = es_data(sim$returns, sim$events, market = "mkt", volume = "turnover",
                              estimation_window = c(-130, -11), event_window = c(-5, 10),
                              min_estimation = 60, quiet = TRUE))
}

test_that("es_outcome on log turnover reproduces es_volume", {
  o <- outcome_data()
  for (m in c("mean", "market")) {
    v <- es_volume(o$d, model = m, constant = 0.001)
    a <- es_outcome(o$d, "turnover", data = o$sim$returns, transform = "log", constant = 0.001, model = m)
    expect_equal(a$ar$ar, v$ar$ar)
    expect_equal(a$ar$sar, v$ar$sar)
  }
  expect_match(a$model$label, "log turnover")
  expect_identical(a$spec$outcome, "turnover")
})

test_that("first differences, zero and market-adjusted models (known answers)", {
  o <- outcome_data()
  r <- o$sim$returns
  f <- es_outcome(o$d, "turnover", data = r, transform = "diff")
  id <- f$params$event_id[1]
  firm <- f$params$firm[1]
  rf <- r[r$firm == firm, ]
  rf <- rf[order(rf$date), ]
  dv <- c(NA, diff(rf$turnover))
  p <- o$d$panel[o$d$panel$event_id == id, ]
  v <- dv[match(p$date, rf$date)]
  got <- f$ar[f$ar$event_id == id & f$ar$window == "event", ]
  expect_equal(got$ar, v[p$window == "event"] - mean(v[p$window == "estimation"], na.rm = TRUE))

  z <- es_outcome(o$d, "turnover", data = r, model = "zero")
  g <- z$ar[z$ar$event_id == id, ]
  expect_equal(g$ar, g$ret)
  expect_equal(z$params$sigma[1], sqrt(mean(g$ret[g$window == "estimation"]^2, na.rm = TRUE)))

  # a date-level index column, transformed like the outcome
  r$index <- 0.004 + 0.001 * sin(as.numeric(r$date))
  ma <- es_outcome(o$d, "turnover", data = r, transform = "log", model = "market_adjusted", market = "index")
  h <- ma$ar[ma$ar$event_id == id & ma$ar$window == "event", ]
  expect_equal(h$ar, h$ret - log(0.004 + 0.001 * sin(as.numeric(h$date))))
})

test_that("asinh keeps signs, non-finite values become missing with a message", {
  o <- outcome_data()
  r <- o$sim$returns
  r$flow <- r$ret * 1e6
  a <- es_outcome(o$d, "flow", data = r, transform = "asinh")
  row <- a$ar[a$ar$window == "event", ][1, ]
  expect_equal(row$ret, asinh(1e6 * r$ret[r$firm == row$firm & r$date == row$date]))
  p <- o$d$panel[o$d$panel$event_id == o$d$panel$event_id[1] & o$d$panel$event_time %in% 0:2, ]
  r$turnover[r$firm == p$firm[1] & r$date %in% p$date] <- 0
  expect_message(es_outcome(o$d, "turnover", data = r, transform = "log"), "not finite")
  expect_equal(
    es_outcome(o$d, "turnover", data = r, transform = function(v) 2 * v)$ar$ret,
    2 * es_outcome(o$d, "turnover", data = r)$ar$ret
  )
})

test_that("event-time outcome data, guards and refusals", {
  o <- outcome_data()
  p <- o$d$panel
  et <- data.frame(event_id = p$event_id, event_time = p$event_time, spread = exp(p$ret))
  a <- es_outcome(o$d, "spread", data = et)
  expect_equal(a$ar$ret, exp(p$ret)[match(paste(a$ar$event_id, a$ar$event_time), paste(p$event_id, p$event_time))])

  f <- es_outcome(o$d, "turnover", data = o$sim$returns, transform = "log", constant = 1e-4)
  expect_error(es_bhar(f), "do not apply to turnover")
  expect_error(es_value(f), "need returns, not turnover")

  d_et <- es_data(data.frame(firm = p$firm, event_time = p$event_time, ret = p$ret, mkt = p$market),
                  event_time = "event_time", market = "mkt", estimation_window = c(-130, -11),
                  event_window = c(-5, 10), min_estimation = 60, quiet = TRUE)
  expect_error(es_outcome(d_et, "turnover", data = o$sim$returns), "calendar dates")
  et$event_id <- p$firm
  expect_error(es_outcome(d_et, "spread", data = et, model = "market"), class = "eventstudyfin_error_model")
  expect_error(es_outcome(o$d, "nope", data = o$sim$returns), class = "eventstudyfin_error_missing_column")
  expect_error(es_outcome(o$d, "turnover", data = o$sim$returns, transform = "log", constant = -1), "non-negative")
})
