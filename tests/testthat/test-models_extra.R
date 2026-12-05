d <- small_data(n = 8, seed = 2)
one_event <- function(d) {
  p <- as.data.frame(d$panel)
  p[p$event_id == p$event_id[1] & p$window == "estimation" & !is.na(p$ret), ]
}

test_that("Scholes-Williams beta (hand computation)", {
  e <- one_event(d)
  m <- e$market
  at <- function(k) m[match(e$event_time + k, e$event_time)]
  sl <- function(x) { ok <- !is.na(x); cov(e$ret[ok], x[ok]) / var(x[ok]) }
  rho <- cor(m, at(-1), use = "complete.obs")
  beta <- (sl(at(-1)) + sl(m) + sl(at(1))) / (1 + 2 * rho)
  f <- es_fit(d, model = "scholes_williams", quiet = TRUE)
  expect_equal(f$params$beta_market[1], beta)
  expect_equal(f$params$alpha[1], mean(e$ret) - beta * mean(m))
  expect_equal(f$params$rho_market[1], rho)
})

test_that("Dimson beta sums the lead and lag slopes of lm()", {
  e <- one_event(d)
  at <- function(k) e$market[match(e$event_time + k, e$event_time)]
  ref <- lm(e$ret ~ at(-2) + at(-1) + at(0) + at(1) + at(2))
  f <- es_fit(d, model = es_model_dimson(lags = 2), quiet = TRUE)
  expect_equal(f$params$beta_market[1], sum(coef(ref)[-1]), ignore_attr = TRUE)
  expect_equal(f$params$alpha[1], coef(ref)[[1]])
})

test_that("GARCH QML recovers known parameters and forecasts revert to the mean", {
  set.seed(42)
  n <- 3000
  w <- 2e-6; a <- 0.08; b <- 0.9
  e <- h <- numeric(n)
  h[1] <- w / (1 - a - b)
  for (t in seq_len(n)) {
    if (t > 1) h[t] <- w + a * e[t - 1]^2 + b * h[t - 1]
    e[t] <- sqrt(h[t]) * rnorm(1)
  }
  g <- fit_garch(e, "garch")
  expect_equal(g$params$arch, a, tolerance = 0.3)
  expect_equal(g$params$garch, b, tolerance = 0.05)
  expect_equal(garch_forecast(c(g, list(variance = "garch")), 1:3)[1],
               g$params$omega + g$params$arch * e[n]^2 + g$params$garch * g$h_last)
  far <- garch_forecast(c(g, list(variance = "garch")), 5000)
  expect_equal(far, g$params$omega / (1 - g$persistence), tolerance = 1e-6)
  for (v in c("gjr", "egarch")) expect_true(is.finite(fit_garch(e, v)$h_last))
})

test_that("GARCH models standardise event days by the variance forecast", {
  f <- es_fit(d, model = "garch", quiet = TRUE)
  expect_equal(nrow(f$params), nrow(es_fit(d, quiet = TRUE)$params))
  expect_true(all(c("omega", "arch", "garch", "persistence") %in% names(f$params)))
  # same mean equation as the market model, so the same abnormal returns
  mm <- es_fit(d, model = "market", quiet = TRUE)
  expect_equal(es_car(f)$car, es_car(mm)$car)
  expect_false(isTRUE(all.equal(es_car(f)$var_car, es_car(mm)$var_car)))
})

test_that("trade-to-trade returns span gaps and the market is compounded", {
  p <- data.frame(firm = "A", date = as.Date("2020-01-01") + 0:4,
                  price = c(100, NA, NA, 121, 110))
  r <- es_returns_from_prices(p, trade_to_trade = TRUE)
  expect_equal(r$ret, c(NA, NA, NA, 0.21, 110 / 121 - 1))
  expect_true(is.na(es_returns_from_prices(p)$ret[4]))

  sim <- small_sim(n = 6, seed = 4)
  ret <- sim$returns
  set.seed(1)
  thin <- ret$firm == ret$firm[1] & runif(nrow(ret)) < 0.4
  ret$ret[thin] <- NA
  dt <- es_data(ret, sim$events, market = "mkt", estimation_window = c(-130, -11),
                event_window = c(-5, 10), min_estimation = 40, max_missing_event = 16,
                trade_to_trade = TRUE, quiet = TRUE)
  pn <- as.data.frame(dt$panel)
  pn <- pn[pn$firm == ret$firm[1], ]
  pn <- pn[order(pn$event_time), ]
  i <- which(pn$gap > 1)[1]
  raw <- sim$returns[sim$returns$firm == ret$firm[1], ]
  dates <- dt$calendar[match(pn$date[i], dt$calendar) - (pn$gap[i] - 1):0]
  expect_equal(pn$market[i], prod(1 + raw$mkt[match(dates, raw$date)]) - 1)
  expect_true(all(is.na(pn$gap[is.na(pn$ret)])))

  f <- es_fit(dt, model = "trade_to_trade", quiet = TRUE)
  e <- pn[pn$window == "estimation" & !is.na(pn$ret), ]
  ref <- lm(ret ~ 0 + gap + market, data = e, weights = 1 / gap)
  expect_equal(unname(unlist(f$params[f$params$firm == ret$firm[1], c("alpha", "beta_market")])),
               unname(coef(ref)))
  expect_error(es_fit(d, model = "trade_to_trade", quiet = TRUE), "interval lengths|could not be fitted")
})

test_that("market_by gives each event its own index", {
  sim <- small_sim(n = 6, seed = 5)
  r <- sim$returns
  r$idx2 <- r$mkt * 0.5 + r$smb
  ev <- sim$events
  ev$home <- rep(c("market", "uk"), length.out = nrow(ev))
  dm <- es_data(r, ev, market = "mkt", factors = c(uk = "idx2"), market_by = home,
                estimation_window = c(-130, -11), event_window = c(-5, 10),
                min_estimation = 60, quiet = TRUE)
  p <- as.data.frame(dm$panel)
  is_uk <- p$event_id %in% dm$events$event_id[dm$events$home == "uk"]
  expect_equal(p$market[is_uk], p$uk[is_uk])
  # equals fitting the UK events with idx2 as the market directly
  du <- es_data(r, ev[ev$home == "uk", ], market = "idx2", estimation_window = c(-130, -11),
                event_window = c(-5, 10), min_estimation = 60, quiet = TRUE)
  fm <- es_fit(dm, quiet = TRUE)
  fu <- es_fit(du, quiet = TRUE)
  expect_equal(fm$params$beta_market[match(fu$params$event_id, fm$params$event_id)],
               fu$params$beta_market)
  ev$home[1] <- "jp"
  expect_error(es_data(r, ev, market = "mkt", factors = c(uk = "idx2"), market_by = "home",
                       quiet = TRUE), class = "eventstudyfin_error_missing_role")
})

test_that("new models are registered", {
  expect_true(all(c("scholes_williams", "dimson", "trade_to_trade", "garch", "gjr_garch",
                    "egarch") %in% es_list_models()$name))
})

test_that("GARCH models use the long-run variance for an estimation window after the event", {
  sim <- es_simulate(n_events = 6, seed = 3, pre_days = 30, post_days = 150)
  d <- es_data(sim$returns, sim$events, market = "mkt", estimation_window = c(11, 130),
               event_window = c(-5, 5), quiet = TRUE)
  for (m in c("garch", "gjr_garch", "egarch")) {
    f <- es_fit(d, model = m, quiet = TRUE)
    evt <- f$ar[f$ar$window == "event", ]
    expect_true(all(is.finite(evt$sar) & evt$var_ar > 0), info = m)
    # variance targeting pins the long-run variance at the residual mean
    # square, so C_tt is near 1 plus a small mean correction
    ratio <- evt$var_ar / f$params$sigma[match(evt$event_id, f$params$event_id)]^2
    expect_true(all(ratio > 0.95 & ratio < 1.2), info = m)
  }
})
