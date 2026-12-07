# Daily returns of firms with a static characteristic `x` whose daily slope is
# fat-tailed news, plus a common factor: the setting of Cohn, Johnson, Liu
# and Wardlaw (2026). `R` is days x firms; dates are every other calendar day.
days_panel <- function(n_firms, n_days, seed, news = 0.004) {
  set.seed(seed)
  dates <- seq(as.Date("2020-01-01"), by = "2 days", length.out = n_days)
  firms <- sprintf("F%02d", seq_len(n_firms))
  x <- rnorm(n_firms)
  R <- outer(news * rt(n_days, 3), x) + outer(0.01 * rnorm(n_days), runif(n_firms, 0.5, 1.5)) +
    0.01 * matrix(rt(n_days * n_firms, 4), n_days)
  list(
    returns = data.frame(firm = rep(firms, each = n_days), date = rep(dates, n_firms), ret = as.vector(R)),
    data = data.frame(firm = firms, x = x), R = R, dates = dates, x = x
  )
}

test_that("one-day OLS: effect, rank p-value, interval and time-series t by hand", {
  p <- days_panel(6, 8, 1)
  cs <- es_cross_section_days(p$returns, ret ~ x, event_date = p$dates[8], data = p$data, n_placebo = 5, level = 0.5)
  b <- vapply(8:3, function(t) unname(coef(lm(p$R[t, ] ~ p$x))[2]), 0)
  e <- b[1] - mean(b[-1])
  dev <- abs(b[-1] - mean(b[-1]))
  s <- cs$coef[cs$coef$term == "x", ]
  expect_equal(s$event_coef, b[1])
  expect_equal(s$placebo_mean, mean(b[-1]))
  expect_equal(s$estimate, e)
  expect_equal(s$p_value, (1 + sum(dev >= abs(e))) / 6)
  expect_equal(s$statistic, e / (sd(b[-1]) * sqrt(1 + 1 / 5)))
  expect_equal(s$p_value_t, 2 * pt(-abs(s$statistic), 4))
  # level 0.5 with L = 5: the third largest placebo deviation
  expect_equal(c(s$conf_low, s$conf_high), e + c(-1, 1) * sort(dev, decreasing = TRUE)[3])
  expect_equal(cs$placebo$estimate[cs$placebo$term == "x"], b[-1])
  expect_equal(unique(cs$placebo$start), rev(p$dates[3:7]))
  expect_equal(cs$n, 6L)
  # a non-trading event date moves to the next trading date
  expect_equal(
    es_cross_section_days(p$returns, ret ~ x, p$dates[8] - 1, data = p$data, n_placebo = 5)$coef,
    es_cross_section_days(p$returns, ret ~ x, p$dates[8], data = p$data, n_placebo = 5)$coef
  )
})

test_that("event windows sum returns; characteristics are lagged with no look-ahead", {
  p <- days_panel(8, 15, 3)
  Z <- matrix(rnorm(15 * 8), 15)
  Z[5, 2] <- NA # firm 2 carries its day-4 value forward
  r <- p$returns
  r$z <- as.vector(Z)
  r$ret[r$firm == "F03" & r$date == p$dates[12]] <- NA # leaves the event window only
  Zf <- Z
  Zf[5, 2] <- Z[4, 2]
  R <- p$R
  R[12, 3] <- NA
  cs <- es_cross_section_days(r, ret ~ x + z, p$dates[12], data = p$data, window = c(-1, 1), n_placebo = 4)
  hand <- vapply(c(11, 8:5), function(s) coef(lm(colSums(R[s:(s + 2), ]) ~ p$x + Zf[s - 1, ])), numeric(3))
  expect_equal(cs$coef$event_coef, unname(hand[, 1]))
  expect_equal(matrix(cs$placebo$estimate, 3), unname(hand[, -1]))
  expect_equal(cs$event$n_firms, 7L)
  expect_equal(unique(cs$placebo$n_firms), 8L)
  expect_equal(unique(cs$placebo$end), p$dates[10:7])
  expect_equal(cs$event$start, p$dates[11])
  expect_equal(cs$event$end, p$dates[13])
})

test_that("Woodbury GLS weights equal the direct inverse; the PCA covariance is the top of cov()", {
  set.seed(2)
  R <- matrix(rnorm(40 * 15, sd = 0.02), 40) + outer(rnorm(40, sd = 0.01), runif(15, 0.5, 1.5))
  cv <- pca_cov(R, 3)
  S <- cov(R)
  e <- eigen(S, symmetric = TRUE)
  expect_equal(tcrossprod(cv$B), e$vectors[, 1:3] %*% diag(e$values[1:3]) %*% t(e$vectors[, 1:3]))
  expect_equal(cv$d, diag(S) - rowSums(cv$B^2))
  W <- matrix(rnorm(20 * 30, sd = 0.02), 20) # fewer days than firms
  ew <- eigen(cov(W), symmetric = TRUE)
  expect_equal(tcrossprod(pca_cov(W, 4)$B), ew$vectors[, 1:4] %*% diag(ew$values[1:4]) %*% t(ew$vectors[, 1:4]))
  X <- cbind(1, rnorm(15), rnorm(15))
  Om <- tcrossprod(cv$B) + diag(cv$d)
  expect_equal(gls_weights(X, cv$B, cv$d), solve(t(X) %*% solve(Om, X), t(solve(Om, X))))
  expect_equal(gls_weights(X, pca_cov(R, 0)$B, diag(S)), solve(crossprod(X / sqrt(diag(S))), t(X / diag(S))))
})

test_that("GLS regressions use the prior covariance days and complete firms", {
  p <- days_panel(12, 40, 4)
  r <- p$returns
  r$ret[r$firm == "F01" & r$date == p$dates[15]] <- NA
  gls <- function(k) {
    es_cross_section_days(r, ret ~ x, p$dates[40],
      data = p$data, n_placebo = 4, method = "gls", n_pc = k, cov_days = 30
    )
  }
  g <- gls(2)
  direct <- function(t, k) {
    keep <- -1 # firm 1 lacks a return in the covariance days
    C <- p$R[t - 1:30, keep]
    S <- cov(C)
    e <- eigen(S, symmetric = TRUE)
    B <- e$vectors[, seq_len(k), drop = FALSE] %*% diag(sqrt(e$values[seq_len(k)]), k)
    Om <- tcrossprod(B) + diag(diag(S) - rowSums(B^2))
    X <- cbind(1, p$x[keep])
    drop(solve(t(X) %*% solve(Om, X), t(X) %*% solve(Om, p$R[t, keep])))
  }
  expect_equal(g$coef$event_coef, unname(direct(40, 2)))
  expect_equal(g$event$n_firms, 11L)
  expect_equal(g$event$n_pc, 2L)
  w <- gls(0)
  v <- apply(p$R[40 - 1:30, -1], 2, var)
  expect_equal(w$coef$event_coef, unname(coef(lm(p$R[40, -1] ~ p$x[-1], weights = 1 / v))))
  # OLS keeps firm 1, which has a return on the event day
  expect_equal(es_cross_section_days(r, ret ~ x, p$dates[40], data = p$data, n_placebo = 4)$n, 12L)
})

test_that("placebo p-values hold their size under fat-tailed news; event-day t-tests do not", {
  skip_on_cran()
  # each sample tests five characteristics, each with its own t(3) daily news
  reject <- function(s) {
    set.seed(s)
    dates <- seq(as.Date("2020-01-01"), by = "day", length.out = 50)
    X <- matrix(rnorm(150), 30)
    R <- tcrossprod(0.004 * matrix(rt(250, 3), 50), X) + outer(0.01 * rnorm(50), runif(30, 0.5, 1.5)) +
      0.01 * matrix(rt(1500, 4), 50)
    r <- data.frame(firm = rep(1:30, each = 50), date = rep(dates, 30), ret = as.vector(R))
    xs <- data.frame(firm = 1:30, X)
    f <- ret ~ X1 + X2 + X3 + X4 + X5
    ols <- es_cross_section_days(r, f, dates[50], data = xs, n_placebo = 19)$coef$p_value[-1]
    gls <- if (s <= 30) {
      es_cross_section_days(r, f, dates[50], data = xs, n_placebo = 19, method = "gls", n_pc = 2, cov_days = 30)
    }
    naive <- summary(lm(R[50, ] ~ X))$coefficients[-1, 4]
    cbind(ols = ols, gls = if (is.null(gls)) NA else gls$coef$p_value[-1], naive = naive) <= 0.05
  }
  rate <- colMeans(do.call(rbind, lapply(1:60, reject)), na.rm = TRUE)
  # 300 OLS and 150 GLS tests at 5%. With L = 19 the event's deviation from
  # the placebo mean has (L+1)/(L-1) times their variance, so a bit above 5%.
  expect_gt(rate[["ols"]], 0.025)
  expect_lt(rate[["ols"]], 0.10)
  expect_gt(rate[["gls"]], 0.015)
  expect_lt(rate[["gls"]], 0.11)
  expect_gt(rate[["naive"]], 0.3)
})

test_that("results print, tidy, glance and plot", {
  p <- days_panel(10, 30, 5)
  cs <- es_cross_section_days(p$returns, ret ~ x, p$dates[30], data = p$data, n_placebo = 19)
  expect_output(print(cs), "19 placebo windows")
  td <- tidy(cs)
  expect_true(all(c("term", "estimate", "std.error", "p.value", "p_value_t", "conf.low") %in% names(td)))
  expect_equal(glance(cs)$nobs, 10L)
  expect_s3_class(autoplot(cs), "ggplot")
  expect_s3_class(autoplot(cs, intercept = TRUE), "ggplot")
  # intercept only: the market-level event effect
  expect_equal(nrow(es_cross_section_days(p$returns, ret ~ 1, p$dates[30], n_placebo = 19)$coef), 1)
  expect_error(autoplot(es_cross_section_days(p$returns, ret ~ 1, p$dates[30], n_placebo = 19)),
    class = "eventstudyfin_error"
  )
})

test_that("input errors name the problem", {
  p <- days_panel(6, 10, 6)
  r <- p$returns
  expect_error(es_cross_section_days(r, ret ~ x, p$dates[10], data = p$data, n_placebo = 20),
    class = "eventstudyfin_error_window"
  )
  expect_error(es_cross_section_days(r, ret ~ size, p$dates[10], n_placebo = 5),
    class = "eventstudyfin_error_missing_column"
  )
  r$x <- 1
  expect_error(es_cross_section_days(r, ret ~ x, p$dates[10], data = p$data, n_placebo = 5),
    class = "eventstudyfin_error_input"
  )
  expect_error(es_cross_section_days(p$returns, ~x, p$dates[10], data = p$data),
    class = "eventstudyfin_error_input"
  )
  expect_error(
    es_cross_section_days(p$returns, ret ~ x, p$dates[10], data = p$data, method = "gls", n_pc = 5, cov_days = 5),
    class = "eventstudyfin_error_input"
  )
  expect_error(es_cross_section_days(rbind(p$returns, p$returns[1, ]), ret ~ x, p$dates[10], data = p$data),
    class = "eventstudyfin_error_duplicate"
  )
})
