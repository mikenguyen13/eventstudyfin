spill_data <- function() {
  days <- as.Date("2024-01-01") + 0:4
  r <- expand.grid(firm = c("A", "B", "C", "D"), date = days, stringsAsFactors = FALSE)
  r$ret <- round(seq(-0.02, 0.02, length.out = nrow(r)), 4)
  r$industry <- ifelse(r$firm %in% c("A", "B", "C"), "x", "y")
  r$cap <- c(A = 1, B = 1, C = 3, D = 1)[r$firm]
  list(r = r, ev = data.frame(firm = "A", event_date = as.Date("2024-01-03")))
}

test_that("rival portfolios: weighted means of related firms (known answers)", {
  s <- spill_data()
  out <- es_spillover(s$r, s$ev, industry = "industry", weight = "cap")
  r <- s$r
  hand <- vapply(
    split(r[r$firm %in% c("B", "C"), ], r$date[r$firm %in% c("B", "C")]),
    function(z) sum(z$cap * z$ret) / sum(z$cap), 1
  )
  expect_equal(out$returns$ret, unname(hand))
  expect_equal(unique(out$returns$firm), "A_2024-01-03|related")
  expect_equal(out$events$n_related, 2)
  expect_equal(out$events$event_firm, "A")
  ew <- es_spillover(s$r, s$ev, industry = "industry")
  expect_equal(ew$returns$ret[1], mean(r$ret[r$firm %in% c("B", "C") & r$date == r$date[1]]))
})

test_that("link tables, exclusion of firms with their own events, minimum size", {
  s <- spill_data()
  links <- data.frame(firm = "A", related = c("C", "D", "Z"))
  out <- es_spillover(s$r, s$ev, links = links)
  expect_equal(out$events$n_related, 2)
  expect_equal(out$returns$ret[1], mean(s$r$ret[s$r$firm %in% c("C", "D") & s$r$date == s$r$date[1]]))
  ev2 <- rbind(s$ev, data.frame(firm = "C", event_date = as.Date("2024-01-04")))
  out2 <- es_spillover(s$r, ev2, industry = "industry")
  expect_equal(out2$events$n_related, c(1, 1))
  expect_equal(nrow(es_spillover(s$r, ev2, industry = "industry", exclude_days = NULL)$events), 2)
  expect_error(es_spillover(s$r, ev2, industry = "industry", min_firms = 2), class = "eventstudyfin_error_no_events")
  expect_error(es_spillover(s$r, s$ev), "exactly one")
})

test_that("market-wide events: dummy coefficients, cumulative effect and surprise slope", {
  set.seed(4)
  days <- seq(as.Date("2020-01-01"), by = "day", length.out = 600)
  y <- rnorm(600, 0, 0.01)
  ev <- data.frame(event_date = days[seq(30, 580, by = 50)], surprise = rnorm(12))
  idx <- match(ev$event_date, days)
  y[idx] <- y[idx] + 0.01 * ev$surprise
  dat <- data.frame(date = days, ret = y, y2 = 2 * y)
  me <- es_market_event(dat, ev, c("ret", "y2"), surprise = "surprise", se = "classical")
  dummy <- seq_along(days) %in% idx
  expect_equal(me$days$estimate[1], mean(y[dummy]) - mean(y[!dummy]))
  expect_equal(me$days$std_error[1], unname(summary(lm(y ~ dummy))$coefficients[2, 2]))
  expect_equal(me$days$estimate[2], 2 * me$days$estimate[1])
  sl <- me$surprise[me$surprise$outcome == "ret" & me$surprise$term == "surprise", ]
  expect_equal(sl$estimate, unname(coef(lm(y[idx] ~ ev$surprise))[2]))

  # windows: one dummy per day, the cumulative effect is their sum
  w <- es_market_event(dat, ev$event_date, "ret", window = c(-1, 1))
  expect_equal(w$days$event_time, -1:1)
  expect_equal(w$cumulative$estimate, sum(w$days$estimate))
  expect_equal(w$n_events, 12)
  expect_s3_class(autoplot(w), "ggplot")
  expect_equal(tidy(w)$event_time, -1:1)
  # an event on a non-trading date moves to the next date
  gap <- dat[-idx[1], ]
  expect_equal(es_market_event(gap, ev, "ret")$n_events, 12)
  expect_error(es_market_event(rbind(dat, dat), ev, "ret"), "one row per date")
})

test_that("market-event results print the cumulative effect and surprise slope", {
  set.seed(4)
  days <- seq(as.Date("2020-01-01"), by = "day", length.out = 300)
  ev <- data.frame(event_date = days[seq(30, 280, by = 50)], surprise = rnorm(6))
  dat <- data.frame(date = days, ret = rnorm(300, 0, 0.01))
  me <- es_market_event(dat, ev, "ret", surprise = "surprise")
  out <- capture.output(print(me))
  expect_match(out[1], "<es_market_event> 6 events", fixed = TRUE)
  expect_match(out[2], "ret: cumulative event effect", fixed = TRUE)
  expect_match(out[3], "response to surprise", fixed = TRUE)
})
