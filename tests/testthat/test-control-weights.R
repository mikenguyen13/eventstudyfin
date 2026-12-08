# Kernel and entropy-balancing weights on the controls of "control"/"did".

cw_data <- function(seed = 3, market = TRUE) {
  sim <- es_simulate_panel(
    n_firms = 80, share_treated = 0.1, pre_days = 140, post_days = 15, seed = seed
  )
  d <- es_data(sim$returns, sim$events,
    market = if (market) "mkt", estimation_window = c(-130, -11),
    event_window = c(-5, 10), min_estimation = 60, quiet = TRUE
  )
  list(sim = sim, d = d)
}
cw <- cw_data()

# Estimation and event-window returns of an event firm and named controls,
# built from the raw returns, independent of the package.
cw_wide <- function(x, ev, ctrl) {
  p <- x$d$panel[x$d$panel$event_id == ev, ]
  r <- x$sim$returns[x$sim$returns$date %in% p$date, ]
  W <- tapply(r$ret, list(as.character(r$date), r$firm), identity)[as.character(p$date), ]
  pre <- p$window == "estimation"
  list(
    y = p$ret[pre], Y = W[pre, ctrl, drop = FALSE], m = p$market[pre],
    y1 = p$ret[!pre], Y1 = W[!pre, ctrl, drop = FALSE]
  )
}

event_ar1 <- function(f, ev) f$ar$ar[f$ar$event_id == ev & f$ar$window == "event"]

test_that("equal weights are the default and store no weights", {
  a <- es_fit(cw$d, es_model_did())
  b <- es_fit(cw$d, es_model_did(weights = "equal"))
  expect_identical(a$ar, b$ar)
  expect_identical(a$params, b$params)
  expect_null(a$weights)
  expect_identical(a$model$label, "Difference in differences (control firms)")
  expect_error(tidy(a, "weights"), "no control-firm weights")
  expect_false("n_unbalanced" %in% names(glance(a)))
})

test_that("kernel weights match a hand Epanechnikov computation", {
  ev <- cw$d$events$event_id[1:2]
  ctrl <- setdiff(unique(cw$sim$returns$firm), cw$sim$events$firm)[1:12]
  dist <- seq(0.1, 1.2, by = 0.1)
  pe <- data.frame(event_id = rep(ev, each = 12), firm = ctrl, distance = rep(dist, 2))
  f <- es_fit(cw$d, es_model_control(controls = pe, weights = "kernel"), quiet = TRUE)
  h <- 1.1 * 1.2
  k <- 1 - (dist / h)^2
  w <- k / sum(k)
  x <- cw_wide(cw, ev[1], ctrl)
  expect_equal(event_ar1(f, ev[1]), unname(x$y1 - x$Y1 %*% w)[, 1], tolerance = 1e-12)
  expect_equal(f$weights$weight[f$weights$event_id == ev[1]], w, tolerance = 1e-14)
  expect_equal(f$weights$firm[f$weights$event_id == ev[1]], ctrl)
  expect_equal(f$params$bandwidth, rep(h, 2))
  expect_equal(f$params$ess[1], 1 / sum(w^2))
  expect_equal(tidy(f, "weights"), f$weights)
  # A fixed bandwidth gives controls at or beyond it no weight.
  g <- es_fit(cw$d, es_model_did(controls = pe, weights = "kernel", bandwidth = 0.5), quiet = TRUE)
  k <- pmax(1 - (dist / 0.5)^2, 0)
  w <- k[k > 0] / sum(k)
  gap <- x$y - x$Y[, 1:4] %*% w
  expect_equal(g$params$n_controls, c(4, 4))
  expect_equal(event_ar1(g, ev[1]), unname(x$y1 - x$Y1[, 1:4] %*% w - mean(gap))[, 1], tolerance = 1e-12)
  # No control within the bandwidth: the event is dropped with the reason.
  pe$distance[pe$event_id == ev[2]] <- 2
  g <- es_fit(cw$d, es_model_did(controls = pe, weights = "kernel", bandwidth = 0.5), quiet = TRUE)
  expect_equal(g$params$event_id, ev[1])
  expect_match(g$events$reason[g$events$event_id == ev[2]], "no control within `bandwidth`")
})

test_that("without a distance column the kernel uses the RMS return gap", {
  f <- es_fit(cw$d, es_model_control(weights = "kernel", n_match = 15))
  ev <- f$params$event_id[1]
  ctrl <- f$weights$firm[f$weights$event_id == ev]
  x <- cw_wide(cw, ev, ctrl)
  d <- sqrt(colMeans((x$y - x$Y)^2))
  k <- 1 - (d / (1.1 * max(d)))^2
  expect_equal(f$weights$weight[f$weights$event_id == ev], unname(k / sum(k)), tolerance = 1e-12)
  expect_equal(event_ar1(f, ev), unname(x$y1 - x$Y1 %*% (k / sum(k)))[, 1], tolerance = 1e-12)
  expect_equal(f$params$n_controls, rep(15, nrow(f$params)))
  expect_identical(f$model$label, "Difference in means (control firms, kernel weights)")
})

test_that("entropy balancing matches WeightIt and ebal on the same moments", {
  skip_if_not_installed("WeightIt")
  skip_if_not_installed("ebal")
  f <- es_fit(cw$d, es_model_did(weights = "ebal"))
  ok <- f$params$event_id[f$params$balanced]
  expect_gt(length(ok), 2)
  for (ev in ok[1:3]) {
    w <- f$weights$weight[f$weights$event_id == ev]
    x <- cw_wide(cw, ev, f$weights$firm[f$weights$event_id == ev])
    mom <- data.frame(
      treat = c(1, rep(0, ncol(x$Y))), mean = c(mean(x$y), colMeans(x$Y)),
      beta = c(cov(x$y, x$m), cov(x$Y, x$m)) / var(x$m)
    )
    # one treated unit makes WeightIt flag the concentrated control weights
    wi <- suppressWarnings(WeightIt::weightit(treat ~ mean + beta,
      data = mom, method = "ebal", estimand = "ATT", reltol = 1e-14
    ))$weights[-1]
    # newer WeightIt names the weights by row
    expect_equal(w, unname(wi) / sum(wi), tolerance = 1e-6)
    eb <- ebal::ebalance(mom$treat, scale(as.matrix(mom[c("mean", "beta")])),
      constraint.tolerance = 1e-12, print.level = -1
    )$w
    expect_equal(w, eb / sum(eb), tolerance = 1e-6)
    expect_equal(sum(w * mom$mean[-1]), mom$mean[1], tolerance = 1e-10)
    expect_equal(sum(w * mom$beta[-1]), mom$beta[1], tolerance = 1e-10)
    gap <- x$y - x$Y %*% w
    expect_equal(event_ar1(f, ev), unname(x$y1 - x$Y1 %*% w - mean(gap))[, 1], tolerance = 1e-12)
  }
  # The beta constraint costs a degree of freedom, the mean none beyond DID's.
  e <- f$params
  expect_equal(e$df[e$balanced], e$n_estimation[e$balanced] - 2)
  expect_equal(e$df[!e$balanced], e$n_estimation[!e$balanced] - 1)
  expect_identical(f$model$requires, "market")
})

test_that("events out of balance fall back to equal weights and are counted", {
  f <- es_fit(cw$d, es_model_control(weights = "ebal", balance = c("mean", "beta", "sd")))
  eq <- es_fit(cw$d, "control")
  bad <- f$params$event_id[!f$params$balanced]
  expect_gt(length(bad), 0)
  expect_lt(length(bad), nrow(f$params))
  for (ev in bad) {
    w <- f$weights$weight[f$weights$event_id == ev]
    expect_equal(w, rep(1 / length(w), length(w)))
    expect_equal(event_ar1(f, ev), event_ar1(eq, ev), tolerance = 1e-12)
  }
  # Fallbacks lie outside the convex hull of the controls' moments: the
  # nearest point of the hull is away from the event firm.
  pool <- control_pool(cw$d, NULL)
  hull_gap <- function(ev) {
    x <- cw_wide(cw, ev, colnames(pool$Y)[pool$eligible(ev)])
    M <- rbind(
      c(mean(x$y), cov(x$y, x$m) / var(x$m), sd(x$y)),
      cbind(colMeans(x$Y), cov(x$Y, x$m) / var(x$m), apply(x$Y, 2, sd))
    )
    M <- sweep(M, 2, apply(M[-1, ], 2, sd), "/")
    w <- simplex_ridge(t(M[-1, ]), M[1, ])
    sqrt(sum((crossprod(M[-1, ], w) - M[1, ])^2))
  }
  expect_true(all(vapply(bad, hull_gap, 0) > 1e-3))
  expect_lt(hull_gap(f$params$event_id[f$params$balanced][1]), 1e-8)
  expect_output(print(f), sprintf("out of reach for %d of %d events", length(bad), nrow(f$params)))
  expect_equal(glance(f)$n_unbalanced, length(bad))
  # beta and sd each cost a degree of freedom beyond the mean's
  e <- f$params[f$params$balanced, ]
  expect_equal(e$df, e$n_estimation - 3)
})

test_that("the entropy-balancing solver", {
  set.seed(4)
  X <- cbind(a = rnorm(40), b = rexp(40))
  eb <- ebal_weights(X, c(0.3, 1.2))
  expect_true(eb$converged)
  expect_equal(colSums(X * eb$w), c(a = 0.3, b = 1.2), tolerance = 1e-10)
  # w ~ exp(X lambda): log-weights are affine in X
  expect_lt(sum(resid(lm(log(eb$w) ~ X))^2), 1e-20)
  # the target equal to the uniform means gives uniform weights
  expect_equal(ebal_weights(X, colMeans(X))$w, rep(1 / 40, 40))
  # outside the convex hull
  expect_false(ebal_weights(X, c(10, 1))$converged)
  expect_false(ebal_weights(X, c(0, -1))$converged)
})

test_that("downstream consumers use the weighted controls", {
  ev <- cw$d$events$event_id
  ctrl <- setdiff(unique(cw$sim$returns$firm), cw$sim$events$firm)
  set.seed(5)
  pe <- data.frame(event_id = rep(ev, each = 30), firm = sample(ctrl, 30), distance = runif(30 * length(ev)))
  for (m in list(es_model_did(weights = "ebal"), es_model_control(controls = pe, weights = "kernel"))) {
    f <- es_fit(cw$d, m, quiet = TRUE)
    cf <- es_conformal(cw$d, m, window = c(0, 2), by = "event")
    for (u in cf$tests$unit[1:2]) {
      ar <- f$ar[f$ar$event_id == u & f$ar$event_time %in% 0:2, ]
      expect_equal(cf$path$estimate[cf$path$unit == u], ar$ar, tolerance = 1e-12)
    }
    expect_equal(es_test(f, test = "t", window = c(0, 1))$estimate, mean(es_car(f, window = c(0, 1))$car))
  }
  # es_att by event averages the weighted abnormal returns
  m <- es_model_did(weights = "kernel", n_match = 20)
  att <- es_att(cw$d, m, by = "event", inference = "none")
  f <- es_fit(cw$d, m)
  a <- es_aar(f)
  expect_equal(att$path$att, a$aar[match(att$path$event_time, a$event_time)], tolerance = 1e-12)
  expect_false(is.null(att$fit$weights))
})

test_that("weighting options are validated", {
  expect_error(es_model_control(weights = "optimal"), "not a valid option")
  expect_error(es_model_did(weights = "kernel", bandwidth = -1), "`bandwidth`", class = "eventstudyfin_error_model")
  expect_error(es_model_did(weights = "kernel", bandwidth = c(1, 2)), "`bandwidth`", class = "eventstudyfin_error_model")
  expect_error(es_model_did(weights = "ebal", balance = "skew"), "`balance`", class = "eventstudyfin_error_model")
  pe <- data.frame(event_id = "a", firm = "b", distance = NA_real_)
  expect_error(es_model_control(controls = pe, weights = "kernel"), "`distance`", class = "eventstudyfin_error_model")
  # beta needs the market role; the mean alone does not
  nm <- cw_data(market = FALSE)
  expect_error(es_fit(nm$d, es_model_did(weights = "ebal")), class = "eventstudyfin_error_missing_role")
  f <- es_fit(nm$d, es_model_did(weights = "ebal", balance = "mean"))
  expect_true(all(f$params$balanced))
  expect_equal(f$params$df, f$params$n_estimation - 1)
})
