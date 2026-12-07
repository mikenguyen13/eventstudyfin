# Characteristic-based benchmark (Bessembinder, Cooper and Zhang 2019).

# 7 firms over 6 month-ends, two characteristics.
tiny_panel <- function() {
  withr::local_seed(11)
  months <- seq(as.Date("2015-02-01"), by = "month", length.out = 6) - 1
  p <- expand.grid(firm = paste0("f", 1:7), date = months, stringsAsFactors = FALSE)
  p$x1 <- rnorm(nrow(p))
  p$x2 <- runif(nrow(p))
  p$ret <- rnorm(nrow(p), 0.01, 0.05)
  p
}

# Independent re-implementation with lm(): transform each month, regress the
# returns of month t on the characteristics of month t - 1, average the
# coefficients of months t - width .. t - 1 and predict.
hand_char <- function(p, vars, width, min_months, wins = NULL, standardize = TRUE) {
  months <- sort(unique(p$date))
  k <- length(vars) + 1
  z <- do.call(rbind, lapply(split(p, p$date), function(m) {
    for (v in vars) {
      x <- m[[v]]
      if (!is.null(wins)) x <- pmin(pmax(x, quantile(x, wins[1])), quantile(x, 1 - wins[2]))
      m[[v]] <- if (standardize) c(scale(x)) else x
    }
    m
  }))
  B <- t(vapply(seq_along(months), function(t) {
    if (t == 1) {
      return(rep(NA_real_, k))
    }
    d <- merge(p[p$date == months[t], c("firm", "ret")], z[z$date == months[t - 1], c("firm", vars)])
    unname(coef(lm(reformulate(vars, "ret"), d)))
  }, numeric(k)))
  A <- t(vapply(seq_along(months), function(t) {
    w <- B[seq_len(t - 1)[seq_len(t - 1) >= t - width], , drop = FALSE]
    w <- w[complete.cases(w), , drop = FALSE]
    if (nrow(w) < min_months) rep(NA_real_, k) else colMeans(w)
  }, numeric(k)))
  t_of <- match(p$date, months)
  zl <- as.matrix(z[match(paste(p$firm, t_of - 1), paste(z$firm, match(z$date, months))), vars])
  At <- A[t_of, , drop = FALSE]
  list(coef = B, rolling = A, expected = unname(At[, 1] + rowSums(At[, -1, drop = FALSE] * zl)))
}

coef_matrix <- function(tab, vars) unname(as.matrix(tab[c("intercept", vars)]))

test_that("coefficients, rolling averages and expected returns match lm() by hand", {
  p <- tiny_panel()
  v <- c("x1", "x2")
  b <- es_char_benchmark(p, vars = v, width = 2, min_months = 1, winsorize = NULL)
  h <- hand_char(p, v, width = 2, min_months = 1)
  expect_s3_class(b, "es_char_benchmark")
  expect_equal(b$coef$date, sort(unique(p$date)))
  expect_equal(b$coef$n_firms, c(0L, 7L, 7L, 7L, 7L, 7L))
  expect_equal(b$rolling$n_months, c(0, 0, 1, 2, 2, 2))
  expect_equal(coef_matrix(b$coef, v), h$coef, tolerance = 1e-10)
  expect_equal(coef_matrix(b$rolling, v), h$rolling, tolerance = 1e-10)
  expect_equal(b$expected$expected, h$expected, tolerance = 1e-10)
  expect_equal(b$expected$ret, p$ret)
  expect_equal(sum(!is.na(b$expected$expected)), 4 * 7)

  # min_months = 2 drops month 3, which averages a single regression
  b2 <- es_char_benchmark(p, vars = v, width = 2, min_months = 2, winsorize = NULL)
  expect_equal(b2$expected$expected, hand_char(p, v, width = 2, min_months = 2)$expected, tolerance = 1e-10)
  expect_true(all(is.na(b2$expected$expected[p$date == sort(unique(p$date))[3]])))

  td <- tidy(b)
  B <- coef_matrix(b$coef, v)[-1, ]
  expect_equal(td$term, c("intercept", v))
  expect_equal(td$estimate, colMeans(B))
  expect_equal(td$std.error, apply(B, 2, sd) / sqrt(5))
  expect_equal(td$df, rep(4, 3))
  expect_output(print(b), "2 characteristics \\(standardized\\), simple returns")
})

test_that("winsorizing clips each month at its own percentiles", {
  p <- tiny_panel()
  v <- c("x1", "x2")
  b <- es_char_benchmark(p, vars = v, width = 3, min_months = 1, winsorize = 0.2)
  expect_equal(b$expected$expected, hand_char(p, v, 3, 1, wins = c(0.2, 0.2))$expected, tolerance = 1e-10)
  b_lo <- es_char_benchmark(p, vars = v, width = 3, min_months = 1, winsorize = c(0.2, 0))
  expect_equal(b_lo$expected$expected, hand_char(p, v, 3, 1, wins = c(0.2, 0))$expected, tolerance = 1e-10)
  b0 <- es_char_benchmark(p, vars = v, width = 3, min_months = 1, winsorize = NULL)
  expect_gt(max(abs(b$expected$expected - b0$expected$expected), na.rm = TRUE), 1e-4)
})

test_that("standardize = FALSE regresses on the raw characteristics", {
  p <- tiny_panel()
  v <- c("x1", "x2")
  b <- es_char_benchmark(p, vars = v, width = 2, min_months = 1, winsorize = NULL, standardize = FALSE)
  h <- hand_char(p, v, width = 2, min_months = 1, standardize = FALSE)
  expect_equal(coef_matrix(b$coef, v), h$coef, tolerance = 1e-10)
  expect_equal(b$expected$expected, h$expected, tolerance = 1e-10)
  expect_output(print(b), "raw")
})

test_that("standardizing matters only when the cross-sectional moments drift", {
  withr::local_seed(5)
  months <- seq(as.Date("2015-02-01"), by = "month", length.out = 8) - 1
  p <- expand.grid(firm = paste0("f", 1:8), date = months, stringsAsFactors = FALSE)
  base1 <- rnorm(8)
  base2 <- runif(8)
  # every month a permutation of the same values: same mean and sd
  p$x1 <- c(replicate(8, sample(base1)))
  p$x2 <- c(replicate(8, sample(base2)))
  p$ret <- rnorm(nrow(p), 0.01, 0.05)
  run <- function(p, std) {
    es_char_benchmark(p, vars = c("x1", "x2"), width = 3, min_months = 2, standardize = std)$expected$expected
  }
  expect_equal(run(p, TRUE), run(p, FALSE), tolerance = 1e-10)
  # dispersion of x1 grows month by month
  p$x1 <- p$x1 * match(p$date, months)
  expect_gt(max(abs(run(p, TRUE) - run(p, FALSE)), na.rm = TRUE), 1e-4)
})

test_that("missing characteristics are imputed at the monthly mean when predicting", {
  p <- tiny_panel()
  v <- c("x1", "x2")
  months <- sort(unique(p$date))
  at <- function(f, m) p$firm == f & p$date == months[m]
  p2 <- p
  p2$x2[at("f1", 4)] <- NA
  p2[at("f2", 4), v] <- NA
  run <- function(...) es_char_benchmark(p2, vars = v, width = 2, min_months = 1, winsorize = NULL, ...)
  b <- run()
  # month 5 regresses on the five firms with complete month-4 characteristics
  ok <- p2[p2$date == months[4] & !p2$firm %in% c("f1", "f2"), ]
  z <- data.frame(firm = ok$firm, scale(ok[v]))
  ref <- lm(ret ~ x1 + x2, merge(p2[p2$date == months[5], c("firm", "ret")], z))
  expect_equal(b$coef$n_firms[5], 5L)
  expect_equal(unlist(b$coef[5, c("intercept", v)], use.names = FALSE), unname(coef(ref)), tolerance = 1e-10)
  # month 5 averages the regressions of months 3 and 4, untouched by the gaps
  A <- hand_char(p, v, width = 2, min_months = 1)$rolling[5, ]
  z1 <- (p2$x1[at("f1", 4)] - mean(ok$x1)) / sd(ok$x1)
  expect_equal(b$expected$expected[at("f1", 5)], A[1] + A[2] * z1, tolerance = 1e-10)
  expect_true(is.na(b$expected$expected[at("f2", 5)]))
  b_no <- run(impute = FALSE)
  expect_true(is.na(b_no$expected$expected[at("f1", 5)]))
  expect_equal(b_no$coef, b$coef)
  # raw scale: the imputed value is the raw cross-sectional mean
  Ar <- hand_char(p, v, width = 2, min_months = 1, standardize = FALSE)$rolling[5, ]
  expect_equal(run(standardize = FALSE)$expected$expected[at("f1", 5)],
    Ar[1] + Ar[2] * p2$x1[at("f1", 4)] + Ar[3] * mean(ok$x2),
    tolerance = 1e-10
  )
})

test_that("lag = 0 takes characteristics that are already lagged", {
  p <- tiny_panel()
  v <- c("x1", "x2")
  months <- sort(unique(p$date))
  shifted <- p
  prev <- match(paste(p$firm, match(p$date, months) - 1), paste(p$firm, match(p$date, months)))
  shifted[v] <- p[prev, v]
  b1 <- es_char_benchmark(p, vars = v, width = 2, min_months = 1)
  b0 <- es_char_benchmark(shifted, vars = v, width = 2, min_months = 1, lag = 0)
  expect_equal(b0$expected, b1$expected)
  expect_equal(b0$coef, b1$coef)
})

test_that("log returns are benchmarked against expected log returns", {
  p <- tiny_panel()
  b <- es_char_benchmark(p, vars = c("x1", "x2"), width = 2, min_months = 1, return_type = "log")
  expect_equal(b$expected$ret, log1p(p$ret))
  p$ret <- log1p(p$ret)
  expect_equal(b$expected$expected, es_char_benchmark(p, vars = c("x1", "x2"), width = 2, min_months = 1)$expected$expected)
  expect_output(print(b), "log returns")
})

# 30 firms over 36 month-ends; five events, four of them close together.
char_study <- function() {
  withr::local_seed(3)
  months <- seq(as.Date("2012-02-01"), by = "month", length.out = 36) - 1
  p <- expand.grid(firm = sprintf("F%02d", 1:30), date = months, stringsAsFactors = FALSE)
  p$x1 <- rnorm(nrow(p))
  p$x2 <- rnorm(nrow(p))
  p$ret <- rnorm(nrow(p), 0.01, 0.05)
  ev <- data.frame(firm = sprintf("F%02d", 1:5), event_date = months[c(15, 16, 18, 15, 28)])
  d <- es_data(p[c("firm", "date", "ret")], ev,
    estimation_window = c(-8, -1), event_window = c(0, 6), min_estimation = 5, quiet = TRUE
  )
  list(p = p, d = d, months = months)
}

test_that("es_model_char benchmarks each event firm against its own expected return", {
  s <- char_study()
  v <- c("x1", "x2")
  m <- es_model_char(s$p, vars = v, width = 6, min_months = 3)
  fit <- es_fit(s$d, model = m)
  b <- es_char_benchmark(s$p, vars = v, width = 6, min_months = 3)
  expect_equal(fit$model$benchmark$coef, b$coef)
  expect_equal(fit$model$label, "Characteristic-based expected return")
  key <- function(x) paste(x$firm, x$date)
  expect_equal(fit$ar$expected, b$expected$expected[match(key(fit$ar), key(b$expected))])
  expect_equal(fit$ar$ar, fit$ar$ret - fit$ar$expected)
  # residual variance from the estimation window, nothing estimated
  est <- fit$ar[fit$ar$window == "estimation" & fit$ar$event_id == fit$ar$event_id[1], ]
  expect_equal(fit$ar$var_ar[1], var(est$ar))
  expect_equal(es_car(fit, window = c(1, 6))$car[1], sum(fit$ar$ar[fit$ar$event_id == fit$ar$event_id[1] &
    fit$ar$event_time >= 1 & fit$ar$event_time <= 6]))
  # characteristics dated on any day of the month line up with month-end returns
  p1 <- s$p
  p1$date <- as.Date(format(p1$date, "%Y-%m-01"))
  fit1 <- es_fit(s$d, model = es_model_char(p1, vars = v, width = 6, min_months = 3))
  expect_equal(fit1$ar$expected, fit$ar$expected)
  # the unprepared model is still usable afterwards
  expect_equal(es_fit(s$d, model = m)$ar$expected, fit$ar$expected)
})

test_that("the matched variant averages the nearest expected returns of eligible firms", {
  s <- char_study()
  fit <- es_fit(s$d, model = es_model_char(s$p, vars = c("x1", "x2"), n_match = 3, width = 6, min_months = 3))
  expect_equal(fit$model$label, "Characteristic-matched firms (3)")
  ex <- fit$model$benchmark$expected
  hand_match <- function(firm, date, ban, n) {
    vapply(seq_along(date), function(i) {
      m <- ex[ex$date == date[i] & !is.na(ex$ret) & !is.na(ex$expected), ]
      e0 <- m$expected[m$firm == firm]
      m <- m[!m$firm %in% ban, ]
      mean(m$ret[order(abs(m$expected - e0))][seq_len(n)])
    }, 0)
  }
  rows <- function(fit, f) fit$ar[fit$ar$firm == f, ]
  # F01's span covers the events of F02, F03 and F04; F05's covers none
  r1 <- rows(fit, "F01")
  expect_equal(r1$expected, hand_match("F01", r1$date, c("F01", "F02", "F03", "F04"), 3))
  r5 <- rows(fit, "F05")
  expect_equal(r5$expected, hand_match("F05", r5$date, "F05", 3))
  fit1 <- es_fit(s$d, model = es_model_char(s$p, vars = c("x1", "x2"), n_match = 1, width = 6, min_months = 3))
  r5 <- rows(fit1, "F05")
  expect_equal(r5$expected, hand_match("F05", r5$date, "F05", 1))
})

test_that("pooled and Fama-MacBeth tests match hand computations", {
  s <- char_study()
  fit <- es_fit(s$d, model = es_model_char(s$p, vars = c("x1", "x2"), width = 6, min_months = 3))
  res <- es_test(fit, test = c("pooled", "fama_macbeth"), window = c(1, 6))
  a <- fit$ar[fit$ar$window == "event" & fit$ar$event_time >= 1 & fit$ar$event_time <= 6, ]
  # clustered by calendar month, CR1 small-sample factor G / (G - 1)
  G <- length(unique(a$date))
  u <- tapply(a$ar - mean(a$ar), a$date, sum)
  se <- sqrt(G / (G - 1) * sum(u^2)) / nrow(a)
  m <- tapply(a$ar, a$date, mean)
  expect_equal(res$estimate, c(mean(a$ar), mean(m)))
  expect_equal(res$statistic, c(mean(a$ar) / se, mean(m) / (sd(m) / sqrt(G))))
  expect_equal(res$df, c(G - 1, G - 1))
  expect_equal(res$p_value, 2 * pt(-abs(res$statistic), G - 1))
  # one calendar month cannot measure the cross-month variation
  one <- list(
    window = c(1, 1), table = data.frame(event_id = 1:2),
    ar = data.frame(event_id = 1:2, window = "event", event_time = 1, date = s$months[20], ar = c(0.01, 0.03))
  )
  for (tm in list(es_test_pooled(), es_test_fama_macbeth())) {
    expect_warning(r <- tm$fn(one), "at least two dates")
    expect_true(is.na(r$statistic))
  }
})

test_that("pooled and Fama-MacBeth tests need calendar dates", {
  d <- es_data(sim_event_time, event_time = "event_time", market = "mkt", quiet = TRUE)
  expect_error(es_test(es_fit(d), test = "pooled", window = c(0, 5)), class = "eventstudyfin_error_test")
})

test_that("invalid inputs give classed errors", {
  p <- tiny_panel()
  v <- c("x1", "x2")
  expect_error(es_char_benchmark(rbind(p, p[1, ]), vars = v), class = "eventstudyfin_error_duplicate")
  expect_error(es_char_benchmark(p, vars = v, width = 3, min_months = 4), "exceeds `width`")
  p$intercept <- 1
  expect_error(es_char_benchmark(p, vars = c("x1", "intercept")), "reserved")
  expect_error(es_char_benchmark(p, vars = "nope"), class = "eventstudyfin_error")
  expect_error(es_model_char(p, vars = v, n_match = 0), class = "eventstudyfin_error")
  p$firm[1] <- NA
  expect_error(es_char_benchmark(p, vars = v), class = "eventstudyfin_error_missing_value")
  m <- es_model_char(tiny_panel(), vars = v)
  expect_error(m$fit(data.frame()), class = "eventstudyfin_error_model")

  s <- char_study()
  expect_error(es_fit(s$d, model = es_model_char(rbind(s$p, s$p[1, ]), vars = v)),
    class = "eventstudyfin_error_duplicate"
  )
  expect_error(es_fit(s$d, model = es_model_char(s$p, vars = v, width = 40)), "min_months")
  daily <- es_data(sim_returns, sim_events, market = "mkt", quiet = TRUE)
  chars <- data.frame(firm = daily$returns$firm, date = daily$returns$date, x1 = 1)
  expect_error(es_fit(daily, model = es_model_char(chars, "x1")), "several dates in a month")
  et <- es_data(sim_event_time, event_time = "event_time", market = "mkt", quiet = TRUE)
  expect_error(es_fit(et, model = es_model_char(chars, "x1")), class = "eventstudyfin_error_model")
})

# A universe of n firms over n_months month-ends: returns load on last
# month's persistent characteristics plus a common monthly shock, so
# abnormal returns are correlated across firms within a month.
char_universe <- function(seed, n = 50, n_months = 40, f_sd = 0.03, rho = 0.9) {
  withr::local_seed(seed)
  ar1 <- function() {
    x <- matrix(rnorm(n * n_months), n)
    for (t in 2:n_months) x[, t] <- rho * x[, t - 1] + sqrt(1 - rho^2) * x[, t]
    x
  }
  x1 <- ar1()
  x2 <- ar1()
  lag1 <- function(x) cbind(NA, x[, -n_months])
  ret <- 0.01 + 0.01 * lag1(x1) - 0.005 * lag1(x2) +
    rep(rnorm(n_months, 0, f_sd), each = n) + rnorm(n * n_months, 0, 0.06)
  months <- seq(as.Date("2001-02-01"), by = "month", length.out = n_months) - 1
  data.frame(firm = sprintf("F%03d", seq_len(n)), date = rep(months, each = n), x1 = c(x1), x2 = c(x2), ret = c(ret))
}

# Events among firms with a high x1 in their event month, so returns after
# the event are high, as the characteristic predicts, with no event effect.
pick_events <- function(u, n_events, at) {
  months <- sort(unique(u$date))
  m <- sample(at, n_events, TRUE)
  firm <- vapply(m, function(i) {
    x <- u[u$date == months[i], ]
    sample(x$firm[x$x1 > quantile(x$x1, 0.7)], 1)
  }, "")
  unique(data.frame(firm = firm, event_date = months[m]))
}

# Mean characteristic and market-adjusted ARs over months 1-12 after each
# event, and the p-values of the pooled and Fama-MacBeth tests.
char_size_rep <- function(seed, n_events = 30) {
  u <- char_universe(seed)
  withr::local_seed(seed)
  ev <- pick_events(u, n_events, 22:28)
  ex <- es_char_benchmark(u, vars = c("x1", "x2"), width = 18, min_months = 12)$expected
  months <- sort(unique(u$date))
  mo <- match(ex$date, months)
  mar <- ex$ret - ave(ex$ret, mo, FUN = function(r) mean(r, na.rm = TRUE))
  e0 <- match(ev$event_date, months)
  ar <- do.call(rbind, lapply(seq_len(nrow(ev)), function(i) {
    r <- which(ex$firm == ev$firm[i] & mo > e0[i] & mo <= e0[i] + 12)
    data.frame(
      event_id = i, window = "event", event_time = mo[r] - e0[i], date = ex$date[r],
      ar = ex$ret[r] - ex$expected[r], mar = mar[r]
    )
  }))
  ctx <- list(window = c(1, 12), ar = ar, table = data.frame(event_id = seq_len(nrow(ev))))
  p <- function(tm) {
    r <- tm$fn(ctx)
    2 * pt(-abs(r$statistic), r$df)
  }
  c(pooled = p(es_test_pooled()), fama_macbeth = p(es_test_fama_macbeth()), ar = mean(ar$ar), mar = mean(ar$mar))
}

test_that("events picked on characteristics have no characteristic AR, and the tests keep their size", {
  skip_on_cran()
  r <- t(vapply(1:40, char_size_rep, numeric(4)))
  expect_lt(abs(mean(r[, "ar"])), 0.003)
  # market-adjusted returns attribute the characteristic premium to the event
  expect_gt(mean(r[, "mar"]), 0.004)
  expect_lt(abs(mean(r[, "pooled"] < 0.10) - 0.10), 0.12)
  expect_lt(abs(mean(r[, "fama_macbeth"] < 0.10) - 0.10), 0.12)
})

test_that("es_model_char tests keep their size through es_fit()", {
  skip_if_not_slow()
  p <- t(vapply(1:200, function(s) {
    u <- char_universe(s, n = 60, n_months = 48)
    withr::local_seed(s)
    ev <- pick_events(u, 25, 26:34)
    d <- es_data(u[!is.na(u$ret), c("firm", "date", "ret")], ev,
      estimation_window = c(-12, -1), event_window = c(0, 12), min_estimation = 6, quiet = TRUE
    )
    unlist(lapply(list(own = NULL, matched = 5), function(k) {
      m <- es_model_char(u, c("x1", "x2"), n_match = k, width = 24, min_months = 12)
      es_test(es_fit(d, model = m, quiet = TRUE), test = c("pooled", "fama_macbeth"), window = c(1, 12))$p_value
    }))
  }, numeric(4)))
  expect_true(all(abs(colMeans(p < 0.05) - 0.05) < 0.03))
})
