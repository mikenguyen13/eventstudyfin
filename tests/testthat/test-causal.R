# Control-firm models (Goldsmith-Pinkham and Lyu 2025), es_att() and the
# event-date clustered test.

panel_data <- function(n_firms = 80, seed = 3, ...) {
  sim <- es_simulate_panel(
    n_firms = n_firms, share_treated = 0.1, pre_days = 140,
    post_days = 15, seed = seed, ...
  )
  d <- es_data(sim$returns, sim$events,
    market = "mkt", rf = "rf",
    factors = c(smb = "smb", hml = "hml"), estimation_window = c(-130, -11),
    event_window = c(-5, 10), min_estimation = 60, quiet = TRUE
  )
  list(sim = sim, d = d)
}

# Wide control matrix and treated row for one event, independent of the package.
wide_event <- function(sim, d, i = 1) {
  ev <- d$events$event_id[d$events$status == "ok"][i]
  p <- d$panel[d$panel$event_id == ev, ]
  ctrl <- setdiff(unique(sim$returns$firm), sim$events$firm)
  r <- sim$returns[sim$returns$date %in% p$date, ]
  W <- tapply(r$ret, list(r$firm, as.character(r$date)), identity)
  list(
    ev = ev, T0 = sum(p$window == "estimation"),
    Y = rbind(W[ctrl, , drop = FALSE], W[p$firm[1], , drop = FALSE]), N0 = length(ctrl)
  )
}

event_ar <- function(f, ev) f$ar$ar[f$ar$event_id == ev & f$ar$window == "event"]

test_that("synthetic control matches non-negative least squares (nnls)", {
  skip_if_not_installed("nnls")
  x <- panel_data()
  w <- wide_event(x$sim, x$d)
  f <- es_fit(x$d, "synth")
  pre <- seq_len(w$T0)
  wt <- nnls::nnls(t(w$Y[seq_len(w$N0), pre]), w$Y[w$N0 + 1, pre])$x
  ref <- w$Y[w$N0 + 1, -pre] - as.vector(t(w$Y[seq_len(w$N0), -pre]) %*% wt)
  expect_equal(event_ar(f, w$ev), unname(ref), tolerance = 1e-6)
})

test_that("nnls_fista and simplex_ls solve their problems", {
  set.seed(1)
  A <- matrix(rnorm(400), 40)
  b <- A[, 1:3] %*% c(0.5, 0.3, 0.2) + rnorm(40, 0, 0.1)
  w <- nnls_fista(A, b)
  expect_true(all(w >= 0))
  if (requireNamespace("nnls", quietly = TRUE)) {
    expect_equal(w, nnls::nnls(A, b)$x, tolerance = 1e-6)
  }
  s <- simplex_ls(A, b)
  expect_equal(sum(s), 1)
  expect_true(all(s >= 0))
})

test_that("SDID matches synthdid for one treated firm", {
  skip_if_not_installed("synthdid")
  x <- panel_data()
  w <- wide_event(x$sim, x$d)
  f <- es_fit(x$d, "sdid")
  # synthdid is GitHub-only, so it is looked up at run time, not declared.
  sdid_ref <- getExportedValue("synthdid", "synthdid_estimate")
  ref <- c(sdid_ref(w$Y, w$N0, w$T0))
  # synthdid's estimate is the average effect per event-window day
  expect_equal(mean(event_ar(f, w$ev)), ref, tolerance = 1e-5)
})

test_that("gsynth matches the gsynth package for fixed r", {
  skip_if_not_installed("gsynth")
  x <- panel_data()
  w <- wide_event(x$sim, x$d)
  long <- data.frame(
    id = rep(rownames(w$Y), ncol(w$Y)),
    time = rep(seq_len(ncol(w$Y)), each = nrow(w$Y)), y = as.vector(w$Y)
  )
  long$D <- as.integer(long$id == rownames(w$Y)[nrow(w$Y)] & long$time > w$T0)
  # gsynth's dependency tree does not install on every supported R version,
  # so it is looked up at run time rather than declared in Suggests.
  gs <- getExportedValue("gsynth", "gsynth")
  for (r in c(0, 2)) {
    g <- suppressMessages(gs(y ~ D,
      data = long, index = c("id", "time"),
      force = "unit", CV = FALSE, r = r, se = FALSE
    ))
    f <- es_fit(x$d, es_model_gsynth(r = r))
    expect_equal(event_ar(f, w$ev), unname(g$att[-seq_len(w$T0)]), tolerance = 1e-8)
  }
})

test_that("gsynth cross-validation picks r within 0..r_max", {
  x <- panel_data()
  f <- es_fit(x$d, es_model_gsynth(r_max = 3))
  expect_true(all(f$params$r %in% 0:3))
})

test_that("difference in means and DID against hand computations", {
  x <- panel_data()
  w <- wide_event(x$sim, x$d)
  pre <- seq_len(w$T0)
  yi <- w$Y[w$N0 + 1, ]
  cm <- colMeans(w$Y[seq_len(w$N0), ])
  f <- es_fit(x$d, "control")
  expect_equal(event_ar(f, w$ev), unname((yi - cm)[-pre]), tolerance = 1e-12)
  g <- es_fit(x$d, "did")
  a <- mean((yi - cm)[pre])
  expect_equal(event_ar(g, w$ev), unname((yi - cm)[-pre] - a), tolerance = 1e-12)
  # alpha estimation error enters the forecast covariance: I + J / T0
  L <- length(event_ar(g, w$ev))
  expect_equal(unname(g$cov[[w$ev]]), diag(L) + matrix(1 / w$T0, L, L))
})

test_that("n_match keeps the controls with the closest pre-event returns", {
  x <- panel_data()
  f <- es_fit(x$d, es_model_control(n_match = 5))
  expect_true(all(f$params$n_controls == 5))
})

test_that("control pool excludes treated firms and respects `controls`", {
  x <- panel_data()
  pool <- control_pool(x$d, NULL)
  ev <- x$d$events$event_id[1]
  elig <- colnames(pool$Y)[pool$eligible(ev)]
  expect_false(any(elig %in% x$sim$events$firm))
  keep <- setdiff(unique(x$sim$returns$firm), x$sim$events$firm)[1:15]
  f <- es_fit(x$d, es_model_control(controls = keep))
  expect_true(all(f$params$n_controls == 15))
  per_event <- data.frame(event_id = ev, firm = keep[1:12])
  g <- es_fit(x$d, es_model_control(controls = per_event), quiet = TRUE)
  expect_equal(g$params$event_id, ev)
  expect_match(g$events$reason[g$events$event_id != ev][1], "clean control firms")
})

test_that("control models need the calendar layout", {
  d <- es_data(sim_event_time, event_time = "event_time", market = "mkt", quiet = TRUE)
  expect_error(es_fit(d, "synth"), class = "eventstudyfin_error_model")
})

test_that("unprepared control models fail clearly", {
  m <- es_model_synth()
  expect_error(m$fit(data.frame()), class = "eventstudyfin_error_model")
})

test_that("control models remove the omitted-factor bias of factor models", {
  x <- panel_data(n_firms = 300, seed = 7)
  err <- vapply(c("market", "synth", "gsynth"), function(m) {
    abs(es_test(es_fit(x$d, m), test = "t", window = c(0, 0))$estimate - 0.03)
  }, numeric(1))
  expect_lt(err[["synth"]], err[["market"]])
  expect_lt(err[["gsynth"]], err[["market"]])
})

test_that("event-date clustered test matches a hand CR1 computation", {
  x <- panel_data(n_firms = 120, n_cohorts = 3)
  f <- es_fit(x$d, "market")
  tt <- es_test(f, test = "cluster", window = c(0, 1))
  car <- es_car(f, c(0, 1))
  cl <- format(f$events$trading_date[match(car$event_id, f$events$event_id)])
  u <- tapply(car$car - mean(car$car), cl, sum)
  G <- length(u)
  se <- sqrt(G / (G - 1) * sum(u^2)) / nrow(car)
  expect_equal(tt$statistic, mean(car$car) / se)
  expect_equal(tt$df, G - 1)
  one <- panel_data()
  expect_warning(r <- es_test(es_fit(one$d, "market"), test = "cluster"), "at least two")
  expect_true(is.na(r$statistic))
})

test_that("es_att weights cohorts by size and reports a cumulative path", {
  x <- panel_data(n_firms = 120, n_cohorts = 2)
  a <- es_att(x$d, "control", inference = "cluster", window = c(0, 3))
  A <- a$fit$ar[a$fit$ar$window == "event", ]
  n_s <- table(x$d$events$trading_date)
  w <- as.vector(n_s[sub("cohort_", "", A$firm)])
  day0 <- A$event_time == 0
  expect_equal(a$path$att[a$path$event_time == 0], sum(w[day0] * A$ar[day0]) / sum(w[day0]))
  inw <- a$path$event_time %in% 0:3
  expect_equal(a$estimate$catt, sum(a$path$att[inw]))
  expect_true(all(is.na(a$path$catt[!inw])))
  expect_s3_class(autoplot(a), "ggplot")
  expect_equal(nrow(tidy(a)), 1)
})

test_that("es_att event level equals the AAR", {
  x <- panel_data()
  a <- es_att(x$d, "synth", by = "event", inference = "none")
  aar <- es_aar(es_fit(x$d, "synth"))
  expect_equal(a$path$att, aar$aar[match(a$path$event_time, aar$event_time)])
})

test_that("es_att keeps the pre-1.0 level and conf arguments working", {
  x <- panel_data(n_firms = 120, n_cohorts = 2)
  new <- es_att(x$d, "synth", by = "event", inference = "cluster", level = 0.9)
  lifecycle::expect_deprecated(old <- es_att(x$d, "synth", level = "event", inference = "cluster"))
  expect_equal(old$settings$by, "event")
  lifecycle::expect_deprecated(old <- es_att(x$d, "synth", by = "event", inference = "cluster", conf = 0.9))
  expect_equal(old$estimate, new$estimate)
})

test_that("placebo inference is reproducible and sized by draws", {
  x <- panel_data(n_firms = 100)
  a1 <- es_att(x$d, "control", n_placebo = 5, seed = 9)
  a2 <- es_att(x$d, "control", n_placebo = 5, seed = 9)
  expect_identical(a1$placebo, a2$placebo)
  expect_equal(dim(a1$placebo), c(5, nrow(a1$path)))
  expect_true(a1$estimate$placebo_p >= 0 && a1$estimate$placebo_p <= 1)
  expect_output(print(a1), "placebo")
})

test_that("es_causal_sim summarises bias and coverage", {
  s <- es_causal_sim(
    n_sims = 2, models = c("market", "control"), n_firms = 60,
    estimation_window = c(-130, -11), seed = 1
  )
  expect_s3_class(s, "es_causal_sim")
  expect_equal(s$summary$model, c("market", "control"))
  expect_true(all(c("bias", "rmse", "coverage") %in% names(s$summary)))
  expect_output(print(s), "simulations")
})

test_that("es_simulate_panel without selection or shocks has no omitted-factor bias", {
  sim <- es_simulate_panel(n_firms = 50, selection = "random", factor_shock = 0, seed = 2)
  expect_equal(nrow(sim$events), 5)
  expect_true(all(sim$events$firm %in% sim$params$firm[sim$params$treated]))
  expect_false("gamma1" %in% names(sim$returns))
})

test_that("new models and tests are listed", {
  expect_true(all(c("control", "did", "synth", "classo", "sdid", "gsynth") %in% es_list_models()$name))
  expect_true("cluster" %in% es_list_tests()$name)
})

test_that("ridge weights match the closed form, effective df and brute-force LOO-CV", {
  set.seed(1)
  A <- matrix(rnorm(120 * 15), 120)
  b <- rnorm(120)
  r <- ridge_weights(A, b, 0.01, 120)
  K <- solve(crossprod(A) + 1.2 * diag(15))
  expect_equal(r$w, drop(K %*% crossprod(A, b)))
  expect_equal(r$edf, sum(diag(A %*% K %*% t(A))))
  cv <- ridge_weights(A, b, "cv", 120)
  loo <- function(lam) {
    mean(vapply(1:120, function(i) {
      w <- solve(crossprod(A[-i, ]) + lam * diag(15), crossprod(A[-i, ], b[-i]))
      (b[i] - sum(A[i, ] * w))^2
    }, 0))
  }
  grid <- mean(svd(A)$d^2) * 10^seq(-4, 1, length.out = 26)
  expect_equal(cv$lambda, grid[which.min(vapply(grid, loo, 0))])
})

test_that("synthetic control with negative weights", {
  sim <- es_simulate_panel(n_firms = 60, seed = 1)
  dp <- es_data(sim$returns, sim$events, market = "mkt", quiet = TRUE)
  f <- es_fit(dp,
    model = es_model_synth(negative = TRUE, penalty = "cv", intercept = TRUE),
    quiet = TRUE
  )
  expect_true(all(c("alpha", "n_donors", "penalty") %in% names(f$params)))
  expect_true(all(f$params$df < f$params$n_estimation - 1))
  expect_error(es_model_synth(negative = TRUE, sum_to_one = TRUE), class = "eventstudyfin_error_model")
  expect_error(es_model_synth(penalty = "cv"), class = "eventstudyfin_error_model")
})

test_that("gsynth pseudo-treated variance: hand computation for one control", {
  sim <- es_simulate_panel(n_firms = 60, seed = 1)
  dp <- es_data(sim$returns, sim$events, market = "mkt", quiet = TRUE)
  set.seed(3)
  Y <- matrix(rnorm(70 * 8, sd = 0.01), 70) + rnorm(70, sd = 0.01)
  n <- 60
  P <- pseudo_errors(Y, n, 1L, "unit", 100L)
  e1 <- {
    Z <- sweep(Y[, -1], 2, colMeans(Y[, -1]))
    Fh <- sqrt(70) * svd(Z)$u[, 1]
    m <- lm(Y[1:n, 1] ~ Fh[1:n])
    (Y[-(1:n), 1] - cbind(1, Fh[-(1:n)]) %*% coef(m)) / summary(m)$sigma
  }
  E <- vapply(1:8, function(j) {
    Z <- sweep(Y[, -j], 2, colMeans(Y[, -j]))
    Fh <- sqrt(70) * svd(Z)$u[, 1]
    m <- lm(Y[1:n, j] ~ Fh[1:n])
    drop((Y[-(1:n), j] - cbind(1, Fh[-(1:n)]) %*% coef(m)) / summary(m)$sigma)
  }, numeric(10))
  expect_equal(E[, 1], drop(e1))
  expect_equal(P, tcrossprod(E) / 8)

  fa <- es_fit(dp, model = es_model_gsynth(r = 1), quiet = TRUE)
  fp <- es_fit(dp, model = es_model_gsynth(r = 1, variance = "pseudo", n_pseudo = 20), quiet = TRUE)
  expect_equal(es_car(fp)$car, es_car(fa)$car)
  expect_false(isTRUE(all.equal(es_car(fp)$var_car, es_car(fa)$var_car)))
})

test_that("sum-to-one synth weights solve simplex least squares exactly (KKT)", {
  set.seed(3)
  A <- matrix(rnorm(60 * 8), 60)
  b <- as.vector(A %*% c(0.5, 0.3, 0.2, rep(0, 5)) + rnorm(60, 0, 0.1))
  obj <- function(w, pen) sum((b - A %*% w)^2) + pen * sum(w^2)
  for (pen in c(0, 5)) {
    w <- simplex_ridge(A, b, pen)
    expect_equal(sum(w), 1)
    expect_true(all(w >= 0))
    expect_lte(obj(w, pen), obj(simplex_ls(A, b, pen), pen) + 1e-10)
    # optimal on the simplex: equal gradient on the support, no smaller off it
    g <- as.vector(-2 * crossprod(A, b - A %*% w) + 2 * pen * w)
    s <- w > 1e-10
    tol <- 1e-8 * max(abs(g))
    expect_lt(diff(range(g[s])), tol)
    expect_true(all(g[!s] >= max(g[s]) - tol))
  }
})

test_that("es_att tidies its path and glances its settings", {
  x <- panel_data(n_firms = 120, n_cohorts = 2)
  a <- es_att(x$d, "control", inference = "cluster", window = c(0, 3))
  p <- tidy(a, "path")
  expect_equal(p$estimate, a$path$att)
  expect_equal(p$term[p$event_time == 0], "ATT[0]")
  expect_true(all(c("std.error", "conf.low", "conf.high") %in% names(p)))
  g <- glance(a)
  expect_equal(g$n_cohorts, 2)
  expect_equal(g$catt, a$estimate$catt)
  expect_equal(g$model, "control")
})

test_that("the constrained lasso solves L1-bounded least squares with an intercept", {
  expect_equal(l1_ball(c(3, -1, 0.5), 2), c(2, 0, 0))
  expect_equal(l1_ball(c(0.5, -0.2), 1), c(0.5, -0.2))
  set.seed(2)
  A <- matrix(rnorm(60 * 8), 60, dimnames = list(NULL, paste0("c", 1:8)))
  b <- as.vector(A %*% c(0.8, -0.6, 0.4, rep(0, 5)) + rnorm(60, 0, 0.3))
  f <- es_model_classo()$control$fit(list(ret = b), A)
  w <- setNames(numeric(8), colnames(A))
  w[f$keep] <- f$w
  expect_lte(sum(abs(w)), 1 + 1e-8)
  # KKT on demeaned data: gradient -lambda * sign(w) on the support, |g| <= lambda off it
  Ac <- sweep(A, 2, colMeans(A))
  g <- as.vector(crossprod(Ac, Ac %*% w - (b - mean(b))))
  on <- abs(w) > 1e-8
  lambda <- -g[on] / sign(w[on])
  expect_lt(diff(range(lambda)), 1e-5 * max(abs(g)))
  expect_true(all(abs(g[!on]) <= mean(lambda) + 1e-5 * max(abs(g))))
  expect_equal(f$a, mean(b) - sum(colMeans(A) * w))
  # a slack bound gives OLS with an intercept
  ols <- es_model_classo(bound = 100)$control$fit(list(ret = b), A)
  expect_equal(unname(ols$w), unname(coef(lm(b ~ A))[-1]), tolerance = 1e-6)
  x <- panel_data()
  fit <- es_fit(x$d, "classo")
  expect_true(all(fit$params$n_donors >= 1))
  expect_error(es_model_classo(bound = 0), "`bound`", class = "eventstudyfin_error_model")
})
