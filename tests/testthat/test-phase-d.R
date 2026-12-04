firms <- unique(sim_returns$firm)
set.seed(7)
chars <- data.frame(firm = firms, size = exp(rnorm(length(firms), 6)), btm = runif(length(firms)),
                    industry = rep(c("a", "b"), length.out = length(firms)))
d <- es_data(sim_returns, sim_events[1:10, ], market = "mkt", event_window = c(-10, 20), quiet = TRUE)

test_that("es_match_controls ranks by distance, honours exact cells and LBT size bands", {
  m <- es_match_controls(d, chars, vars = c("size", "btm"), exact = "industry", n = 3)
  ev <- d$events
  ind <- chars$industry[match(m$firm, chars$firm)]
  expect_equal(ind, chars$industry[match(ev$firm[match(m$event_id, ev$event_id)], chars$firm)])
  expect_false(any(m$firm == ev$firm[match(m$event_id, ev$event_id)]))
  expect_true(all(tapply(m$distance, m$event_id, function(x) !is.unsorted(x))))
  l <- es_match_controls(d, chars, vars = c("size", "btm"), n = 5, method = "lbt")
  me <- chars$size[match(ev$firm[match(l$event_id, ev$event_id)], chars$firm)]
  ratio <- chars$size[match(l$firm, chars$firm)] / me
  expect_true(all(ratio >= 0.7 & ratio <= 1.3))
  # point in time: a later observation is ignored
  later <- transform(chars, date = as.Date("2030-01-01"), size = 1)
  pit <- es_match_controls(d, rbind(transform(chars, date = as.Date("2015-01-01")), later),
                           vars = c("size", "btm"), n = 3)
  expect_equal(pit$firm, es_match_controls(d, chars, vars = c("size", "btm"), n = 3)$firm)
  # the shape es_model_control(controls = ) expects
  expect_true(all(c("event_id", "firm") %in% names(m)))
})

test_that("pseudo-portfolio bootstrap: hand-computed BHAR, p-value and reproducibility", {
  pool <- es_match_controls(d, chars, vars = "size", n = 5)
  ps <- es_pseudo_portfolio(d, pool, window = c(0, 20), n_sims = 199, seed = 3)
  expect_identical(ps, es_pseudo_portfolio(d, pool, window = c(0, 20), n_sims = 199, seed = 3))
  b <- es_bhar(es_fit(d, quiet = TRUE), window = c(0, 20), benchmark = "market")
  expect_equal(ps$estimate, mean(b$bhar))
  expect_equal(ps$adjusted, ps$estimate - mean(ps$draws))
  expect_true(ps$p_value > 0 && ps$p_value <= 1)
  expect_true(all(c("term", "estimate", "p.value") %in% names(tidy(ps))))
  expect_s3_class(autoplot(ps), "ggplot")
})

test_that("es_event_time aligns intraday bars to event time", {
  t0 <- as.POSIXct("2024-03-01 09:30", tz = "UTC")
  set.seed(2)
  bars <- data.frame(firm = rep(c("A", "B"), each = 300), time = rep(t0 + 60 * (0:299), 2),
                     ret = rnorm(600, 0, 1e-3), mkt = rep(rnorm(300, 0, 1e-3), 2))
  ev <- data.frame(firm = c("A", "B"), event_time = t0 + 60 * c(250, 260) + 30)
  al <- es_event_time(bars, ev, window = c(-200, 30))
  zero <- al[al$event_time == 0, ]
  expect_equal(zero$time, t0 + 60 * c(251, 261))
  expect_equal(range(al$event_time), c(-200, 30))
  dd <- es_data(al, event_time = "event_time", event_id = "event_id", market = "mkt",
                estimation_window = c(-200, -21), event_window = c(-20, 30), quiet = TRUE)
  expect_equal(nrow(es_fit(dd, quiet = TRUE)$params), 2)
})

test_that("Dutta et al. statistic: pooled ASR with two-way clustered SE", {
  f <- es_fit(d, quiet = TRUE)
  w <- c(0, 20)
  r <- es_test(f, test = "dutta", window = w)
  a <- f$ar[f$ar$window == "event" & f$ar$event_time >= 0 & !is.na(f$ar$ret), ]
  sc <- function(x) x / ave(x, a$event_id, FUN = sd)
  asr <- sc(log1p(a$ret)) - sc(log1p(a$expected))
  expect_equal(r$estimate, mean(asr))
  skip_if_not_installed("sandwich")
  m <- lm(asr ~ 1)
  v <- sandwich::vcovCL(m, cluster = data.frame(format(a$date), a$firm), type = "HC1")
  expect_equal(r$statistic, unname(coef(m) / sqrt(v[1, 1])))
})

test_that("abnormal volatility under GARCH uses the conditional variance forecast", {
  f <- es_fit(d, model = "garch", quiet = TRUE)
  v <- es_volatility(f, window = c(0, 5))
  ev <- f$ar[f$ar$window == "event" & f$ar$event_time %in% 0:5 & !is.na(f$ar$sar), ]
  expect_equal(mean(ev$sar^2), mean(ev$ar^2 / ev$var_ar))
  expect_s3_class(v, "es_volatility")
})
