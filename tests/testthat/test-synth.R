# Factor-model panel: donors D01..DJ and a treated unit "T" equal to
# sum(w * donors) + noise in every period, plus `effect` from `t0` on, with
# covariates x1, x2 built the same way.
synth_panel <- function(J = 10, n_t = 30, t0 = 21, w = c(0.5, 0.3, 0.2), effect = 3,
                        noise = 0, seed = 1) {
  with_seed(seed, {
    f <- matrix(rnorm(n_t * 3), n_t)
    L <- matrix(runif(J * 3, 0, 2), J)
    y0 <- 5 + f %*% t(L) + matrix(rnorm(n_t * J, 0, 0.5), n_t)
    x1 <- outer(rep(1, n_t), L[, 1]) + matrix(rnorm(n_t * J, 0, 0.1), n_t)
    x2 <- outer(rep(1, n_t), L[, 2]) + matrix(rnorm(n_t * J, 0, 0.1), n_t)
    e <- rnorm(n_t, 0, noise)
  })
  mix <- function(m) drop(m[, seq_along(w)] %*% w)
  data.frame(unit = rep(c("T", sprintf("D%02d", seq_len(J))), each = n_t),
             year = rep(seq_len(n_t), J + 1),
             y = c(mix(y0) + e + effect * (seq_len(n_t) >= t0), y0),
             x1 = c(mix(x1), x1), x2 = c(mix(x2), x2))
}

# Largest violation of the optimality conditions of min ||b - A w||^2 on the
# simplex: the gradient is smallest, and equal, on the support of w.
kkt_violation <- function(w, A, b) {
  g <- drop(crossprod(A, A %*% w - b))
  max(g[w > 0]) - min(g)
}

test_that("simplex_wolfe solves least squares on the simplex exactly", {
  set.seed(1)
  for (i in 1:50) {
    k <- sample(2:20, 1)
    J <- sample(2:30, 1)
    A <- matrix(rnorm(k * J), k)
    b <- rnorm(k) * 2
    w <- simplex_wolfe(A, b)
    expect_true(all(w >= 0))
    expect_equal(sum(w), 1)
    expect_lt(kkt_violation(w, A, b), 1e-10 * max(1, sum(b^2)))
    # never worse than the package's Frank-Wolfe solver
    expect_lte(sum((b - A %*% w)^2), sum((b - A %*% simplex_ls(A, b))^2) + 1e-12)
  }
  A <- matrix(rnorm(200), 20)
  w0 <- c(0.5, 0.3, 0.2, rep(0, 7))
  expect_equal(simplex_wolfe(A, A %*% w0), w0, tolerance = 1e-12)
})

test_that("es_synth recovers an exact convex combination and the effect", {
  x <- synth_panel()
  sc <- es_synth(x, "unit", "year", "y", treated = "T", treat_time = 21, inference = "none")
  w <- stats::setNames(sc$weights$weight, sc$weights$unit)
  expect_equal(unname(w[c("D01", "D02", "D03")]), c(0.5, 0.3, 0.2), tolerance = 1e-8)
  expect_equal(sum(w), 1)
  expect_lt(sc$pre_rmspe, 1e-8)
  expect_equal(sc$att, 3, tolerance = 1e-8)
  expect_equal(sc$path$gap[sc$path$post], rep(3, 10), tolerance = 1e-8)
  expect_equal(sc$path$synthetic, sc$path$treated - sc$path$gap)
  expect_equal(sc$ratio, sc$post_rmspe / sc$pre_rmspe)
  # outcome predictors: equal V on the raw outcomes, the MSPE optimum
  expect_equal(sc$v$predictor, sprintf("y(%d)", 1:20))
  expect_true(is.na(sc$p_value))
  expect_null(sc$placebo)
})

test_that("the placebo p-value is the rank of the treated unit's RMSPE ratio", {
  x <- synth_panel(J = 5, n_t = 12, t0 = 9, effect = 0.5, noise = 0.3, seed = 3)
  sc <- es_synth(x, "unit", "year", "y", "T", 9, pre_filter = NULL)
  ratio <- function(f) {
    g <- f$path$gap
    sqrt(mean(g[f$path$post]^2)) / sqrt(mean(g[!f$path$post]^2))
  }
  donors <- sprintf("D%02d", 1:5)
  # each placebo by hand: the donor treated, the true treated unit left out
  r_pl <- vapply(donors, function(j) {
    ratio(es_synth(x[x$unit != "T", ], "unit", "year", "y", j, 9, inference = "none"))
  }, 0)
  r_tr <- ratio(sc)
  expect_equal(sc$placebo$unit, c("T", donors))
  expect_equal(sc$placebo$ratio, unname(c(r_tr, r_pl)))
  expect_equal(sc$placebo$rank[1], 1L + sum(r_pl >= r_tr))
  expect_equal(sc$p_value, (1 + sum(r_pl >= r_tr)) / 6)
  expect_equal(sc$placebo$rank, as.integer(rank(-c(r_tr, r_pl), ties.method = "max")))
  expect_equal(glance(sc)$n_placebos, 5L)
  pp <- sc$placebo_path
  expect_equal(pp$gap[pp$unit == "D02"],
               es_synth(x[x$unit != "T", ], "unit", "year", "y", "D02", 9, inference = "none")$path$gap)
})

test_that("placebos never use the treated unit as a donor", {
  x <- synth_panel(J = 6, effect = 2, seed = 5)
  # T lies outside the donors' hull; B copies T's untreated path, so a pool
  # with T in it would fit B perfectly.
  x$y[x$unit == "T"] <- 1.5 * x$y[x$unit == "D01"] + 2 * (x$year[x$unit == "T"] >= 21)
  b <- x[x$unit == "T", ]
  b$unit <- "B"
  b$y <- b$y - 2 * (b$year >= 21)
  x <- rbind(x, b)
  sc <- es_synth(x, "unit", "year", "y", "T", 21, pre_filter = NULL)
  expect_equal(sc$weights$unit[1], "B")
  expect_equal(sc$weights$weight[1], 1)
  pb <- sc$placebo[sc$placebo$unit == "B", ]
  expect_gt(pb$pre_rmspe, 0.5)
  ref <- es_synth(x[x$unit != "T", ], "unit", "year", "y", "B", 21, inference = "none")
  expect_equal(pb$pre_rmspe, ref$pre_rmspe)
})

test_that("pre_filter keeps placebos within pre_filter times the treated pre-MSPE", {
  x <- synth_panel(J = 8, noise = 0.4, seed = 2)
  # two donors far outside the others' hull fit badly as placebos
  far <- x$unit %in% c("D07", "D08")
  x$y[far] <- 3 * x$y[far] + 10
  all <- es_synth(x, "unit", "year", "y", "T", 21, pre_filter = NULL)
  f5 <- es_synth(x, "unit", "year", "y", "T", 21, pre_filter = 5)
  mspe <- all$placebo$pre_rmspe^2
  expect_equal(f5$placebo$kept, mspe <= 5 * mspe[1])
  expect_true(all(all$placebo$kept))
  expect_false(all(f5$placebo$kept[c(8, 9)]))
  expect_true(sum(f5$placebo$kept) > 2)
  k <- f5$placebo$kept
  expect_equal(f5$placebo$ratio, all$placebo$ratio)
  expect_equal(f5$p_value, sum(f5$placebo$ratio[k] >= f5$placebo$ratio[1]) / sum(k))
  expect_equal(glance(f5)$n_placebos, sum(k) - 1L)
  expect_setequal(unique(f5$placebo_path$unit[f5$placebo_path$kept]), f5$placebo$unit[k])
  expect_true(all(is.na(f5$placebo$rank[!k])))
  # a filter nothing passes leaves no p-value
  x0 <- synth_panel(J = 4, seed = 1)
  expect_warning(none <- es_synth(x0, "unit", "year", "y", "T", 21, pre_filter = 1),
                 class = "eventstudyfin_warning")
  expect_true(is.na(none$p_value))
})

test_that("V is equal, regression-based or MSPE-optimal, with exact W given V", {
  x <- synth_panel(J = 10, noise = 0.5, seed = 7)
  args <- list(x, "unit", "year", "y", "T", 21, predictors = c("x1", "x2"),
               special = list(5, 15), inference = "none", seed = 1)
  fit <- function(v) do.call(es_synth, c(args, v = v))
  eq <- fit("equal")
  reg <- fit("regression")
  opt <- fit("optimize")
  expect_equal(eq$v$v, rep(0.25, 4))
  expect_equal(opt$v$predictor, c("x1", "x2", "y(5)", "y(15)"))
  # predictors by hand, and their scaling across all units
  units <- c("T", sprintf("D%02d", 1:10))
  pre <- x[x$year < 21, ]
  wide <- function(col) sapply(units, function(u) pre[[col]][pre$unit == u])
  X <- rbind(colMeans(wide("x1")), colMeans(wide("x2")), wide("y")[5, ], wide("y")[15, ])
  expect_equal(opt$balance$treated, unname(X[, 1]))
  expect_equal(opt$balance$donor_mean, unname(rowMeans(X[, -1])))
  Xs <- X / apply(X, 1, sd)
  # regression start: one cross-sectional regression per pre-period
  B <- sapply(1:20, function(t) coef(lm(wide("y")[t, ] ~ t(Xs)))[-1])
  expect_equal(reg$v$v, unname(rowSums(B^2) / sum(B^2)))
  # W(V) solves the V-weighted balance problem exactly. The optimised V can
  # be extreme (non-identified, Klossner et al. 2018), so there check that
  # no simplex point found by Frank-Wolfe balances better.
  for (f in list(eq, reg, opt)) {
    w <- stats::setNames(f$weights$weight, f$weights$unit)[units[-1]]
    A <- sqrt(f$v$v) * Xs[, -1]
    b <- sqrt(f$v$v) * Xs[, 1]
    if (!identical(f, opt)) expect_lt(kkt_violation(w, A, b), 1e-10)
    expect_lte(sum((b - A %*% w)^2), sum((b - A %*% simplex_ls(A, b))^2) + 1e-12)
    expect_equal(f$balance$synthetic, drop(X[, -1] %*% w))
  }
  # the search starts from the regression and equal V, and cannot beat the
  # best simplex fit of the pre-period outcomes themselves
  expect_lte(opt$pre_rmspe, reg$pre_rmspe + 1e-12)
  expect_lte(opt$pre_rmspe, eq$pre_rmspe + 1e-12)
  best <- es_synth(x, "unit", "year", "y", "T", 21, inference = "none")
  expect_gte(opt$pre_rmspe, best$pre_rmspe - 1e-12)
  # reproducible, and the global random state is left alone
  set.seed(42)
  before <- .Random.seed
  expect_identical(fit("optimize")$weights, opt$weights)
  expect_identical(.Random.seed, before)
})

test_that("special predictors, pre_period and Date periods", {
  x <- synth_panel(J = 6, noise = 0.2, seed = 4)
  sc <- es_synth(x, "unit", "year", "y", "T", 21, inference = "none",
                 special = list(5, early = 1:4, list("x1", 10:12)))
  expect_equal(sc$v$predictor, c("y(5)", "early", "x1(10-12)"))
  tr <- x[x$unit == "T", ]
  expect_equal(sc$balance$treated, c(tr$y[5], mean(tr$y[1:4]), mean(tr$x1[10:12])))
  sc2 <- es_synth(x, "unit", "year", "y", "T", 21, special = c(5, 10), inference = "none")
  expect_equal(sc2$v$predictor, c("y(5)", "y(10)"))
  # pre_period restricts the predictor averages and the fitted MSPE
  sp <- es_synth(x, "unit", "year", "y", "T", 21, predictors = "x2", pre_period = 11:20,
                 inference = "none")
  expect_equal(sp$balance$treated, mean(tr$x2[11:20]))
  op <- es_synth(x, "unit", "year", "y", "T", 21, pre_period = 11:20, inference = "none")
  expect_equal(op$v$predictor, sprintf("y(%d)", 11:20))
  # Date periods give the same fit as numbers
  num <- es_synth(x, "unit", "year", "y", "T", 21, inference = "none")
  xd <- x
  xd$year <- as.Date(sprintf("%d-01-01", 2000 + x$year))
  dt <- es_synth(xd, "unit", "year", "y", "T", as.Date("2021-01-01"), inference = "none")
  expect_equal(dt$weights, num$weights)
  expect_s3_class(dt$path$time, "Date")
  expect_silent(ggplot2::ggplot_build(autoplot(dt)))
})

test_that("in-time placebo and leave-one-out", {
  x <- synth_panel()
  sc <- es_synth(x, "unit", "year", "y", "T", 21, inference = "none")
  it <- es_synth_in_time(sc, 15)
  expect_s3_class(it, "es_synth")
  expect_equal(it$treat_time, 15)
  expect_equal(max(it$path$time), 20)
  # no effect before the real treatment, so none at the fake date
  expect_equal(it$att, 0, tolerance = 1e-8)
  expect_equal(it$v$predictor, sprintf("y(%d)", 1:14))
  # special predictors after the fake date must be replaced
  sp <- es_synth(x, "unit", "year", "y", "T", 21, special = list(18), inference = "none")
  expect_error(es_synth_in_time(sp, 15), class = "eventstudyfin_error_input")
  expect_equal(es_synth_in_time(sp, 15, special = list(10))$v$predictor, "y(10)")
  expect_false(is.null(es_synth_in_time(sc, 15, inference = "placebo", pre_filter = NULL)$placebo))

  loo <- es_synth_loo(sc)
  expect_equal(unique(loo$dropped), c("D01", "D02", "D03"))
  expect_equal(nrow(loo), 3 * 30)
  expect_named(loo, c("dropped", "time", "treated", "synthetic", "gap"))
  ref <- es_synth(x, "unit", "year", "y", "T", 21, donors = sprintf("D%02d", 2:10),
                  inference = "none")
  expect_equal(loo$synthetic[loo$dropped == "D01"], ref$path$synthetic)
  expect_gt(ref$pre_rmspe, 0.01)
})

test_that("print, tidy, glance and autoplot", {
  x <- synth_panel(J = 6, noise = 0.3, seed = 6)
  sc <- es_synth(x, "unit", "year", "y", "T", 21)
  expect_output(print(sc), "Placebo p = ")
  expect_output(print(sc), "Weights: ")
  g <- glance(sc)
  expect_named(g, c("att", "pre_rmspe", "post_rmspe", "ratio", "p_value", "n_donors", "n_placebos"))
  expect_equal(c(g$att, g$pre_rmspe, g$post_rmspe, g$ratio, g$p_value),
               c(sc$att, sc$pre_rmspe, sc$post_rmspe, sc$ratio, sc$p_value))
  expect_equal(g$n_donors, 6L)
  expect_identical(tidy(sc), sc$path)
  expect_identical(tidy(sc, "weights"), sc$weights)
  expect_identical(tidy(sc, "placebo"), sc$placebo)
  expect_identical(tidy(sc, "balance"), sc$balance)
  expect_equal(nrow(tidy(sc, "placebo_path")), 7 * 30)
  for (type in c("path", "gap", "placebo", "ratio")) {
    p <- autoplot(sc, type = type)
    expect_s3_class(p, "ggplot")
    expect_silent(ggplot2::ggplot_build(p))
  }
  none <- es_synth(x, "unit", "year", "y", "T", 21, inference = "none")
  expect_equal(glance(none)$n_placebos, 0L)
  expect_error(tidy(none, "placebo"), class = "eventstudyfin_error_input")
  expect_error(autoplot(none, type = "ratio"), class = "eventstudyfin_error_input")
  expect_output(print(none), "Pre-RMSPE")
})

test_that("predictors, weights and pre-period fit match or beat the Synth package", {
  skip_on_cran()
  skip_if_not_installed("Synth")
  x <- synth_panel(J = 8, n_t = 20, t0 = 15, noise = 0.3, seed = 4)
  # Covariates outside the donors' hull make W(V) unique, so both packages
  # must agree on it.
  x$x1[x$unit == "T"] <- x$x1[x$unit == "T"] + 2
  x$id <- match(x$unit, unique(x$unit))
  utils::capture.output(dp <- Synth::dataprep(
    foo = x, predictors = c("x1", "x2"), predictors.op = "mean", time.predictors.prior = 1:14,
    special.predictors = list(list("y", 4, "mean"), list("y", 10, "mean")), dependent = "y",
    unit.variable = "id", unit.names.variable = "unit", time.variable = "year",
    treatment.identifier = 1, controls.identifier = 2:9, time.optimize.ssr = 1:14, time.plot = 1:20))
  utils::capture.output(so <- Synth::synth(dp))
  sc <- es_synth(x, "unit", "year", "y", "T", 15, predictors = c("x1", "x2"), special = list(4, 10),
                 inference = "none", seed = 1)
  expect_equal(sc$balance$treated, unname(dp$X1[, 1]))
  # Our search reaches a pre-period MSPE at least as low as Synth's.
  expect_lte(sc$pre_rmspe^2, mean((dp$Z1 - dp$Z0 %*% so$solution.w)^2) * (1 + 1e-6))
  # Same scaling and inner problem: at Synth's V our W is Synth's W.
  X <- cbind(dp$X1, dp$X0)
  X <- X / apply(X, 1, stats::sd)
  vs <- as.numeric(so$solution.v)
  ws <- simplex_wolfe(sqrt(vs) * X[, -1], sqrt(vs) * X[, 1])
  expect_equal(ws, unname(so$solution.w[, 1]), tolerance = 1e-4)
  # At our V, Synth's interior-point W is no closer to the treated predictors.
  utils::capture.output(sv <- Synth::synth(dp, custom.v = sc$v$v))
  w <- stats::setNames(sc$weights$weight, sc$weights$unit)[sprintf("D%02d", 1:8)]
  loss <- function(w) sum(sc$v$v * (X[, 1] - X[, -1] %*% w)^2)
  expect_lte(loss(w), loss(sv$solution.w) + 1e-12)
})

test_that("the V search escapes a local optimum that traps a single descent", {
  skip_on_cran()
  # Factor panel where the best BFGS end (V near the x3 vertex, MSPE 0.1364)
  # is not the best basin.
  set.seed(4)
  n <- 16
  nt <- 25
  zc <- matrix(rnorm(n * 3), n)
  mu <- matrix(rnorm(n * 2), n)
  th <- matrix(rnorm(nt * 3, 0, 0.5), nt)
  lam <- matrix(rnorm(nt * 2), nt)
  y <- 5 + outer(1:nt, rep(0.1, n)) + th %*% t(zc) + lam %*% t(mu) + matrix(rnorm(nt * n, 0, 0.3), nt)
  x <- data.frame(unit = rep(1:n, each = nt), year = rep(1:nt, n), y = as.vector(y))
  for (j in 1:3) x[[paste0("x", j)]] <- rep(zc[, j], each = nt) + rnorm(n * nt, 0, 0.1)
  sc <- es_synth(x, "unit", "year", "y", 1, 19, predictors = c("x1", "x2", "x3"),
                 special = c(3, 9, 15), inference = "none", seed = 1)
  # Synth::synth(dataprep(...)) with the same predictors and windows reaches 0.125645.
  expect_lt(sc$pre_rmspe^2, 0.125645)
})

test_that("on the Basque data the fit beats Synth's own example", {
  skip_on_cran()
  skip_if_not_installed("Synth")
  basque <- get(utils::data("basque", package = "Synth", envir = environment()))
  sec <- c("sec.agriculture", "sec.energy", "sec.industry", "sec.construction",
           "sec.services.venta", "sec.services.nonventa")
  school <- c("school.illit", "school.prim", "school.med", "school.high", "school.post.high", "invest")
  # Synth's example: predictors averaged over 1964-1969, special predictors,
  # MSPE over 1960-1969, Spain (unit 1) excluded.
  special <- c(lapply(stats::setNames(school, school), function(p) list(p, 1964:1969)),
               list(gdpcap = 1960:1969),
               lapply(stats::setNames(sec, sec), function(p) list(p, seq(1961, 1969, 2))),
               list(popdens = list("popdens", 1969)))
  sc <- es_synth(basque, "regionno", "year", "gdpcap", treated = 17, treat_time = 1970,
                 special = special, donors = c(2:16, 18), pre_period = 1960:1969,
                 inference = "none", seed = 1)
  mspe <- mean(sc$path$gap[sc$path$time %in% 1960:1969]^2)
  # synth(dataprep(...), method = "BFGS") from ?Synth::synth reaches 0.008864606
  # (Cataluna 0.851, Madrid 0.149).
  expect_lt(mspe, 0.0088)
  # No V beats the best simplex fit to the 1960-1969 outcomes themselves.
  b <- es_synth(basque, "regionno", "year", "gdpcap", 17, 1970, donors = c(2:16, 18),
                pre_period = 1960:1969, inference = "none")
  expect_gte(mspe, mean(b$path$gap[b$path$time %in% 1960:1969]^2) * (1 - 1e-6))
})

test_that("es_synth validates its inputs", {
  x <- synth_panel(J = 4)
  syn <- function(...) es_synth(x, "unit", "year", "y", "T", 21, inference = "none", ...)
  expect_error(es_synth(x, "unit", "year", "nope", "T", 21), class = "eventstudyfin_error_missing_column")
  expect_error(es_synth(x, "unit", "year", "y", "ZZ", 21), class = "eventstudyfin_error_input")
  expect_error(es_synth(x, "unit", "year", "y", "T", 1), "before and from")
  expect_error(es_synth(x, "unit", "year", "y", "T", 31), "before and from")
  expect_error(es_synth(1:3, "unit", "year", "y", "T", 21), class = "eventstudyfin_error_input")
  expect_error(syn(donors = c("T", "D01")), "cannot also be a donor")
  expect_error(syn(donors = c("D01", "nope")), "not in column")
  expect_error(syn(v = "best"), class = "eventstudyfin_error_input")
  expect_error(syn(pre_filter = -1), "pre_filter")
  expect_error(syn(pre_period = 18:25), "pre_period")
  expect_error(syn(special = list(25)), "not pre-treatment")
  expect_error(syn(special = list(list(1, 2, 3))), "Element 1 of `special`")
  expect_error(syn(predictors = "unit"), class = "eventstudyfin_error_column_type")
  expect_error(syn(predictors = "nope"), class = "eventstudyfin_error_missing_column")
  expect_error(es_synth(rbind(x, x[1, ]), "unit", "year", "y", "T", 21),
               class = "eventstudyfin_error_duplicate")
  xc <- x
  xc$year <- as.character(xc$year)
  expect_error(es_synth(xc, "unit", "year", "y", "T", "21"), class = "eventstudyfin_error_column_type")
  xm <- x
  xm$y[xm$unit == "T" & xm$year == 3] <- NA
  expect_error(es_synth(xm, "unit", "year", "y", "T", 21), class = "eventstudyfin_error_missing_value")
  # a donor with a gap is dropped, with a warning
  xm <- x[!(x$unit == "D04" & x$year == 3), ]
  expect_warning(sc <- es_synth(xm, "unit", "year", "y", "T", 21, inference = "none"),
                 class = "eventstudyfin_warning_missing_value")
  expect_false("D04" %in% sc$weights$unit)
  expect_error(es_synth(x[x$unit %in% c("T", "D01"), ], "unit", "year", "y", "T", 21),
               "too few for placebo")
  sc <- syn()
  expect_error(es_synth_in_time(sc, 25), "fake_time")
  expect_error(es_synth_in_time(sc, 1), "fake_time")
  expect_error(es_synth_in_time(sc, 15, unit = "x"), "Cannot replace")
  expect_error(es_synth_in_time(list(), 15), "es_synth object")
  expect_error(es_synth_loo(list()), "es_synth object")
  expect_error(tidy(sc, "nope"), class = "eventstudyfin_error_input")
})
