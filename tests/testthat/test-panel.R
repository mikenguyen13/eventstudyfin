# Balanced staggered panel: unit and period effects, cohorts first treated at
# `cohorts` (Inf = never; every cohort present), effect tau(e, g) from the
# first treated period on. `first` codes never treated as 0, as did and
# didimputation expect.
sim_staggered <- function(n = 60, periods = 1:8, cohorts = c(3, 5, 7, Inf),
                          tau = function(e, g) 2, sd = 0.5, seed = 1) {
  withr::with_seed(seed, {
    g <- sample(cohorts, n, replace = TRUE)
    g[seq_along(cohorts)] <- cohorts
    d <- expand.grid(t = periods, id = seq_len(n))[c("id", "t")]
    d$first <- ifelse(is.finite(g), g, 0)[d$id]
    e <- d$t - g[d$id]
    d$y <- rnorm(n)[d$id] + cumsum(rnorm(length(periods)))[match(d$t, periods)] +
      ifelse(e >= 0, tau(e, g[d$id]), 0) + rnorm(nrow(d), sd = sd)
    d
  })
}

panel_methods <- c("twfe", "dynamic", "sun_abraham", "callaway_santanna", "dcdh", "bjs")

fit_panel <- function(d, method, ...) es_panel(d, "id", "t", "y", "first", method = method, ...)

test_that("every estimator recovers a constant effect", {
  d <- sim_staggered(sd = 0)
  for (m in panel_methods) {
    x <- fit_panel(d, m, leads = 3, lags = 4, n_boot = 0)
    expect_equal(x$att$estimate, 2, tolerance = 1e-8, info = m)
    e <- x$estimates
    if (m == "twfe") next
    expect_equal(e$estimate[e$rel_time >= 0], rep(2, sum(e$rel_time >= 0)),
      tolerance = 1e-8,
      info = m
    )
    expect_equal(e$estimate[e$rel_time < 0], rep(0, sum(e$rel_time < 0)),
      tolerance = 1e-8,
      info = m
    )
    expect_true(all(e$rel_time >= -3 & e$rel_time <= 4), info = m)
  }
  # never treated may be coded NA, 0 or Inf
  d$first_na <- ifelse(d$first == 0, NA, d$first)
  expect_equal(
    es_panel(d, "id", "t", "y", "first_na", method = "bjs")$estimates,
    fit_panel(d, "bjs")$estimates
  )
})

test_that("static TWFE is biased by heterogeneous effects; CS, SA, BJS and dCDH are not", {
  tau <- function(e, g) (e + 1) * ifelse(g == 3, 2, 0.5)
  d <- sim_staggered(n = 90, periods = 1:9, tau = tau, sd = 0, seed = 7)
  tr <- d$first > 0 & d$t >= d$first
  e <- (d$t - d$first)[tr]
  effect <- tau(e, d$first[tr])
  path <- tapply(effect, e, mean)
  expect_gt(abs(fit_panel(d, "twfe")$att$estimate - mean(effect)), 1)
  # event-time dummies are contaminated too: spurious leads
  dyn <- fit_panel(d, "dynamic", leads = 3, lags = 6)
  expect_gt(max(abs(dyn$estimates$estimate[dyn$estimates$rel_time < -1])), 0.5)
  fits <- list(
    sa = fit_panel(d, "sun_abraham", leads = 3, lags = 6),
    cs = fit_panel(d, "callaway_santanna", leads = 3, lags = 6),
    cs_notyet = fit_panel(d, "callaway_santanna", leads = 3, lags = 6, control = "notyet"),
    bjs = fit_panel(d, "bjs", leads = 3, lags = 6),
    dcdh = fit_panel(d, "dcdh", leads = 3, lags = 6, n_boot = 0)
  )
  for (nm in names(fits)) {
    est <- fits[[nm]]$estimates
    post <- est$rel_time >= 0
    expect_equal(est$estimate[post], unname(c(path[as.character(est$rel_time[post])])),
      tolerance = 1e-8, info = nm
    )
    expect_equal(est$estimate[!post], rep(0, sum(!post)), tolerance = 1e-8, info = nm)
    # SA, CS and BJS average over all treated observations; dCDH over e = 0..lags
    expect_equal(fits[[nm]]$att$estimate, mean(effect), tolerance = 1e-8, info = nm)
  }
})

test_that("TWFE, dynamic TWFE and Sun-Abraham match fixest", {
  skip_if_not_installed("fixest")
  d <- sim_staggered(n = 90, periods = 1:9, tau = function(e, g) 1 + e * g / 3, seed = 3)
  d$D <- as.numeric(d$first > 0 & d$t >= d$first)
  x <- fit_panel(d, "twfe")
  m <- fixest::feols(y ~ D | id + t, d, cluster = ~id)
  expect_equal(x$att$estimate, unname(stats::coef(m)), tolerance = 1e-10)
  expect_equal(x$att$std_error, as.vector(fixest::se(m)), tolerance = 1e-6)
  expect_equal(x$settings$df, 89)

  # dynamic: treated observations outside the window are dropped, not binned
  d$rel <- ifelse(d$first > 0, d$t - d$first, -1000)
  w <- d[d$rel == -1000 | (d$rel >= -3 & d$rel <= 3), ]
  m <- fixest::feols(y ~ i(rel, ref = c(-1, -1000)) | id + t, w, cluster = ~id)
  x <- fit_panel(d, "dynamic", leads = 3, lags = 3)
  e <- x$estimates[x$estimates$rel_time != -1, ]
  expect_equal(e$estimate, unname(stats::coef(m)), tolerance = 1e-10)
  expect_equal(e$std_error, as.vector(fixest::se(m)), tolerance = 1e-6)
  expect_equal(x$estimates$estimate[x$estimates$rel_time == -1], 0)
  # ... unless bin = TRUE
  d$rb <- ifelse(d$first > 0, pmin(pmax(d$rel, -3), 3), -1000)
  m <- fixest::feols(y ~ i(rb, ref = c(-1, -1000)) | id + t, d, cluster = ~id)
  x <- fit_panel(d, "dynamic", leads = 3, lags = 3, bin = TRUE)
  expect_equal(x$estimates$estimate[x$estimates$rel_time != -1], unname(stats::coef(m)),
    tolerance = 1e-10
  )

  d$cohort <- ifelse(d$first > 0, d$first, 10000)
  m <- fixest::feols(y ~ sunab(cohort, t) | id + t, d, cluster = ~id)
  x <- fit_panel(d, "sun_abraham", leads = 7, lags = 7)
  e <- x$estimates[x$estimates$rel_time != -1, ]
  expect_equal(e$estimate, unname(stats::coef(m)), tolerance = 1e-10)
  expect_equal(x$att$estimate, unname(stats::coef(summary(m, agg = "ATT"))[["ATT"]]),
    tolerance = 1e-10
  )
  # cohort x event-time effects
  mc <- summary(m, agg = FALSE)
  nm <- names(stats::coef(mc))
  key <- paste(sub(".*cohort::", "", nm), sub("^t::(-?[0-9]+):.*", "\\1", nm))
  ce <- x$details$cohort_estimates
  i <- match(paste(ce$cohort, ce$rel_time), key)
  expect_false(anyNA(i))
  expect_equal(ce$estimate, unname(stats::coef(mc))[i], tolerance = 1e-10)
  expect_equal(ce$std_error, unname(fixest::se(mc))[i], tolerance = 1e-6)
  # fixest treats the cohort shares as fixed; W V W' reproduces its standard errors
  W <- outer(e$rel_time, ce$rel_time, "==") * rep(ce$weight, each = nrow(e))
  expect_equal(sqrt(diag(W %*% x$details$vcov_cohort %*% t(W))), as.vector(fixest::se(m)),
    tolerance = 1e-6
  )
  # with one cohort at an event time there is no share to estimate
  expect_equal(e$std_error[e$rel_time == -6], as.vector(fixest::se(m))[e$rel_time == -6],
    tolerance = 1e-6
  )
})

test_that("Sun-Abraham standard errors include the estimated cohort shares", {
  # With strongly heterogeneous cohort effects, fixed shares understate the
  # variance; a cluster bootstrap agrees with the delta method that adds them.
  tau <- function(e, g) 1 + 2 * e * (g / 3)^2
  d <- sim_staggered(n = 120, cohorts = c(3, 5, 6, Inf), tau = tau, sd = 1, seed = 4)
  x <- fit_panel(d, "sun_abraham", leads = 1, lags = 2)
  ce <- x$details$cohort_estimates
  e <- x$estimates[x$estimates$rel_time >= 0, ]
  W <- outer(e$rel_time, ce$rel_time, "==") * rep(ce$weight, each = nrow(e))
  fixed <- sqrt(diag(W %*% x$details$vcov_cohort %*% t(W)))
  rows <- split(seq_len(nrow(d)), d$id)
  boot <- withr::with_seed(2, replicate(60, {
    s <- sample(length(rows), replace = TRUE)
    db <- d[unlist(rows[s]), ]
    db$id <- rep(seq_along(s), lengths(rows[s]))
    fit_panel(db, "sun_abraham", leads = 1, lags = 2)$estimates$estimate[x$estimates$rel_time >= 0]
  }))
  boot_se <- apply(boot, 1, stats::sd)
  expect_true(all(e$std_error > fixed))
  expect_equal(e$std_error, boot_se, tolerance = 0.25)
})

test_that("Callaway-Sant'Anna matches did::att_gt and did::aggte", {
  skip_if_not_installed("did")
  d <- sim_staggered(
    n = 120, cohorts = c(3, 5, 6, Inf), tau = function(e, g) 1 + e * g / 3,
    seed = 4
  )
  for (ctrl in c("never", "notyet")) {
    for (bp in c("varying", "universal")) {
      info <- paste(ctrl, bp)
      x <- fit_panel(d, "callaway_santanna",
        control = ctrl, base_period = bp, leads = 10,
        lags = 10
      )
      a <- suppressWarnings(suppressMessages(did::att_gt(
        "y", "t", "id", "first",
        data = d, est_method = "reg", bstrap = FALSE, cband = FALSE,
        control_group = if (ctrl == "never") "nevertreated" else "notyettreated",
        base_period = bp
      )))
      gt <- x$details$att_gt
      i <- match(paste(a$group, a$t), paste(gt$cohort, gt$time))
      expect_equal(nrow(gt), length(a$att), info = info)
      expect_equal(gt$estimate[i], a$att, tolerance = 1e-8, info = info)
      ok <- !is.na(gt$std_error[i])
      expect_equal(gt$std_error[i][ok], a$se[ok], tolerance = 1e-8, info = info)
      agg <- x$details$aggregations
      for (ty in c("dynamic", "calendar", "group", "simple")) {
        g <- suppressWarnings(did::aggte(a, type = ty, bstrap = FALSE, cband = FALSE))
        ov <- agg$overall[agg$overall$type == ty, ]
        expect_equal(ov$estimate, g$overall.att, tolerance = 1e-8, info = paste(info, ty))
        if (ty == "simple") next
        tb <- agg[[ty]]
        expect_equal(tb$estimate, g$att.egt, tolerance = 1e-8, info = paste(info, ty))
        ok <- !is.na(tb$std_error)
        expect_equal(tb$std_error[ok], g$se.egt[ok], tolerance = 1e-8, info = paste(info, ty))
        # older did versions leave out the influence of the estimated cohort
        # shares in the overall cohort aggregate; we include it, as for the
        # other aggregates, so ours is never smaller
        if (ty == "group") {
          expect_gte(ov$std_error, g$overall.se * (1 - 1e-8))
        } else {
          expect_equal(ov$std_error, g$overall.se, tolerance = 1e-8, info = paste(info, ty))
        }
      }
      expect_equal(x$att$estimate, agg$overall$estimate[1])
      inw <- agg$dynamic$rel_time %in% x$estimates$rel_time
      expect_equal(x$estimates$estimate, agg$dynamic$estimate[inw])
    }
  }
})

test_that("Callaway-Sant'Anna multiplier bootstrap gives standard errors and uniform bands", {
  d <- sim_staggered(
    n = 150, cohorts = c(3, 5, 6, Inf), tau = function(e, g) 1 + e, sd = 1,
    seed = 4
  )
  a <- fit_panel(d, "callaway_santanna", leads = 3, lags = 3)
  set.seed(99)
  before <- .Random.seed
  b <- fit_panel(d, "callaway_santanna", leads = 3, lags = 3, n_boot = 999, seed = 1)
  expect_identical(.Random.seed, before)
  again <- fit_panel(d, "callaway_santanna", leads = 3, lags = 3, n_boot = 999, seed = 1)
  expect_identical(again$estimates, b$estimates)
  expect_equal(b$estimates$estimate, a$estimates$estimate)
  expect_equal(b$estimates$std_error, a$estimates$std_error, tolerance = 0.15)
  half <- b$estimates$band_high - b$estimates$estimate
  expect_true(all(half > b$estimates$conf_high - b$estimates$estimate))
  expect_true(all(b$details$att_gt$band_high >= b$details$att_gt$conf_high, na.rm = TRUE))
})

test_that("BJS imputation matches didimputation", {
  skip_if_not_installed("didimputation")
  d <- sim_staggered(
    n = 120, cohorts = c(3, 5, 6, Inf), tau = function(e, g) 1 + e * g / 3,
    seed = 4
  )
  d$out <- d$y # didimputation fails on an outcome named `y`
  ref <- suppressMessages(didimputation::did_imputation(
    d,
    yname = "out", gname = "first", tname = "t", idname = "id", horizon = TRUE,
    pretrends = TRUE
  ))
  x <- fit_panel(d, "bjs", leads = 5, lags = 5)
  i <- match(x$estimates$rel_time, as.integer(ref$term))
  expect_false(anyNA(i))
  post <- x$estimates$rel_time >= 0
  expect_equal(x$estimates$estimate, ref$estimate[i], tolerance = 1e-7)
  expect_equal(x$estimates$std_error[post], ref$std.error[i][post], tolerance = 1e-8)
  # pre-trend coefficients: OLS clustered standard errors here, didimputation's own there
  expect_equal(x$estimates$std_error[!post], ref$std.error[i][!post], tolerance = 0.15)
  all <- suppressMessages(didimputation::did_imputation(
    d,
    yname = "out", gname = "first", tname = "t", idname = "id"
  ))
  expect_equal(x$att$estimate, all$estimate, tolerance = 1e-8)
  expect_equal(x$att$std_error, all$std.error, tolerance = 1e-8)
})

test_that("BJS imputation is the fixed-effects prediction on unbalanced panels", {
  skip_if_not_installed("fixest")
  d <- sim_staggered(n = 120, tau = function(e, g) 1 + e, sd = 1, seed = 5)
  d <- d[withr::with_seed(1, stats::runif(nrow(d))) > 0.15, ]
  x <- suppressWarnings(fit_panel(d, "bjs", leads = 0, lags = 10))
  e <- d$t - d$first
  tr <- d$first > 0 & e >= 0
  # singletons kept: a unit with one untreated observation still identifies its effect
  m <- fixest::feols(y ~ 1 | id + t, d[!tr, ], fixef.rm = "none")
  tau <- d$y[tr] - stats::predict(m, newdata = d[tr, ])
  path <- tapply(tau, e[tr], mean, na.rm = TRUE)
  expect_equal(x$estimates$estimate, unname(c(path)), tolerance = 1e-6)
  expect_equal(x$att$estimate, mean(tau, na.rm = TRUE), tolerance = 1e-6)
  expect_equal(nrow(x$details$tau), sum(!is.na(tau)))
  expect_false(x$balanced)
})

test_that("dCDH matches DIDmultiplegtDYN", {
  skip_on_cran()
  skip_if_not_installed("DIDmultiplegtDYN")
  d <- sim_staggered(
    n = 60, periods = 1:7, cohorts = c(3, 5, Inf),
    tau = function(e, g) 1 + e * g / 3, sd = 1, seed = 4
  )
  d$D <- as.numeric(d$first > 0 & d$t >= d$first)
  d$out <- d$y
  # recent DIDmultiplegtDYN versions need the polars package from r-universe
  ref <- tryCatch(
    suppressMessages(DIDmultiplegtDYN::did_multiplegt_dyn(
      d, "out", "id", "t", "D",
      effects = 3, placebo = 2, graph_off = TRUE
    ))$results,
    error = function(e) {
      if (grepl("polars", conditionMessage(e))) skip("DIDmultiplegtDYN needs polars")
      stop(e)
    }
  )
  x <- fit_panel(d, "dcdh", leads = 3, lags = 2, n_boot = 100, seed = 1)
  eff <- x$estimates[x$estimates$rel_time >= 0, ]
  pl <- x$estimates[x$estimates$rel_time < -1, ]
  # DIDmultiplegtDYN rounds its results to 5 decimals
  expect_lt(max(abs(eff$estimate - ref$Effects[, "Estimate"])), 6e-6)
  expect_equal(eff$n_obs, unname(ref$Effects[, "Switchers"]))
  expect_lt(max(abs(rev(pl$estimate) - ref$Placebos[, "Estimate"])), 6e-6)
  expect_lt(abs(x$att$estimate - ref$ATE[1, "Estimate"]), 6e-6)
  # bootstrap against its analytic standard errors
  expect_equal(eff$std_error, unname(ref$Effects[, "SE"]), tolerance = 0.3)
})

test_that("dCDH DID_l are not-yet-treated CS event-time effects; DID_M is the first", {
  d <- sim_staggered(n = 80, tau = function(e, g) 1 + e * g / 3, sd = 1, seed = 6)
  x <- fit_panel(d, "dcdh", leads = 3, lags = 3, n_boot = 50, seed = 1)
  cs <- fit_panel(d, "callaway_santanna", control = "notyet", leads = 3, lags = 3)
  post <- x$estimates$rel_time >= 0
  expect_equal(x$estimates$estimate[post], cs$estimates$estimate[cs$estimates$rel_time >= 0],
    tolerance = 1e-10
  )
  expect_equal(x$details$did_m$estimate, x$estimates$estimate[x$estimates$rel_time == 0],
    tolerance = 1e-10
  )
  # hand-computed placebo at e = -2: change from g - 1 back to g - 2, against
  # units not yet treated at g
  Y <- with(d, tapply(y, list(id, t), sum))
  G <- tapply(d$first, d$id, `[`, 1)
  G[G == 0] <- Inf
  num <- den <- 0
  for (g in c(3, 5, 7)) {
    dy <- Y[, g - 2] - Y[, g - 1]
    num <- num + sum(G == g) * (mean(dy[G == g]) - mean(dy[G > g]))
    den <- den + sum(G == g)
  }
  expect_equal(x$estimates$estimate[x$estimates$rel_time == -2], num / den, tolerance = 1e-10)
  expect_true(all(x$estimates$std_error[x$estimates$rel_time != -1] > 0))
  expect_true(all(c("band_low", "band_high") %in% names(x$estimates)))
})

test_that("Goodman-Bacon weights sum to one and reproduce the TWFE coefficient", {
  tau <- function(e, g) 1 + e * g / 3
  for (cohorts in list(c(3, 5, 7, Inf), c(3, 5, 7))) {
    d <- sim_staggered(n = 90, periods = 1:9, cohorts = cohorts, tau = tau, sd = 1, seed = 5)
    b <- es_bacon(d, "id", "t", "y", "first")
    expect_s3_class(b, "es_bacon")
    expect_equal(sum(b$weight), 1, tolerance = 1e-10)
    expect_equal(sum(b$weight * b$estimate), fit_panel(d, "twfe")$att$estimate, tolerance = 1e-8)
    expect_equal(attr(b, "twfe"), sum(b$weight * b$estimate), tolerance = 1e-10)
  }
  expect_setequal(b$type, c("Earlier vs later treated", "Later vs earlier treated"))
  # a 2x2 estimate by hand: cohort 5 against already-treated cohort 3, periods 3-4 vs 5-9
  pre <- d$t %in% 3:4
  post <- d$t >= 5
  ybar <- function(g, s) mean(d$y[d$first == g & s])
  hand <- (ybar(5, post) - ybar(5, pre)) - (ybar(3, post) - ybar(3, pre))
  expect_equal(b$estimate[b$treated == 5 & b$control == 3], hand, tolerance = 1e-10)
  expect_error(es_bacon(d[-1, ], "id", "t", "y", "first"), class = "eventstudyfin_error_unbalanced")
})

test_that("es_bacon matches bacondecomp", {
  skip_if_not_installed("bacondecomp")
  d <- sim_staggered(n = 90, periods = 1:9, tau = function(e, g) 1 + e * g / 3, sd = 1, seed = 5)
  d$D <- as.numeric(d$first > 0 & d$t >= d$first)
  b <- es_bacon(d, "id", "t", "y", "first")
  ref <- bacondecomp::bacon(y ~ D, data = d, id_var = "id", time_var = "t", quietly = TRUE)
  ref$untreated[ref$untreated == 99999] <- Inf
  i <- match(paste(b$treated, b$control), paste(ref$treated, ref$untreated))
  expect_false(anyNA(i))
  expect_equal(b$estimate, ref$estimate[i], tolerance = 1e-10)
  expect_equal(b$weight, ref$weight[i], tolerance = 1e-10)
})

test_that("without never-treated units the last cohort or not-yet-treated units are controls", {
  d <- sim_staggered(cohorts = c(3, 5, 7), sd = 0)
  for (m in c("dynamic", "sun_abraham")) {
    x <- fit_panel(d, m, leads = 2, lags = 3)
    expect_match(x$control_group, "last-treated cohort \\(7\\)")
    expect_equal(x$estimates$estimate, ifelse(x$estimates$rel_time >= 0, 2, 0), tolerance = 1e-8)
    expect_lt(max(x$estimates$rel_time), 7 - 3)
  }
  expect_error(fit_panel(d, "callaway_santanna"), class = "eventstudyfin_error_no_events")
  x <- fit_panel(d, "callaway_santanna", control = "notyet", leads = 2, lags = 3)
  expect_equal(x$att$estimate, 2, tolerance = 1e-8)
  expect_warning(x <- fit_panel(d, "bjs"), "cannot be imputed")
  expect_equal(x$att$estimate, 2, tolerance = 1e-8)
  expect_equal(fit_panel(d, "dcdh", n_boot = 0)$att$estimate, 2, tolerance = 1e-8)
})

test_that("unbalanced panels: exact fixed-effects projection; 2x2 methods use observed pairs", {
  d <- sim_staggered(n = 90, tau = function(e, g) 2, sd = 0, seed = 8)
  d <- d[withr::with_seed(3, stats::runif(nrow(d))) > 0.2, ]
  for (m in c("dynamic", "sun_abraham", "callaway_santanna", "dcdh")) {
    x <- suppressWarnings(fit_panel(d, m, leads = 2, lags = 3, n_boot = 0))
    expect_false(x$balanced)
    expect_equal(x$att$estimate, 2, tolerance = 1e-8, info = m)
  }
  skip_if_not_installed("fixest")
  d$y <- d$y + withr::with_seed(4, stats::rnorm(nrow(d)))
  d$D <- as.numeric(d$first > 0 & d$t >= d$first)
  m <- fixest::feols(y ~ D | id + t, d, cluster = ~id)
  x <- fit_panel(d, "twfe")
  expect_equal(x$att$estimate, unname(stats::coef(m)), tolerance = 1e-10)
  expect_equal(x$att$std_error, as.vector(fixest::se(m)), tolerance = 1e-6)
})

test_that("`cluster` clusters by a coarser unit", {
  d <- sim_staggered(n = 120, tau = function(e, g) 1 + e, sd = 1, seed = 8)
  d$state <- (d$id - 1) %/% 6
  x <- fit_panel(d, "twfe", cluster = "state")
  expect_equal(x$settings$df, 19)
  skip_if_not_installed("fixest")
  d$D <- as.numeric(d$first > 0 & d$t >= d$first)
  m <- fixest::feols(y ~ D | id + t, d, cluster = ~state)
  expect_equal(x$att$std_error, as.vector(fixest::se(m)), tolerance = 1e-6)
  d$state[1] <- 99
  expect_error(fit_panel(d, "twfe", cluster = "state"), "varies within units")
})

test_that("the pre-trend test is a Wald test on the leads with their covariance", {
  d <- sim_staggered(n = 90, tau = function(e, g) 1 + e, sd = 1, seed = 2)
  for (m in c("dynamic", "sun_abraham", "callaway_santanna")) {
    x <- fit_panel(d, m, leads = 4, lags = 2)
    k <- which(x$estimates$rel_time < 0 & !is.na(x$estimates$std_error))
    b <- x$estimates$estimate[k]
    stat <- drop(t(b) %*% solve(x$vcov[k, k], b))
    expect_equal(x$pretrend$statistic, stat, tolerance = 1e-8, info = m)
    expect_equal(x$pretrend$df, length(k), info = m)
    expect_equal(x$pretrend$p_value, stats::pchisq(stat, length(k), lower.tail = FALSE))
  }
  expect_equal(fit_panel(d, "dynamic", leads = 4)$pretrend$df, 3L)
  expect_equal(fit_panel(d, "twfe")$pretrend$df, 0L)
  # BJS: lead indicators on untreated observations only
  x <- fit_panel(d, "bjs", leads = 2)
  u <- d[!(d$first > 0 & d$t >= d$first), ]
  e <- ifelse(u$first > 0, u$t - u$first, -Inf)
  lm_fit <- stats::lm(y ~ I(e == -2) + I(e == -1) + factor(id) + factor(t), data = u)
  expect_equal(x$estimates$estimate[x$estimates$rel_time < 0], unname(stats::coef(lm_fit)[2:3]),
    tolerance = 1e-8
  )
  expect_equal(x$pretrend$df, 2L)
})

test_that("es_panel validates its input", {
  d <- sim_staggered(n = 30)
  expect_error(es_panel(d, "id", "t", "y", "nope"), class = "eventstudyfin_error_missing_column")
  expect_error(es_panel(d, "id", "t", "y", "first", method = "ols"),
    class = "eventstudyfin_error_input"
  )
  bad <- d
  bad$t <- bad$t + 0.5
  expect_error(es_panel(bad, "id", "t", "y", "first"), "whole numbers",
    class = "eventstudyfin_error_column_type"
  )
  bad <- d
  bad$first[1] <- 4
  expect_error(es_panel(bad, "id", "t", "y", "first"), "varies within units")
  expect_error(es_panel(rbind(d, d[1, ]), "id", "t", "y", "first"), "more than one row")
  bad <- d
  bad$y <- as.character(bad$y)
  expect_error(es_panel(bad, "id", "t", "y", "first"), class = "eventstudyfin_error_column_type")
  expect_error(fit_panel(d, "dynamic", base = 0), "negative whole number")
  expect_error(fit_panel(d, "dcdh", base = -2), "must be -1")
  expect_error(fit_panel(d, "dynamic", leads = 2, base = -3), "outside the event window")
  expect_error(fit_panel(d, "callaway_santanna", n_boot = 1), "at least 2")
  expect_error(fit_panel(d, "twfe", leads = -1), class = "eventstudyfin_error_input")
  expect_error(fit_panel(d, "twfe", level = 2), class = "eventstudyfin_error_input")
  none <- d
  none$first <- 0
  expect_error(es_panel(none, "id", "t", "y", "first"), class = "eventstudyfin_error_no_events")
  early <- d
  early$first[early$id == 1] <- 1
  expect_warning(x <- es_panel(early, "id", "t", "y", "first"), "treated in or before the first period",
    class = "eventstudyfin_warning"
  )
  expect_equal(x$n_units, 29)
})

test_that("print, tidy, glance and autoplot", {
  d <- sim_staggered(n = 60, tau = function(e, g) 1 + e, sd = 1, seed = 3)
  x <- fit_panel(d, "sun_abraham", leads = 3, lags = 3)
  expect_output(print(x), "Sun and Abraham")
  expect_output(print(x), "Pre-trends: Wald chi2\\(2\\)")
  td <- tidy(x)
  expect_identical(names(td)[1:7], c(
    "term", "estimate", "std.error", "statistic", "p.value",
    "conf.low", "conf.high"
  ))
  expect_equal(td$term, sprintf("e=%d", -3:3))
  td90 <- tidy(x, conf.level = 0.9)
  expect_true(all(td90$conf.high - td90$estimate < td$conf.high - td$estimate, na.rm = TRUE))
  gl <- glance(x)
  expect_equal(nrow(gl), 1)
  expect_true(all(c(
    "method", "att", "att_se", "n_units", "n_cohorts", "pretrend_stat",
    "pretrend_df", "pretrend_p"
  ) %in% names(gl)))
  expect_equal(gl$n_cohorts, 3)
  p <- autoplot(x)
  expect_s3_class(p, "ggplot")
  expect_silent(ggplot2::ggplot_build(p))
  tw <- fit_panel(d, "twfe")
  expect_output(print(tw), "ATT = ")
  expect_equal(tidy(tw)$term, "ATT")
  expect_error(autoplot(tw), "no event-time estimates")
  b <- es_bacon(d, "id", "t", "y", "first")
  expect_output(print(b), "Goodman-Bacon decomposition")
  expect_s3_class(autoplot(b), "ggplot")
})

# Stacked difference in differences ------------------------------------------

# The stack and weights as in Wing, Freedman and Hollingsworth's example code
# (create_sub_exp() and compute_weights()), built independently of es_panel.
build_stack <- function(d, leads, lags, never_only = FALSE, anticipation = 0) {
  g <- ifelse(d$first > 0, d$first, Inf)
  per <- range(d$t)
  subs <- lapply(sort(unique(g[is.finite(g)])), function(a) {
    if (a - leads < per[1] || a + lags > per[2]) {
      return(NULL)
    }
    clean <- if (never_only) is.infinite(g) else g > a + lags + anticipation
    s <- d[(g == a | clean) & d$t >= a - leads & d$t <= a + lags, ]
    s$treat <- as.numeric(s$first == a)
    s$rel <- s$t - a
    s$sub_exp <- a
    s
  })
  st <- do.call(rbind, subs)
  count <- function(u) length(unique(u[u > 0]))
  n_d <- tapply(st$id * st$treat, st$sub_exp, count)
  n_c <- tapply(st$id * (1 - st$treat), st$sub_exp, count)
  q <- (n_d / sum(n_d)) / (n_c / sum(n_c))
  st$w <- ifelse(st$treat == 1, 1, q[as.character(st$sub_exp)])
  st
}

test_that("stacked weights match a hand computation on a tiny panel", {
  # cohorts 3 (units 1-2), 4 (3), 5 (4), 6 (5; trimmed, no period 7), never (6-7)
  first <- c(3, 3, 4, 5, 6, 0, 0)
  d <- expand.grid(t = 1:6, id = 1:7)[c("id", "t")]
  d$first <- first[d$id]
  d$y <- withr::with_seed(1, stats::rnorm(nrow(d)))
  x <- fit_panel(d, "stacked", leads = 1, lags = 1)
  s <- x$details$sub_experiments
  expect_equal(s$cohort, 3:6)
  expect_equal(s$included, c(TRUE, TRUE, TRUE, FALSE))
  expect_equal(s$n_treated, c(2L, 1L, 1L, 1L))
  # clean controls first treated after a + 1: cohort 3 -> 5, 6, never; 4 -> 6, never; 5 -> never
  expect_equal(s$n_control[1:3], c(4L, 3L, 2L))
  # (N_a^D / N^D) / (N_a^C / N^C) with N^D = 4, N^C = 9
  expect_equal(s$weight, c((2 / 4) / (4 / 9), (1 / 4) / (3 / 9), (1 / 4) / (2 / 9), NA))
  st <- x$details$stack
  expect_equal(nrow(st), (6 + 4 + 3) * 3)
  expect_equal(st$weight[st$treated], rep(1, sum(st$treated)))
  expect_equal(unique(st$weight[!st$treated & st$sub_experiment == 4]), 3 / 4)
  expect_output(print(x), "Stacked 3 of 4 cohorts \\(39 rows\\); trimmed: 6")
  # each coefficient is the treated-share average of the sub-experiment DiDs
  Y <- matrix(d$y, 7, 6, byrow = TRUE)
  did <- function(a, e) {
    tr <- which(first == a)
    co <- which(first == 0 | first > a + 1)
    dy <- Y[, a + e] - Y[, a - 1]
    mean(dy[tr]) - mean(dy[co])
  }
  theta <- vapply(0:1, function(e) sum(c(2, 1, 1) / 4 * vapply(3:5, did, 0, e = e)), 0)
  expect_equal(x$estimates$estimate, c(0, theta), tolerance = 1e-10)
  expect_equal(x$att$estimate, mean(theta), tolerance = 1e-10)
  xn <- fit_panel(d, "stacked", leads = 1, lags = 1, control = "never")
  expect_equal(xn$details$sub_experiments$n_control[1:3], c(2L, 2L, 2L))
  expect_equal(xn$control_group, "never treated")
})

test_that("stacked equals the weighted fixest regression on the stacked data", {
  skip_if_not_installed("fixest")
  d <- sim_staggered(
    n = 90, periods = 1:10, cohorts = c(3, 5, 7, 9, Inf),
    tau = function(e, g) 1 + e * g / 4, sd = 1, seed = 5
  )
  for (never in c(FALSE, TRUE)) {
    st <- build_stack(d, leads = 2, lags = 2, never_only = never)
    x <- fit_panel(d, "stacked", leads = 2, lags = 2, control = if (never) "never" else "notyet")
    expect_equal(sort(unique(st$sub_exp)), c(3, 5, 7))
    m <- fixest::feols(y ~ i(rel, treat, ref = -1) | id^sub_exp + t^sub_exp, st, weights = ~w, cluster = ~id)
    e <- x$estimates[x$estimates$rel_time != -1, ]
    expect_equal(e$estimate, unname(stats::coef(m)), tolerance = 1e-10, info = paste("never only:", never))
    expect_equal(e$std_error, as.vector(fixest::se(m)), tolerance = 1e-8, info = paste("never only:", never))
    expect_equal(x$settings$df, length(unique(st$id)) - 1L)
    # the authors' saturated regression has the same coefficients on a balanced panel
    m2 <- fixest::feols(y ~ i(rel, treat, ref = -1) | treat + rel, st, weights = ~w)
    expect_equal(e$estimate, unname(stats::coef(m2)), tolerance = 1e-10, info = paste("never only:", never))
    k <- e$rel_time >= 0
    w <- rep(1 / 3, 3)
    expect_equal(x$att$estimate, sum(w * e$estimate[k]), tolerance = 1e-12)
    expect_equal(x$att$std_error, sqrt(drop(w %*% stats::vcov(m)[k, k] %*% w)), tolerance = 1e-8)
  }
  # coarser clusters
  d$state <- (d$id - 1) %/% 3
  x <- fit_panel(d, "stacked", leads = 2, lags = 2, cluster = "state")
  m <- fixest::feols(y ~ i(rel, treat, ref = -1) | id^sub_exp + t^sub_exp, build_stack(d, 2, 2),
    weights = ~w, cluster = ~state
  )
  expect_equal(x$estimates$std_error[x$estimates$rel_time != -1], as.vector(fixest::se(m)), tolerance = 1e-8)
  # one period of anticipation: clean controls stay untreated through a + lags + 1
  x <- fit_panel(d, "stacked", leads = 2, lags = 1, base = -2)
  st <- build_stack(d, leads = 2, lags = 1, anticipation = 1)
  expect_equal(sort(unique(st$sub_exp)), c(3, 5, 7, 9))
  m <- fixest::feols(y ~ i(rel, treat, ref = -2) | id^sub_exp + t^sub_exp, st, weights = ~w, cluster = ~id)
  expect_equal(x$estimates$estimate[x$estimates$rel_time != -2], unname(stats::coef(m)), tolerance = 1e-10)
  # unbalanced: the weighted projection is still exact
  u <- d[withr::with_seed(6, stats::runif(nrow(d))) > 0.15, ]
  x <- fit_panel(u, "stacked", leads = 2, lags = 2)
  m <- fixest::feols(outcome ~ i(rel_time, treated, ref = -1) | unit^sub_experiment + time^sub_experiment,
    x$details$stack,
    weights = ~weight, cluster = ~unit
  )
  e <- x$estimates[x$estimates$rel_time != -1, ]
  expect_equal(e$estimate, unname(stats::coef(m)), tolerance = 1e-10)
  expect_equal(e$std_error, as.vector(fixest::se(m)), tolerance = 1e-8)
})

test_that("stacked recovers the trimmed aggregate ATT under heterogeneous effects", {
  tau <- function(e, g) (e + 1) * ifelse(g == 3, 2, 0.5)
  d <- sim_staggered(n = 90, periods = 1:9, tau = tau, sd = 0, seed = 7)
  x <- fit_panel(d, "stacked", leads = 2, lags = 2)
  s <- x$details$sub_experiments
  expect_true(all(s$included))
  theta <- vapply(0:2, function(e) sum(s$n_treated / sum(s$n_treated) * tau(e, s$cohort)), 0)
  expect_equal(x$estimates$estimate, c(0, 0, theta), tolerance = 1e-8)
  expect_equal(x$att$estimate, mean(theta), tolerance = 1e-8)
})

test_that("stacked validates its window and arguments", {
  d <- sim_staggered(n = 30)
  expect_error(fit_panel(d, "stacked", leads = 3, lags = 4), "No cohort has clean controls",
    class = "eventstudyfin_error_no_events"
  )
  expect_error(fit_panel(d, "stacked", leads = 1, lags = 1, bin = TRUE), "does not apply")
  expect_error(fit_panel(d, "stacked", leads = 2, base = -3), "outside the event window")
  expect_equal(fit_panel(d, "stacked", leads = 1, lags = 1)$settings$control, "notyet")
})

# Sampling weights and covariates ----------------------------------------------

# sim_staggered() plus a unit covariate x1 that shifts adoption and trends, a
# time-varying covariate x2 and unit sampling weights w.
sim_covariates <- function(n = 300, periods = 1:8, cohorts = c(3, 5, 6, Inf), seed = 1) {
  withr::with_seed(seed, {
    x1 <- rnorm(n)
    s <- cbind(0, outer(x1, seq(0.6, -0.4, length.out = length(cohorts) - 1)))
    g <- apply(exp(s), 1, function(q) sample(cohorts, 1, prob = q))
    d <- expand.grid(t = periods, id = seq_len(n))[c("id", "t")]
    d$first <- ifelse(is.finite(g), g, 0)[d$id]
    d$x1 <- x1[d$id]
    d$x2 <- rnorm(nrow(d)) + 0.3 * d$x1
    d$x1t <- d$x1 * d$t
    d$w <- runif(n, 0.5, 2)[d$id]
    e <- d$t - g[d$id]
    d$y <- rnorm(n)[d$id] + cumsum(rnorm(length(periods)))[match(d$t, periods)] + 0.5 * d$x1t +
      0.4 * d$x2 + ifelse(e >= 0, 1 + e * g[d$id] / 3, 0) + rnorm(nrow(d))
    d
  })
}

test_that("unit weights of one reproduce the unweighted estimates", {
  d <- sim_covariates(n = 120, seed = 2)
  d$one <- 1
  for (m in c(panel_methods, "stacked")) {
    a <- fit_panel(d, m, leads = 2, lags = 2, n_boot = 0)
    b <- fit_panel(d, m, leads = 2, lags = 2, n_boot = 0, weights = "one")
    expect_equal(b$estimates, a$estimates, tolerance = 1e-10, info = m)
    expect_equal(b$att, a$att, tolerance = 1e-10, info = m)
  }
  # rescaling the weights changes nothing
  d$w10 <- 10 * d$w
  for (m in c(panel_methods, "stacked")) {
    a <- fit_panel(d, m, leads = 2, lags = 2, n_boot = 0, weights = "w")
    b <- fit_panel(d, m, leads = 2, lags = 2, n_boot = 0, weights = "w10")
    expect_equal(b$estimates, a$estimates, tolerance = 1e-10, info = m)
  }
})

test_that("weighted Callaway-Sant'Anna with covariates matches did (dr, ipw, reg)", {
  skip_if_not_installed("did")
  d <- sim_covariates()
  specs <- expand.grid(
    est = c("dr", "ipw", "reg"), ctrl = c("never", "notyet"), bp = c("varying", "universal"),
    stringsAsFactors = FALSE
  )
  specs <- specs[specs$ctrl == "never" & specs$bp == "varying" | specs$ctrl == "notyet" & specs$bp == "universal", ]
  # time-varying covariates come from the earlier period of each comparison,
  # which is not the base period for pre-treatment cells under "universal"
  n0 <- nrow(specs)
  specs <- rbind(specs, data.frame(
    est = c("dr", "ipw", "reg", "dr", "ipw"), ctrl = c("never", "never", "notyet", "notyet", "notyet"),
    bp = c("universal", "universal", "universal", "varying", "varying")
  ))
  for (r in seq_len(nrow(specs))) {
    s <- specs[r, ]
    form <- if (r > n0) ~ x1 + x2 else ~x1
    info <- paste(s$est, s$ctrl, s$bp, deparse(form))
    x <- fit_panel(d, "callaway_santanna",
      control = s$ctrl, base_period = s$bp, leads = 10, lags = 10,
      weights = "w", covariates = form, est_method = s$est
    )
    a <- suppressWarnings(suppressMessages(did::att_gt(
      "y", "t", "id", "first",
      xformla = form, data = d, weightsname = "w", est_method = s$est, bstrap = FALSE, cband = FALSE,
      control_group = if (s$ctrl == "never") "nevertreated" else "notyettreated", base_period = s$bp
    )))
    gt <- x$details$att_gt
    i <- match(paste(a$group, a$t), paste(gt$cohort, gt$time))
    expect_false(anyNA(i), info = info)
    # did fits the logit with fastglm, converged to about 1e-8
    expect_equal(gt$estimate[i], a$att, tolerance = 1e-6, info = info)
    ok <- !is.na(gt$std_error[i])
    expect_equal(gt$std_error[i][ok], a$se[ok], tolerance = 1e-6, info = info)
    agg <- x$details$aggregations
    for (ty in c("dynamic", "calendar", "group", "simple")) {
      g <- suppressWarnings(did::aggte(a, type = ty, bstrap = FALSE, cband = FALSE))
      ov <- agg$overall[agg$overall$type == ty, ]
      expect_equal(ov$estimate, g$overall.att, tolerance = 1e-6, info = paste(info, ty))
      if (ty != "group") expect_equal(ov$std_error, g$overall.se, tolerance = 1e-6, info = paste(info, ty))
      if (ty == "simple") next
      expect_equal(agg[[ty]]$estimate, g$att.egt, tolerance = 1e-6, info = paste(info, ty))
      expect_equal(agg[[ty]]$std_error, g$se.egt, tolerance = 1e-6, info = paste(info, ty))
    }
  }
  # the three estimators differ with covariates and coincide without them
  fits <- lapply(c("dr", "ipw", "reg"), function(m) {
    fit_panel(d, "callaway_santanna", leads = 2, lags = 2, covariates = ~x1, est_method = m)$estimates$estimate
  })
  expect_gt(max(abs(fits[[1]] - fits[[2]])), 1e-3)
  fits <- lapply(c("dr", "ipw", "reg"), function(m) {
    fit_panel(d, "callaway_santanna", leads = 2, lags = 2, weights = "w", est_method = m)$estimates
  })
  expect_identical(fits[[1]], fits[[2]])
  expect_identical(fits[[1]], fits[[3]])
})

test_that("weighted doubly robust multiplier bootstrap agrees with the analytic standard errors", {
  d <- sim_covariates(n = 300, seed = 3)
  args <- list(leads = 3, lags = 3, weights = "w", covariates = ~x1)
  a <- do.call(fit_panel, c(list(d, "callaway_santanna"), args))
  b <- do.call(fit_panel, c(list(d, "callaway_santanna"), args, n_boot = 2000, seed = 1))
  expect_equal(b$estimates$estimate, a$estimates$estimate)
  expect_equal(b$estimates$std_error, a$estimates$std_error, tolerance = 0.1)
  expect_true(all(b$estimates$band_high - b$estimates$estimate > a$estimates$conf_high - a$estimates$estimate))
})

test_that("weighted regressions with covariates match fixest, clustered standard errors included", {
  skip_if_not_installed("fixest")
  d <- sim_covariates(n = 200, seed = 2)
  d$D <- as.numeric(d$first > 0 & d$t >= d$first)
  d$state <- (d$id - 1) %/% 5
  for (cl in c("id", "state")) {
    clu <- if (cl == "id") NULL else "state"
    cf <- stats::as.formula(paste0("~", cl))
    # x1 is constant within units: absorbed and dropped, as fixest does
    x <- fit_panel(d, "twfe", weights = "w", covariates = c("x1", "x2", "x1t"), cluster = clu)
    m <- fixest::feols(y ~ D + x1 + x2 + x1t | id + t, d, weights = ~w, cluster = cf, notes = FALSE)
    expect_equal(x$att$estimate, stats::coef(m)[["D"]], tolerance = 1e-10, info = cl)
    expect_equal(x$att$std_error, fixest::se(m)[["D"]], tolerance = 1e-8, info = cl)

    d$rel <- ifelse(d$first > 0, d$t - d$first, -1000)
    w <- d[d$rel == -1000 | (d$rel >= -3 & d$rel <= 3), ]
    m <- fixest::feols(y ~ i(rel, ref = c(-1, -1000)) + x2 + x1t | id + t, w,
      weights = ~w, cluster = cf, notes = FALSE
    )
    x <- fit_panel(d, "dynamic", leads = 3, lags = 3, weights = "w", covariates = ~ x2 + x1t, cluster = clu)
    e <- x$estimates[x$estimates$rel_time != -1, ]
    k <- grep("^rel::", names(stats::coef(m)))
    expect_equal(e$estimate, unname(stats::coef(m)[k]), tolerance = 1e-10, info = cl)
    # fixest demeans the unbalanced sample iteratively
    expect_equal(e$std_error, unname(fixest::se(m)[k]), tolerance = 1e-6, info = cl)

    d$cohort <- ifelse(d$first > 0, d$first, 10000)
    m <- fixest::feols(y ~ sunab(cohort, t) + x2 + x1t | id + t, d, weights = ~w, cluster = cf, notes = FALSE)
    x <- fit_panel(d, "sun_abraham", leads = 7, lags = 7, weights = "w", covariates = ~ x2 + x1t, cluster = clu)
    e <- x$estimates[x$estimates$rel_time != -1, ]
    k <- grep("^t::", names(stats::coef(m)))
    # fixest's aggregate() weights the cohort shares by the observation weights
    expect_equal(e$estimate, unname(stats::coef(m)[k]), tolerance = 1e-10, info = cl)
    expect_equal(x$att$estimate, unname(stats::coef(summary(m, agg = "ATT"))[["ATT"]]), tolerance = 1e-10)
    mc <- summary(m, agg = FALSE)
    nm <- grep("cohort::", names(stats::coef(mc)), value = TRUE)
    key <- paste(sub(".*cohort::", "", nm), sub(":cohort.*", "", sub("^t::", "", nm)))
    ce <- x$details$cohort_estimates
    i <- match(paste(ce$cohort, ce$rel_time), key)
    expect_false(anyNA(i))
    expect_equal(ce$estimate, unname(stats::coef(mc)[nm])[i], tolerance = 1e-10, info = cl)
    expect_equal(ce$std_error, unname(fixest::se(mc)[nm])[i], tolerance = 1e-8, info = cl)
    W <- outer(e$rel_time, ce$rel_time, "==") * rep(ce$weight, each = nrow(e))
    expect_equal(sqrt(diag(W %*% x$details$vcov_cohort %*% t(W))), unname(fixest::se(m)[k]),
      tolerance = 1e-8, info = cl
    )
  }
})

test_that("weighted stacked regression with covariates equals fixest on the stacked data", {
  skip_if_not_installed("fixest")
  d <- sim_covariates(n = 200, periods = 1:10, cohorts = c(3, 5, 7, 9, Inf), seed = 3)
  st <- build_stack(d, leads = 2, lags = 2)
  # corrective weights from weighted unit counts, times the sampling weight
  # (build_stack() overwrites `w` with the unweighted corrective weights)
  sw <- d$w[match(st$id, d$id)]
  u <- !duplicated(paste(st$sub_exp, st$id))
  n_d <- tapply((sw * st$treat)[u], st$sub_exp[u], sum)
  n_c <- tapply((sw * (1 - st$treat))[u], st$sub_exp[u], sum)
  q <- (n_d / sum(n_d)) / (n_c / sum(n_c))
  st$wt <- ifelse(st$treat == 1, 1, q[as.character(st$sub_exp)]) * sw
  x <- fit_panel(d, "stacked", leads = 2, lags = 2, weights = "w", covariates = ~ x2 + x1t + x1)
  m <- fixest::feols(y ~ i(rel, treat, ref = -1) + x2 + x1t + x1 | id^sub_exp + t^sub_exp, st,
    weights = ~wt, cluster = ~id, notes = FALSE
  )
  e <- x$estimates[x$estimates$rel_time != -1, ]
  k <- grep("^rel::", names(stats::coef(m)))
  expect_equal(e$estimate, unname(stats::coef(m)[k]), tolerance = 1e-10)
  expect_equal(e$std_error, unname(fixest::se(m)[k]), tolerance = 1e-8)
  expect_equal(x$details$stack$weight, st$wt, tolerance = 1e-12)
})

test_that("BJS imputation with covariates and weights matches didimputation and Proposition 1", {
  skip_if_not_installed("didimputation")
  d <- sim_covariates(n = 200, seed = 4)
  d$out <- d$y
  for (wts in list(NULL, "w")) {
    info <- if (is.null(wts)) "unweighted" else "weighted"
    ref <- suppressMessages(didimputation::did_imputation(d,
      yname = "out", gname = "first", tname = "t", idname = "id",
      first_stage = ~ x2 + x1t | id + t, wname = wts, horizon = TRUE, pretrends = -3:-1
    ))
    x <- es_panel(d, "id", "t", "out", "first",
      method = "bjs", leads = 3, lags = 5, weights = wts,
      covariates = ~ x2 + x1t + x1
    )
    i <- match(x$estimates$rel_time, suppressWarnings(as.integer(ref$term)))
    expect_false(anyNA(i), info = info)
    post <- x$estimates$rel_time >= 0
    expect_equal(x$estimates$estimate, ref$estimate[i], tolerance = 1e-6, info = info)
    # didimputation scales the first-stage design by the weights twice in its
    # implied weights, so only its unweighted standard errors are comparable
    if (is.null(wts)) expect_equal(x$estimates$std_error[post], ref$std.error[i][post], tolerance = 1e-7)
  }
  # weighted: implied weights from the weighted first stage reproduce the
  # estimates (their Proposition 1) and give the Theorem 3 variance
  tr <- d$first > 0 & d$t >= d$first
  Z <- stats::model.matrix(~ factor(id) + factor(t) + x2 + x1t, d)
  f0 <- stats::lm.wfit(Z[!tr, ], d$y[!tr], d$w[!tr])
  Z <- Z[, !is.na(f0$coefficients)]
  y0 <- drop(Z %*% f0$coefficients[!is.na(f0$coefficients)])
  e1 <- (d$t - d$first)[tr]
  w1 <- d$w[tr]
  W1 <- cbind(vapply(0:5, function(k) w1 * (e1 == k) / sum(w1[e1 == k]), numeric(sum(tr))), w1 / sum(w1))
  v0 <- -(Z[!tr, ] * d$w[!tr]) %*% solve(crossprod(Z[!tr, ] * d$w[!tr], Z[!tr, ]), crossprod(Z[tr, ], W1))
  est <- colSums(W1 * d$y[tr]) + colSums(v0 * d$y[!tr])
  tau <- (d$y - y0)[tr]
  cell <- paste(d$first[tr], e1)
  s <- rowsum(cbind(w1^2 * tau, w1^2), cell)
  U <- rowsum(rbind(v0 * (d$y - y0)[!tr], W1 * (tau - (s[, 1] / s[, 2])[cell])), c(d$id[!tr], d$id[tr]))
  x <- fit_panel(d, "bjs", leads = 0, lags = 5, weights = "w", covariates = ~ x2 + x1t)
  expect_equal(c(x$estimates$estimate, x$att$estimate), unname(est), tolerance = 1e-10)
  expect_equal(c(x$estimates$std_error, x$att$std_error), unname(sqrt(colSums(U^2))), tolerance = 1e-10)
})

test_that("weighted dCDH DID_l are the weighted not-yet-treated CS event-time effects", {
  d <- sim_covariates(n = 150, seed = 5)
  x <- fit_panel(d, "dcdh", leads = 3, lags = 3, n_boot = 50, seed = 1, weights = "w")
  cs <- fit_panel(d, "callaway_santanna", control = "notyet", leads = 3, lags = 3, weights = "w")
  post <- x$estimates$rel_time >= 0
  expect_equal(x$estimates$estimate[post], cs$estimates$estimate[cs$estimates$rel_time >= 0], tolerance = 1e-10)
  expect_equal(x$estimates$n_obs[post], cs$estimates$n_obs[cs$estimates$rel_time >= 0])
  expect_true(all(x$estimates$std_error[x$estimates$rel_time != -1] > 0))
})

test_that("weights and covariates are validated and reported", {
  d <- sim_covariates(n = 60, seed = 6)
  expect_error(fit_panel(d, "dcdh", covariates = "x1"), "does not take `covariates`")
  bad <- d
  bad$w[1] <- 99
  expect_error(fit_panel(bad, "twfe", weights = "w"), "varies within units", class = "eventstudyfin_error_column_type")
  bad$w <- -d$w
  expect_error(fit_panel(bad, "twfe", weights = "w"), "non-negative", class = "eventstudyfin_error_column_type")
  expect_error(fit_panel(d, "twfe", weights = "nope"), class = "eventstudyfin_error_missing_column")
  expect_error(fit_panel(d, "twfe", covariates = "nope"), class = "eventstudyfin_error_missing_column")
  expect_error(fit_panel(d, "twfe", covariates = y ~ x1), "one-sided formula")
  expect_error(fit_panel(d, "callaway_santanna", covariates = "x1", est_method = "aipw"), "not a valid option")
  # zero weights drop units; missing covariates drop rows
  d$w0 <- ifelse(d$id <= 5, 0, d$w)
  expect_equal(fit_panel(d, "twfe", weights = "w0")$att, fit_panel(d[d$id > 5, ], "twfe", weights = "w")$att)
  d$x2[1] <- NA
  expect_equal(fit_panel(d, "twfe", covariates = "x2")$n_obs, nrow(d) - 1L)
  # column names and formulas are equivalent; factors expand to indicators
  d$region <- c("a", "b", "c")[d$id %% 3 + 1]
  a <- fit_panel(d, "callaway_santanna", leads = 2, lags = 2, covariates = c("x1", "region"), est_method = "reg")
  b <- fit_panel(d, "callaway_santanna", leads = 2, lags = 2, covariates = ~ x1 + factor(region), est_method = "reg")
  expect_equal(a$estimates, b$estimates)
  # a covariate that separates a cohort from its controls: weak overlap
  d$sep <- stats::ave(ifelse(d$first == 3, 5, 0) + withr::with_seed(1, stats::rnorm(nrow(d), sd = 0.3)), d$id)
  expect_warning(fit_panel(d, "callaway_santanna", leads = 2, lags = 2, covariates = "sep"), "Weak overlap")
  x <- fit_panel(d, "callaway_santanna", leads = 2, lags = 2, weights = "w", covariates = ~x1, est_method = "ipw")
  expect_output(print(x), "weights: w; covariates: ~x1; est_method: ipw")
  gl <- glance(x)
  expect_equal(gl[c("weights", "covariates", "est_method")], tibble::tibble(weights = "w", covariates = "~x1", est_method = "ipw"))
  expect_false(any(c("weights", "covariates", "est_method") %in% names(glance(fit_panel(d, "twfe")))))
  expect_output(print(fit_panel(d, "twfe", covariates = c("x2", "x1t"))), "covariates: x2, x1t\n")
})
