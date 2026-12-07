# Conformal inference of Chernozhukov, Wuthrich and Zhu (2021).

conformal_data <- function(seed = 3) {
  sim <- es_simulate_panel(
    n_firms = 60, pre_days = 140, post_days = 15, effect = 0.02,
    effect_window = c(0, 2), seed = seed
  )
  d <- es_data(sim$returns, sim$events,
    market = "mkt", estimation_window = c(-130, -11),
    event_window = c(-5, 10), min_estimation = 60, quiet = TRUE
  )
  list(sim = sim, d = d)
}
cx <- conformal_data()

# One treated unit: T0 + T1 days of iid rows, so the residuals of any model
# that treats days symmetrically are exchangeable under the null.
unit_draw <- function(n_pre = 49, n_post = 3, shift = 0, J = 8) {
  n <- n_pre + n_post
  Y0 <- matrix(stats::rnorm(n * J), n, J, dimnames = list(NULL, paste0("c", seq_len(J))))
  y <- drop(Y0[, 1:3] %*% c(0.5, 0.3, 0.2)) + stats::rnorm(n) + c(numeric(n_pre), rep(shift, n_post))
  list(y = y, Y0 = Y0, n_pre = n_pre, time = seq_len(n), event_time = seq_len(n) - n_pre - 1L)
}

test_that("S_q and the moving-block p-value match a hand computation", {
  u <- c(0.5, -1, 2, -0.5, 1.5, -3)
  idx <- perm_index(6, 4, 2)
  # shift j moves residuals j + 5, j + 6 (mod 6) into the two event-day slots
  expect_equal(idx[, 1], c(5, 6, 1, 2, 3, 4))
  expect_equal(idx[, 2], c(6, 1, 2, 3, 4, 5))
  # block sums of |u|: 4.5, 3.5, 1.5, 3, 2.5, 2; maxima: 3, 3, 1, 2, 2, 1.5
  expect_equal(conformal_p(u, idx, 1), list(statistic = 4.5 / sqrt(2), p_value = 1 / 6))
  expect_equal(conformal_p(u, idx, 2), list(statistic = sqrt(11.25 / sqrt(2)), p_value = 1 / 6))
  expect_equal(conformal_p(u, idx, Inf), list(statistic = 3, p_value = 2 / 6))
  # one event day: the rank of its |u| among all |u|
  expect_equal(conformal_p(u, perm_index(6, 5, 1), 1)$p_value, mean(abs(u) >= 3))
})

test_that("iid permutations give (1 + #{S >= S_obs}) / (n_perm + 1)", {
  u <- c(0.5, -1, 2, -0.5, 1.5, -3, 0.2, 1.1)
  idx <- with_seed(1, perm_index(8, 5, 3, "iid", 199))
  expect_equal(dim(idx), c(200L, 3L))
  expect_equal(idx[1, ], 6:8)
  set.seed(1)
  draws <- replicate(199, sum(abs(u)[sample.int(8, 3)]))
  obs <- sum(abs(u)[6:8])
  expect_equal(conformal_p(u, idx, 1)$p_value, (1 + sum(draws >= obs - 1e-12)) / 200)
})

test_that("the model is refitted on every day with the null imposed", {
  cf <- es_conformal(cx$d, "did", window = c(0, 2), by = "event")
  ev <- cf$tests$unit[1]
  p <- cx$d$panel[cx$d$panel$event_id == ev, ]
  days <- p$date[p$window == "estimation" | p$event_time %in% 0:2]
  ctrl <- setdiff(unique(cx$sim$returns$firm), cx$sim$events$firm)
  r <- cx$sim$returns[cx$sim$returns$date %in% days, ]
  W <- tapply(r$ret, list(r$firm, as.character(r$date)), identity)
  gap <- W[p$firm[1], ] - colMeans(W[ctrl, ])
  n <- length(gap)
  pre <- seq_len(n - 3)
  block_p <- function(u) {
    s <- vapply(0:(n - 1), function(j) sum(abs(u)[(n - 3 + 0:2 + j) %% n + 1]), 0)
    mean(s >= s[1])
  }
  # DID under the null: the intercept is the mean gap over all T days
  refit <- gap - mean(gap)
  expect_equal(cf$residuals$residual[cf$residuals$unit == ev], unname(refit), tolerance = 1e-12)
  expect_equal(cf$tests$p_value[1], block_p(refit))
  # fitting on the pre-event days alone gives another p-value
  expect_false(isTRUE(all.equal(cf$tests$p_value[1], block_p(gap - mean(gap[pre])))))
  # the point estimates are the abnormal returns of es_fit() with the same model
  f <- es_fit(cx$d, "did")
  ar <- f$ar[f$ar$event_id == ev & f$ar$event_time %in% 0:2, ]
  expect_equal(cf$path$estimate[cf$path$unit == ev], ar$ar, tolerance = 1e-12)
  expect_equal(cf$tests$n_perm[1], n)
})

test_that("cohorts are tested as the equal-weighted portfolio of their firms", {
  cf <- es_conformal(cx$d, "did", window = c(0, 2))
  expect_equal(nrow(cf$tests), 1)
  expect_equal(cf$tests$n_treated, nrow(cx$sim$events))
  r <- cx$sim$returns[cx$sim$returns$firm %in% cx$sim$events$firm, ]
  port <- tapply(r$ret, as.character(r$date), mean)
  expect_equal(as.vector(port[as.character(cf$path$time)]), cf$path$treated)
  # every non-event firm is a clean control
  expect_equal(cf$tests$n_controls, 60L - nrow(cx$sim$events))
})

test_that("size is near nominal without an effect and power is high with one", {
  set.seed(42)
  p <- function(model, shift = 0, perm = "moving_block", q = 1) {
    conformal_unit(unit_draw(shift = shift), model$control, numeric(3), q, perm, 199, NULL, 0.1)$p_value
  }
  p_mb <- replicate(300, p(es_model_synth()))
  p_iid <- replicate(300, p(es_model_did(), perm = "iid", q = 2))
  # exact under exchangeability: P(p <= 0.1) = floor(0.1 * 52) / 52
  expect_lt(abs(mean(p_mb <= 0.1) - 5 / 52), 0.05)
  expect_lt(abs(mean(p_iid <= 0.1) - 0.1), 0.05)
  expect_gt(mean(replicate(50, p(es_model_synth(), shift = 3)) <= 0.1), 0.9)
})

test_that("without the refit under the null an overfitted model over-rejects", {
  # Chernozhukov et al. (2021, Figure 1): more controls than pre-event days
  set.seed(3)
  m <- es_model_synth(sum_to_one = TRUE)$control
  p <- replicate(200, {
    u <- unit_draw(n_pre = 19, n_post = 1, J = 30)
    f <- m$fit(list(ret = u$y[1:19]), u$Y0[1:19, ], u$Y0[20, , drop = FALSE])
    e <- c(f$residuals, u$y[20] - m$predict(f, u$Y0[20, , drop = FALSE]))
    c(
      conformal_unit(u, m, 0, 1, "moving_block", 99, NULL, 0.1)$p_value,
      conformal_p(e, perm_index(20, 19, 1), 1)$p_value
    )
  })
  rej <- rowMeans(p <= 0.1)
  expect_lt(abs(rej[1] - 0.1), 0.06)
  expect_gt(rej[2], rej[1] + 0.08)
})

test_that("intervals by test inversion cover the true constant effect", {
  set.seed(7)
  did <- es_model_did()$control
  grid <- c(1, 2, 3)
  cover <- replicate(100, {
    r <- conformal_unit(unit_draw(shift = 2), did, numeric(3), 1, "moving_block", 99, grid, 0.1)
    c(r$curve[2], vapply(r$daily, `[`, 0, 2)) > 0.1
  })
  expect_gt(min(rowMeans(cover)), 0.82)

  set.seed(1)
  panel <- expand.grid(unit = LETTERS[1:8], year = 1971:2015, stringsAsFactors = FALSE)
  panel$y <- stats::rnorm(nrow(panel)) + (panel$unit == "A" & panel$year >= 2011) * 3
  sc <- es_synth(panel, "unit", "year", "y", treated = "A", treat_time = 2011, inference = "none")
  theta <- seq(-3, 9, by = 0.25)
  expect_no_warning(cf <- es_conformal(sc, model = es_model_synth(sum_to_one = TRUE), theta = theta))
  expect_true(cf$tests$conf_low <= 3 && 3 <= cf$tests$conf_high)
  # the interval is the hull of the grid values the test does not reject
  ok <- cf$curve$theta[cf$curve$p_value > 0.05]
  expect_equal(c(cf$tests$conf_low, cf$tests$conf_high), range(ok))
  p3 <- es_conformal(sc, model = es_model_synth(sum_to_one = TRUE), theta0 = 3)$tests$p_value
  expect_equal(cf$curve$p_value[cf$curve$theta == 3], p3)
  expect_equal(cf$tests$n_pre, 40L)
  expect_equal(cf$path$event_time, 0:4)
})

test_that("one event day: iid and moving blocks enumerate the same permutations", {
  mb <- es_conformal(cx$d, "did", window = c(0, 0), by = "event")
  iid <- es_conformal(cx$d, "did", window = c(0, 0), by = "event", permutation = "iid", n_perm = 99)
  expect_equal(mb$tests$p_value, iid$tests$p_value)
  expect_equal(iid$tests$n_perm, mb$tests$n_perm)
})

test_that("iid permutations are reproducible and restore the random state", {
  set.seed(5)
  a <- stats::runif(1)
  set.seed(5)
  c1 <- es_conformal(cx$d, "did", window = c(0, 2), permutation = "iid", n_perm = 199, seed = 1)
  expect_equal(stats::runif(1), a)
  c2 <- es_conformal(cx$d, "did", window = c(0, 2), permutation = "iid", n_perm = 199, seed = 1)
  expect_equal(c1$tests$p_value, c2$tests$p_value)
  expect_equal(c1$tests$n_perm, 200L)
})

test_that("theta0 imposes a path, and other control models run", {
  cf <- es_conformal(cx$d, "did", window = c(0, 2))
  path <- es_conformal(cx$d, "did", window = c(0, 2), theta0 = cf$path$estimate)
  expect_equal(path$path$theta0, cf$path$estimate)
  expect_gt(path$tests$p_value, cf$tests$p_value)
  expect_no_warning(g <- es_conformal(cx$d, es_model_gsynth(r = 1), window = c(0, 2), q = Inf))
  expect_equal(g$tests$statistic, max(abs(g$residuals$residual[g$residuals$post])))
  for (m in list(es_model_synth(negative = TRUE, penalty = "cv"), "classo")) {
    s <- es_conformal(cx$d, m, window = c(0, 1))
    expect_true(s$tests$p_value > 0 && s$tests$p_value <= 1)
  }
})

test_that("es_conformal validates its input", {
  expect_error(es_conformal(cx$sim$returns), class = "eventstudyfin_error")
  expect_error(es_conformal(cx$d, "market"), "control firms", class = "eventstudyfin_error_model")
  expect_error(es_conformal(cx$d, "sdid"), "SDID", class = "eventstudyfin_error_model")
  expect_error(es_conformal(cx$d, "did", q = 0.5), "`q`")
  expect_error(es_conformal(cx$d, "did", window = c(0, 2), theta0 = c(0, 0)), "`theta0`")
  expect_error(es_conformal(cx$d, "did", window = c(0, 20)), class = "eventstudyfin_error_window")
  expect_error(es_conformal(cx$d, "did", theta = 0.01), "`theta`")
  expect_error(es_conformal(cx$d, es_model_did(min_controls = 1000)), class = "eventstudyfin_error_no_events")
})

test_that("a grid too narrow is flagged", {
  expect_warning(
    cf <- es_conformal(cx$d, "did", window = c(0, 1), theta = c(0.5, 0.6)),
    class = "eventstudyfin_warning_grid"
  )
  expect_true(all(is.na(cf$tests$conf_low)))
})

test_that("print, tidy, glance and autoplot", {
  theta <- seq(-0.15, 0.2, by = 0.01)
  expect_no_warning(cf <- es_conformal(cx$d, "did", window = c(0, 1), by = "event", theta = theta))
  expect_output(print(cf), "es_conformal")
  expect_named(tidy(cf), c(
    "term", "n_treated", "n_controls", "n_pre", "n_post", "n_perm", "estimate",
    "statistic", "p.value", "conf.low", "conf.high"
  ))
  expect_equal(nrow(tidy(cf, "path")), 2 * nrow(cf$tests))
  expect_equal(nrow(tidy(cf, "curve")), length(theta) * nrow(cf$tests))
  g <- glance(cf)
  expect_equal(g$nobs, nrow(cf$tests))
  expect_equal(g$share_rejected, mean(cf$tests$p_value <= 0.05))
  for (type in c("path", "pvalue", "residuals")) expect_s3_class(autoplot(cf, type = type), "ggplot")
  expect_s3_class(autoplot(cf, units = cf$tests$unit[2]), "ggplot")
  expect_error(autoplot(cf, units = "nope"), "Unknown")
  plain <- es_conformal(cx$d, "did", window = c(0, 0))
  expect_error(tidy(plain, "curve"), "curve")
  expect_error(autoplot(plain, type = "pvalue"), "theta")
  expect_s3_class(autoplot(plain), "ggplot")
})
