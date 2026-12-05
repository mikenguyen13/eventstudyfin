test_that("calendar-time portfolios keep IPOs and delisted firms", {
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

test_that("calendar-time WLS weights days by portfolio size", {
  d <- es_data(sim_returns, sim_events, market = "mkt", rf = "rf", quiet = TRUE)
  ct <- es_calendar_time(d, window = c(1, 60), model = "market", regression = "wls")
  p <- ct$portfolio[ct$used, ]
  ref <- lm(I(ret - rf) ~ mktrf, data = p, weights = n_firms)
  expect_equal(ct$coef$estimate, unname(coef(ref)))
  expect_equal(ct$coef$std_error, unname(sqrt(diag(vcov(ref)))))
  expect_equal(glance(ct)$regression, "wls")
})

test_that("firm loadings net out each member's own pre-event betas", {
  d <- es_data(sim_returns, sim_events, market = "mkt", rf = "rf", quiet = TRUE)
  ct <- es_calendar_time(d, window = c(1, 40), model = "market", loadings = "firm")
  jensen <- es_linear_model("market_excess", regressors = "mktrf", excess = TRUE)
  prm <- es_fit(d, model = jensen, quiet = TRUE)$params
  cal <- d$calendar
  rows <- do.call(rbind, lapply(seq_len(nrow(d$events)), function(i) {
    e <- d$events[i, ]
    x <- d$returns[d$returns$firm == e$firm & !is.na(d$returns$ret), ]
    rel <- match(x$date, cal) - match(e$trading_date, cal)
    x <- x[rel >= 1 & rel <= 40, ]
    mk <- d$market[match(x$date, d$market$date), ]
    b <- prm$beta_mktrf[prm$event_id == e$event_id]
    data.frame(date = x$date, ar = x$ret - mk$rf - b * mk$mktrf)
  }))
  port <- aggregate(ar ~ date, data = rows, FUN = mean)
  expect_equal(ct$coef$term, "alpha")
  expect_equal(ct$coef$estimate, mean(port$ar), tolerance = 1e-12)
  expect_equal(ct$coef$statistic, mean(port$ar) / (sd(port$ar) / sqrt(nrow(port))), tolerance = 1e-10)
  expect_equal(ct$portfolio$ar, port$ar, tolerance = 1e-12)
  expect_true(is.na(ct$r_squared))
  hac <- es_calendar_time(d, window = c(1, 40), model = "market", loadings = "firm", se = "HAC")
  expect_equal(hac$coef$estimate, ct$coef$estimate)
  expect_false(isTRUE(all.equal(hac$coef$std_error, ct$coef$std_error)))
})

test_that("firm loadings leave out events without an estimation window and say so", {
  s <- small_sim(n = 12)
  r <- s$returns
  # the first firm lists on its event date, so it has no pre-event loadings
  r <- r[!(r$firm == s$events$firm[1] & r$date < s$events$event_date[1]), ]
  d <- es_data(r, s$events, market = "mkt", rf = "rf", estimation_window = c(-130, -11),
               event_window = c(-5, 10), min_estimation = 60, quiet = TRUE)
  ct <- es_calendar_time(d, window = c(1, 20), model = "market", loadings = "firm")
  expect_equal(ct$n_no_loadings, 1L)
  expect_equal(ct$n_events, 11L)
  expect_output(print(ct), "1 event without an estimation window")
  expect_equal(glance(ct)$loadings, "firm")
  expect_s3_class(autoplot(ct), "ggplot")
  expect_equal(nrow(augment(ct)), ct$n_days)
  expect_error(es_calendar_time(d, model = "market", loadings = "rolling"),
               class = "eventstudyfin_error_input")
})
