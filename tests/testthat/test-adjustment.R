# Calendar-layout fit with a known partial-adjustment path injected after
# each event: day k gets news * A * theta^k * (1 - theta), so the response
# after k + 1 periods is news * A * (1 - theta^(k + 1)).
adj_fit <- function(n = 150, theta = 0.6, A = 0.06, signed = FALSE, seed = 3) {
  sim <- es_simulate(n_events = n, seed = seed, pre_days = 140, post_days = 25)
  set.seed(seed)
  sim$events$news <- if (signed) sample(c(-1, 1), n, TRUE) else 1
  inc <- A * theta^(0:20) * (1 - theta)
  for (i in seq_len(n)) {
    r <- which(sim$returns$firm == sim$events$firm[i])
    j <- r[match(sim$events$event_date[i], sim$returns$date[r])] + 0:20
    sim$returns$ret[j] <- sim$returns$ret[j] + sim$events$news[i] * inc
  }
  es_fit(es_data(sim$returns, sim$events,
    market = "mkt", estimation_window = c(-130, -11),
    event_window = c(-5, 20), min_estimation = 60, quiet = TRUE
  ))
}

sim_fit <- function() es_fit(es_data(sim_returns, sim_events, market = "mkt", quiet = TRUE))

test_that("path, WPC, unbiasedness slopes and ratios match hand computations", {
  fit <- sim_fit()
  w <- c(0, 10)
  adj <- es_adjustment(fit, window = w, n_boot = 99, seed = 1)
  p <- adj$path
  aar <- es_aar(fit, window = w)
  expect_equal(p$response, aar$caar)
  expect_equal(p$std_error, aar$caar_se)
  expect_equal(p$increment, aar$aar)
  ar <- es_ar(fit, window = w)
  A <- tapply(ar$ar, list(ar$event_id, ar$event_time), sum)
  C <- t(apply(A, 1, cumsum))
  d <- C[, ncol(C)]
  expect_equal(p$wpc, unname(colSums(sign(d) * A) / sum(abs(d))))
  expect_equal(p$cum_wpc[nrow(p)], 1)
  expect_equal(p$unbiased_slope[4], unname(coef(lm(d ~ C[, 4]))[2]))
  s <- setNames(adj$summary$estimate, adj$summary$term)
  expect_equal(s[["total"]], p$response[11])
  expect_equal(s[["delayed_ratio"]], 1 - p$response[2] / p$response[11])
  expect_equal(s[["time_to_90"]], p$event_time[which(p$share >= 0.9)[1]])
  expect_equal(s[["last_significant"]], max(p$event_time[p$significant]))
  expect_true(all(p$inc_low <= p$increment & p$increment <= p$inc_high))
  # same multiplier draws as es_aar(), so the same uniform band
  u <- es_aar(fit, window = w, band = "uniform", n_boot = 99, seed = 1)
  expect_equal(p$inc_low, u$conf_low)
  expect_equal(p$inc_high, u$conf_high)
})

test_that("with a surprise the response is the OLS slope with a robust SE", {
  fit <- sim_fit()
  # size barely moves returns, so the total response is weak
  expect_warning(
    adj <- es_adjustment(fit, window = c(0, 5), surprise = size, n_boot = 99, seed = 1),
    "within two standard errors"
  )
  car <- es_car(fit, window = c(0, 3))
  m <- lm(car ~ size, data = car)
  expect_equal(adj$path$response[4], unname(coef(m)[2]))
  x <- car$size - mean(car$size)
  n <- nrow(car)
  expect_equal(adj$path$std_error[4], sqrt(n / (n - 1) * sum(x^2 * residuals(m)^2)) / sum(x^2))
  expect_output(print(adj), "slope on `size`")
})

test_that("partial adjustment fit recovers theta on an exact path", {
  for (th in c(0, 0.3, 0.6, 0.9)) {
    R <- 0.05 * (1 - th^(1:15))
    pa <- partial_adjust(R)
    expect_equal(pa$theta, th, tolerance = 1e-5)
    expect_equal(pa$fitted, R, tolerance = 1e-6)
  }
  expect_equal(partial_adjust(0.05 * (1 - 0.5^(1:10)))$half_life, 1, tolerance = 1e-4)
})

test_that("a known adjustment speed is recovered from simulated events", {
  adj <- es_adjustment(adj_fit(), window = c(0, 20), n_boot = 199, seed = 1)
  s <- setNames(adj$summary$estimate, adj$summary$term)
  ci <- function(t) unlist(adj$summary[adj$summary$term == t, c("conf_low", "conf_high")])
  expect_equal(s[["theta"]], 0.6, tolerance = 0.15)
  expect_true(ci("theta")[1] < 0.6 && 0.6 < ci("theta")[2])
  expect_equal(s[["half_life"]], log(0.5) / log(0.6), tolerance = 0.3)
  expect_equal(s[["delayed_ratio"]], 0.6^2, tolerance = 0.35)
  expect_equal(s[["time_to_50"]], 1)
  expect_gte(s[["last_significant"]], 1)
  expect_lt(adj$window_choice$p_value, 0.01)
})

test_that("signed news cancels in the CAAR but not in the slope on the surprise", {
  fit <- adj_fit(signed = TRUE)
  adj <- es_adjustment(fit, window = c(0, 20), surprise = news, n_boot = 199, seed = 1)
  s <- setNames(adj$summary$estimate, adj$summary$term)
  expect_equal(s[["total"]], 0.06, tolerance = 0.3)
  expect_equal(s[["theta"]], 0.6, tolerance = 0.15)
  expect_lt(abs(es_aar(fit, window = c(0, 20))$caar[21]), 0.5 * s[["total"]])
})

test_that("seed reproduces the result and leaves the global RNG alone", {
  fit <- sim_fit()
  set.seed(5)
  u <- runif(1)
  set.seed(5)
  a <- es_adjustment(fit, window = c(0, 10), n_boot = 99, seed = 2)
  expect_equal(runif(1), u)
  b <- es_adjustment(fit, window = c(0, 10), n_boot = 99, seed = 2)
  expect_equal(a$summary, b$summary)
  expect_equal(a$window_choice, b$window_choice)
})

test_that("clustering by date, event_study input and broom/ggplot methods", {
  es <- event_study(sim_returns, sim_events, market = "mkt", quiet = TRUE)
  adj <- es_adjustment(es, window = c(0, 10), cluster = "date", n_boot = 99, seed = 1)
  expect_equal(adj$n_clusters, length(unique(es$fit$events$trading_date[es$fit$events$status != "dropped"])))
  expect_s3_class(tidy(adj), "tbl_df")
  expect_named(tidy(adj), c("term", "estimate", "std.error", "conf.low", "conf.high"))
  expect_equal(nrow(tidy(adj, what = "path")), 11)
  expect_equal(nrow(glance(adj)), 1)
  for (ty in c("path", "wpc", "unbiased")) expect_s3_class(autoplot(adj, type = ty), "ggplot")
  expect_output(print(adj), "es_adjustment")
})

test_that("input errors are classed and say how to fix them", {
  fit <- sim_fit()
  expect_error(es_adjustment(fit, window = c(0, 1), immediate = 2), class = "eventstudyfin_error_window")
  expect_error(es_adjustment(fit, share = 1.2), "between 0 and 1")
  expect_error(es_adjustment(fit, window = c(0, 30)), class = "eventstudyfin_error_window")
  fit$events$flat <- 1
  expect_error(es_adjustment(fit, surprise = "flat"), "does not vary")
  et <- es_fit(es_data(sim_event_time, event_time = "event_time", market = "mkt", quiet = TRUE))
  expect_error(es_adjustment(et, cluster = "date"), "event-time layout")
  fit$events$news <- c(NA, seq_len(nrow(fit$events) - 1))
  expect_warning(
    expect_warning(es_adjustment(fit, window = c(0, 5), surprise = "news", n_boot = 99, seed = 1), "Dropped 1 event"),
    "within two standard errors"
  )
})
