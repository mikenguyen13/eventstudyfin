vol_data <- function(...) {
  sim <- es_simulate(n_events = 15, abnormal_volume = 0.7, volume = TRUE, seed = 4,
                     pre_days = 140, post_days = 25, ...)
  list(sim = sim, d = es_data(sim$returns, sim$events, market = "mkt", volume = "turnover",
                              estimation_window = c(-130, -11), event_window = c(-5, 10),
                              min_estimation = 60, quiet = TRUE))
}

test_that("volume = TRUE adds turnover without changing returns", {
  a <- es_simulate(n_events = 5, volume = TRUE, seed = 2, pre_days = 40, post_days = 5)
  b <- es_simulate(n_events = 5, seed = 2, pre_days = 40, post_days = 5)
  expect_equal(a$returns$ret, b$returns$ret)
  expect_true(all(a$returns$turnover > 0))
})

test_that("mean-adjusted abnormal log turnover (known answer)", {
  v <- vol_data()
  f <- es_volume(v$d, model = "mean", constant = 0.001)
  id <- f$params$event_id[1]
  p <- v$d$panel[v$d$panel$event_id == id, ]
  lt <- log(p$volume + 0.001)
  nv <- mean(lt[p$window == "estimation"], na.rm = TRUE)
  got <- f$ar[f$ar$event_id == id & f$ar$window == "event", ]
  expect_equal(got$ar, lt[p$window == "event"] - nv)
  expect_match(f$model$label, "log turnover")
  # the injected volume increase is detected on day 0
  tt <- es_test(f, test = "t", window = c(0, 0))
  expect_lt(tt$p_value, 0.01)
  expect_error(es_bhar(f), "do not apply to volume")
})

test_that("market model uses the cross-sectional mean of demeaned log turnover", {
  v <- vol_data()
  f <- es_volume(v$d, model = "market")
  r <- v$sim$returns
  lt <- log(r$turnover + 0.000255)
  mv <- tapply(lt - ave(lt, r$firm), r$date, mean)
  row <- f$ar[f$ar$window == "event", ][1, ]
  expect_equal(row$market, unname(mv[format(row$date)]))
  # a user-supplied market series
  mkt <- seq(0.003, 0.005, length.out = nrow(v$d$market))
  f2 <- es_volume(v$d, model = "market", market_volume = mkt)
  expect_equal(f2$ar$market, log(mkt + 0.000255)[match(f2$ar$date, v$d$market$date)])
  expect_error(es_volume(v$d, market_volume = 1:3, model = "market"), "one value per date")
})

test_that("volume works in the event-time layout and validates input", {
  v <- vol_data()
  p <- v$d$panel
  et <- data.frame(firm = p$firm, event_time = p$event_time, ret = p$ret, mkt = p$market,
                   turnover = p$volume)
  d <- es_data(et, event_time = "event_time", market = "mkt", volume = "turnover",
               estimation_window = c(-130, -11), event_window = c(-5, 10), min_estimation = 60,
               quiet = TRUE)
  expect_s3_class(es_volume(d), "es_fit")
  # an index built from the events themselves would absorb the event effect
  expect_error(es_volume(d, model = "market"), class = "eventstudyfin_error_model")
  bad <- v$sim$returns
  bad$turnover[1] <- -1
  expect_error(es_data(bad, v$sim$events, market = "mkt", volume = "turnover"), "negative")
  expect_error(es_volume(small_data()), "no volume data")
})

test_that("es_volatility: Beaver U, variance ratios and SCAR variance (known answer)", {
  sim <- es_simulate(n_events = 30, event_variance = 4, abnormal_window = c(0, 1), seed = 7,
                     pre_days = 140, post_days = 25)
  f <- es_fit(es_data(sim$returns, sim$events, market = "mkt", estimation_window = c(-130, -11),
                      event_window = c(-5, 10), min_estimation = 60, quiet = TRUE))
  vol <- es_volatility(f, window = c(0, 1))
  a0 <- f$ar[f$ar$window == "event" & f$ar$event_time == 0, ]
  df <- f$params$df[match(a0$event_id, f$params$event_id)]
  d0 <- vol$daily[vol$daily$event_time == 0, ]
  expect_equal(d0$mean_u, mean(a0$sar^2))
  expect_equal(d0$expected_u, mean(df / (df - 2)))
  expect_equal(d0$cs_var_sar, var(a0$sar))
  e1 <- f$ar[f$ar$event_id == f$params$event_id[1] & f$ar$event_time %in% 0:1, ]
  expect_equal(vol$events$var_ratio[1], var(e1$ar) / f$params$sigma[1]^2)
  expect_equal(vol$events$p_value[1],
               pf(vol$events$var_ratio[1], 1, f$params$df[1], lower.tail = FALSE))
  expect_equal(vol$summary$cs_var_scar, var(es_car(f, c(0, 1))$scar))
  # quadrupled variance is detected
  expect_lt(vol$summary$p_value, 0.01)
  expect_output(print(vol), "Variance ratio")
  expect_s3_class(autoplot(vol), "ggplot")
  expect_equal(tidy(vol)$p.value, vol$daily$p_value)
})

test_that("abnormal volatility under GARCH uses the conditional variance forecast", {
  d <- es_data(sim_returns, sim_events[1:10, ], market = "mkt", event_window = c(-10, 20), quiet = TRUE)
  f <- es_fit(d, model = "garch", quiet = TRUE)
  v <- es_volatility(f, window = c(0, 5))
  ev <- f$ar[f$ar$window == "event" & f$ar$event_time %in% 0:5 & !is.na(f$ar$sar), ]
  expect_equal(mean(ev$sar^2), mean(ev$ar^2 / ev$var_ar))
  expect_s3_class(v, "es_volatility")
})
