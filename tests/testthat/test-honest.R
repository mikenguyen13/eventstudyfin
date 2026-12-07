# Rambachan and Roth (2023) sensitivity through HonestDiD.

honest_panel <- function(method = "sun_abraham", leads = 3, ...) {
  d <- withr::with_seed(1, {
    d <- expand.grid(unit = 1:90, year = 1:10)
    d$first <- c(5, 7, 0)[d$unit %% 3 + 1]
    e <- d$year - d$first
    d$y <- d$unit / 10 + 0.2 * d$year + ifelse(d$first > 0 & e >= 0, 1, 0) + stats::rnorm(nrow(d))
    d
  })
  es_panel(d, "unit", "year", "y", "first", method = method, leads = leads, lags = 2, ...)
}

test_that("es_honest() equals direct HonestDiD calls on the same estimates", {
  skip_if_not_installed("HonestDiD")
  x <- honest_panel()
  k <- x$estimates$rel_time != -1
  b <- x$estimates$estimate[k]
  V <- unname(x$vcov[k, k])
  avg <- rep(1 / 3, 3)

  h <- es_honest(x, type = "smoothness", m = 0.05, method = "Conditional")
  ref <- HonestDiD::createSensitivityResults(b, V, 2, 3, method = "Conditional", Mvec = 0.05, l_vec = avg)
  expect_equal(h$robust$conf_low, ref$lb)
  expect_equal(h$robust$conf_high, ref$ub)
  expect_equal(h$robust$delta, "DeltaSD")
  orig <- HonestDiD::constructOriginalCS(b, V, 2, 3, l_vec = avg)
  expect_equal(h$original$conf_low, c(orig$lb))
  expect_equal(h$original$conf_high, c(orig$ub))
  expect_equal(h$original$estimate, sum(avg * b[3:5]))
  expect_equal(unname(h$betahat), b)
  expect_equal(names(h$betahat), c("-3", "-2", "0", "1", "2"))
  expect_equal(h$target$weight, avg)
  covers <- h$robust$conf_low <= 0 & h$robust$conf_high >= 0
  m <- sort(h$robust$m)
  ok <- cumsum(covers[order(h$robust$m)]) == 0
  expect_equal(h$breakdown, if (ok[1]) max(m[ok]) else NA_real_)

  # relative magnitudes for one event time, at another level
  h <- es_honest(x, m = 1, target = 1, method = "Conditional", level = 0.9, gridPoints = 20)
  ref <- HonestDiD::createSensitivityResults_relativeMagnitudes(b, V, 2, 3,
    method = "Conditional", Mbarvec = 1, l_vec = c(0, 1, 0), alpha = 0.1, gridPoints = 20
  )
  expect_equal(h$robust$conf_low, ref$lb)
  expect_equal(h$robust$conf_high, ref$ub)
  expect_equal(h$robust$delta, "DeltaRM")
  expect_equal(h$original$conf_high, c(HonestDiD::constructOriginalCS(b, V, 2, 3, c(0, 1, 0), alpha = 0.1)$ub))
  expect_equal(h$label, "effect at event time 1")
})

test_that("targets map to HonestDiD's l_vec", {
  expect_equal(honest_weights(0:2, "average", NULL), rep(1 / 3, 3))
  expect_equal(honest_weights(0:2, 2, NULL), c(0, 0, 1))
  expect_equal(honest_weights(0:2, "average", c(1, 1, 1)), c(1, 1, 1))
  # anticipation periods are post-treatment; "average" weights event times >= 0 only
  expect_equal(honest_weights(c(-1, 0, 1, 2), "average", NULL), c(0, 1, 1, 1) / 3)
  expect_equal(honest_label(0:2, rep(1 / 3, 3), NULL), "average effect at event times 0 to 2")
  expect_equal(honest_label(0:2, c(1, 1, 1), c(1, 1, 1)), "weighted effect")
})

test_that("es_honest() reads every supported es_panel method", {
  st <- honest_panel("stacked", control = "notyet")
  inp <- honest_inputs(st, NULL)
  expect_equal(inp$rel, c(-3, -2, 0, 1, 2))
  expect_equal(inp$sigma, unname(st$vcov[-3, -3]))
  cs <- honest_panel("callaway_santanna", base_period = "universal", base = -2)
  inp <- honest_inputs(cs, NULL)
  expect_equal(inp$base, -2L)
  expect_equal(inp$rel, c(-3, -1, 0, 1, 2))
  dc <- honest_panel("dcdh", n_boot = 20, seed = 1)
  expect_equal(honest_inputs(dc, NULL)$rel, c(-3, -2, 0, 1, 2))
})

test_that("es_honest() reads an es_att path relative to the reference day", {
  sim <- es_simulate_panel(n_firms = 60, share_treated = 0.1, pre_days = 140, post_days = 10, seed = 3)
  d <- es_data(sim$returns, sim$events,
    market = "mkt", estimation_window = c(-130, -11),
    event_window = c(-3, 3), min_estimation = 60, quiet = TRUE
  )
  a <- es_att(d, "control", n_placebo = 12, seed = 1)
  inp <- honest_inputs(a, NULL)
  att <- a$path$att
  expect_equal(inp$rel, c(-3, -2, 0, 1, 2, 3))
  expect_equal(inp$beta, att[-3] - att[3])
  D <- a$placebo - a$placebo[, 3]
  expect_equal(inp$sigma, unname(stats::cov(D[, -3])))
  expect_equal(honest_inputs(a, -2)$rel, c(-3, -1, 0, 1, 2, 3))
  expect_error(honest_inputs(a, 1), "negative whole number")
  expect_error(honest_inputs(a, -9), "not in the event window")
  a$placebo <- a$placebo[1:5, ]
  expect_error(honest_inputs(a, NULL), "cannot estimate the covariance")
  a$placebo <- NULL
  expect_error(honest_inputs(a, NULL), "placebo draws")
})

test_that("es_honest() validates its input", {
  skip_if_not_installed("HonestDiD")
  x <- honest_panel()
  expect_error(es_honest(list()), "es_panel or es_att")
  expect_error(es_honest(x, type = "nope"), class = "eventstudyfin_error_input")
  expect_error(es_honest(x, m = -1), "non-negative")
  expect_error(es_honest(x, method = "FLCI"), "not a valid option")
  expect_error(es_honest(x, target = 5), "one post-treatment event time")
  expect_error(es_honest(x, target = -2), "one post-treatment event time")
  expect_error(es_honest(x, weights = c(1, 1)), "3 finite numbers")
  expect_error(es_honest(x, target = 0, weights = c(1, 1, 1)), "not both")
  expect_error(es_honest(x, base = -2), "own reference period")
  expect_error(es_honest(honest_panel("twfe")), "no event-time estimates")
  expect_error(es_honest(honest_panel("bjs")), "separate regression")
  expect_error(es_honest(honest_panel("callaway_santanna")), "universal")
  expect_error(es_honest(honest_panel("dcdh", n_boot = 0)), "n_boot > 0")
  expect_error(es_honest(honest_panel("dynamic", bin = TRUE)), "bin = FALSE")
  expect_error(es_honest(honest_panel(leads = 1)), "before and after the reference period")
})

test_that("print, tidy, glance and autoplot", {
  skip_if_not_installed("HonestDiD")
  # C-LF reseeds inside HonestDiD; the global random state is restored
  set.seed(5)
  u <- stats::runif(1)
  set.seed(5)
  h <- es_honest(honest_panel(), m = 2, gridPoints = 10)
  expect_equal(stats::runif(1), u)
  expect_output(print(h), "relative magnitudes \\(DeltaRM\\), C-LF intervals")
  expect_output(print(h), "Breakdown")
  td <- tidy(h)
  expect_equal(td$term, c("original", "Mbar=2"))
  expect_equal(td$conf.low[-1], h$robust$conf_low)
  gl <- glance(h)
  expect_equal(nrow(gl), 1)
  expect_equal(gl$breakdown, h$breakdown)
  expect_equal(c(gl$n_pre, gl$n_post), c(2L, 3L))
  p <- autoplot(h)
  expect_s3_class(p, "ggplot")
  expect_silent(ggplot2::ggplot_build(p))
})
