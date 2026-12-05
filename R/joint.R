#' Per-event model diagnostics
#'
#' Fit statistics and residual checks of each event's estimation-window
#' regression, the per-firm counterpart of [es_diagnose()]:
#'
#' * `r_squared`: \eqn{1 - \sum e_t^2 / \sum (R_t - \bar R)^2} over the
#'   estimation window; negative for models with nothing estimated (the
#'   market-adjusted model) when they fit worse than the mean.
#' * `acf1`, `durbin_watson`: lag-1 autocorrelation of the residuals and
#'   \eqn{DW = \sum (e_t - e_{t-1})^2 / \sum e_t^2} (about 2 without
#'   autocorrelation).
#' * `ljung_box`, `ljung_box_p`: Ljung and Box (1978) portmanteau test over
#'   \eqn{\min(10, \lfloor n/5 \rfloor)} lags (`NA` for \eqn{n \le 10}).
#' * `shapiro_p`: Shapiro and Wilk (1965) normality test (\eqn{3 \le n \le
#'   5000}); `jarque_bera_p`: Jarque and Bera (1987),
#'   \eqn{n/6\,(S^2 + (K-3)^2/4) \sim \chi^2_2}.
#' * `zero_returns`: share of zero returns, a thin-trading flag (Maynes and
#'   Rumsey 1993).
#' * For the market model, `alpha`, `beta` and their p-values from
#'   Newey and West (1987) standard errors (Bartlett kernel, `lag`
#'   defaulting to \eqn{\lfloor 4(n/100)^{2/9} \rfloor}), which stay valid
#'   under the autocorrelation and heteroskedasticity daily residuals
#'   often have. The abnormal returns themselves are unaffected.
#'
#' Rows follow the order of `fit$params`. Days missing inside the
#' estimation window are skipped, so lagged statistics treat the observed
#' days as consecutive.
#'
#' @param fit An `es_fit` or `event_study` object.
#' @param lag Newey-West lag for the market-model coefficient tests.
#' @return A tibble with one row per event: `event_id`, `firm`, `n`, `df`,
#'   `sigma`, `r_squared`, `acf1`, `durbin_watson`, `ljung_box`,
#'   `ljung_box_p`, `shapiro_p`, `jarque_bera_p`, `zero_returns` and, for the
#'   market model, `alpha`, `alpha_p`, `beta`, `beta_p`.
#' @references
#' Jarque, C. M., & Bera, A. K. (1987). A test for normality of observations
#' and regression residuals. *International Statistical Review*, 55(2),
#' 163-172.
#'
#' Ljung, G. M., & Box, G. E. P. (1978). On a measure of lack of fit in time
#' series models. *Biometrika*, 65(2), 297-303.
#'
#' Maynes, E., & Rumsey, J. (1993). Conducting event studies with thinly
#' traded stocks. *Journal of Banking and Finance*, 17(1), 145-157.
#'
#' Newey, W. K., & West, K. D. (1987). A simple, positive semi-definite,
#' heteroskedasticity and autocorrelation consistent covariance matrix.
#' *Econometrica*, 55(3), 703-708.
#'
#' Shapiro, S. S., & Wilk, M. B. (1965). An analysis of variance test for
#' normality (complete samples). *Biometrika*, 52(3-4), 591-611.
#' @family analyses
#' @export
#' @examples
#' fit <- es_fit(es_data(sim_returns, sim_events, market = "mkt"))
#' head(es_model_check(fit))
es_model_check <- function(fit, lag = NULL) {
  if (inherits(fit, "event_study")) fit <- fit$fit
  check_fit(fit)
  if (!is.null(lag)) lag <- check_count(lag, "lag")
  est <- fit$ar[fit$ar$window == "estimation" & !is.na(fit$ar$ar), , drop = FALSE]
  est <- est[order(est$event_id, est$event_time), , drop = FALSE]
  market <- fit$model$name == "market" && "market" %in% names(est)
  by_event <- split(est, factor(est$event_id, levels = fit$params$event_id))
  rows <- lapply(seq_along(by_event), function(j) {
    d <- by_event[[j]]
    e <- d$ar
    n <- length(e)
    lb <- if (n > 10) stats::Box.test(e, lag = min(10L, n %/% 5L), type = "Ljung-Box")
    z <- (e - mean(e)) / sqrt(mean((e - mean(e))^2))
    out <- data.frame(event_id = fit$params$event_id[j], firm = fit$params$firm[j], n = n,
                      df = fit$params$df[j], sigma = fit$params$sigma[j],
                      r_squared = 1 - sum(e^2) / sum((d$ret - mean(d$ret))^2),
                      acf1 = sum(e[-1] * e[-n]) / sum(e^2),
                      durbin_watson = sum(diff(e)^2) / sum(e^2),
                      ljung_box = if (is.null(lb)) NA_real_ else unname(lb$statistic),
                      ljung_box_p = if (is.null(lb)) NA_real_ else lb$p.value,
                      shapiro_p = if (n >= 3 && n <= 5000 && stats::var(e) > 0)
                        stats::shapiro.test(e)$p.value else NA_real_,
                      jarque_bera_p = stats::pchisq(n / 6 * (mean(z^3)^2 + (mean(z^4) - 3)^2 / 4),
                                                    2, lower.tail = FALSE),
                      zero_returns = mean(d$ret == 0), stringsAsFactors = FALSE)
    if (market) {
      f <- ls_fit(cbind(alpha = 1, beta = d$market), d$ret, se = "HAC", lag = lag)
      p <- 2 * stats::pt(-abs(f$coef / sqrt(diag(f$vcov))), f$df)
      out <- cbind(out, alpha = f$coef[["alpha"]], alpha_p = p[["alpha"]],
                   beta = f$coef[["beta"]], beta_p = p[["beta"]])
    }
    out
  })
  tibble::as_tibble(do.call(rbind, rows))
}

#' Joint tests: pre-event trends and all-event hypotheses
#'
#' Tests that a single CAAR statistic cannot express.
#'
#' **`es_pretrend()`** asks whether abnormal returns before the event are
#' zero on *every* day jointly, the event-study analogue of a parallel-trends
#' check: leakage, anticipation or a misspecified model show up as pre-event
#' drift. With the \eqn{N \times k} matrix of pre-event abnormal returns
#' (complete events only), mean vector \eqn{\bar a} and sample covariance
#' \eqn{S}, Hotelling's \eqn{T^2 = N \bar a' S^{-1} \bar a} gives
#' \eqn{F = (N-k)/(k(N-1))\,T^2 \sim F(k, N-k)} under normality (Hotelling
#' 1931). \eqn{S} is estimated across events, so the test allows any
#' correlation between days and event-induced variance; it treats events
#' as independent and needs \eqn{N > k}. A pooled test of the pre-event CAR
#' is [es_test()] on the same window.
#'
#' **`es_joint_test()`** tests two hypotheses about the CARs over `window`
#' while allowing residuals of different events to be correlated on the
#' days their windows share, in the spirit of Binder's (1985) multivariate
#' regression model (MVRM). The covariance of the CARs is
#' \eqn{V_{ii} = \hat\sigma^2(CAR_i)} (the prediction-error variance of
#' [es_car()]) and \eqn{V_{ij} = s_{ij}\tau_{ij}}, with \eqn{s_{ij}} the
#' covariance of the two events' estimation-window residuals over their
#' common calendar dates (zero when they share fewer than
#' `min(30, estimation length)` dates) and \eqn{\tau_{ij}} the number of
#' calendar days the two test windows share. Without dates (event-time
#' layout) every window is taken to share all its days.
#'
#' * `"all_zero"`: \eqn{H_0: CAR_i = 0} for every event,
#'   \eqn{W = CAR' V^{-1} CAR \sim \chi^2_N}. It detects effects of either
#'   sign across firms (e.g. a regulation that helps some and hurts
#'   others), which a mean test averages away.
#' * `"mean_zero"`: \eqn{H_0: \overline{CAR} = 0},
#'   \eqn{z = \sum_i CAR_i / \sqrt{\iota' V \iota} \sim N(0,1)}; with full
#'   clustering on one date it is the portfolio (crude dependence) test.
#' * `"gls_mean"`: the generalised least squares mean (Aitken 1935)
#'   \eqn{\widehat{CAR}_{GLS} = \iota' V^{-1} CAR / \iota' V^{-1} \iota},
#'   \eqn{z = \widehat{CAR}_{GLS} \sqrt{\iota' V^{-1} \iota}}. With \eqn{V}
#'   estimated this is an estimated GLS (EGLS) mean-effect test, the class
#'   of estimator Sanders and Robins (1991) recommend: it weighs noisy and
#'   strongly correlated events down, so it has more power than
#'   `"mean_zero"` when precision differs across events, but it tests a
#'   precision-weighted mean rather than the equally weighted CAAR.
#'
#' \eqn{V} must be positive definite, which needs more estimation days than
#' clustered events. Both statistics take \eqn{V} as known, so they are
#' large-sample approximations.
#'
#' @param fit An `es_fit` or `event_study` object.
#' @param window For `es_pretrend()`, the pre-event days (default: from the
#'   start of the event window to day -1). For `es_joint_test()`, the CAR
#'   window (default `c(-1, 1)`).
#' @param standardize For `es_pretrend()`: test standardised abnormal
#'   returns (each day divided by its prediction-error standard deviation),
#'   so volatile firms weigh less? Default `FALSE`.
#' @return A tibble: `test`, `n` (events), `statistic`, `df1`, `df2` (`NA`
#'   for \eqn{\chi^2} and normal tests), `distribution`, `p_value`, `window`.
#'   `es_joint_test()` adds `estimate` (the CAAR, or the GLS mean; `NA` for
#'   `"all_zero"`).
#' @references
#' Aitken, A. C. (1935). On least squares and linear combination of
#' observations. *Proceedings of the Royal Society of Edinburgh*, 55, 42-48.
#' \doi{10.1017/S0370164600014346}
#'
#' Binder, J. J. (1985). Measuring the effects of regulation with stock
#' price data. *RAND Journal of Economics*, 16(2), 167-183.
#'
#' Binder, J. J. (1998). The event study methodology since 1969. *Review of
#' Quantitative Finance and Accounting*, 11(2), 111-137.
#'
#' Hotelling, H. (1931). The generalization of Student's ratio. *Annals of
#' Mathematical Statistics*, 2(3), 360-378.
#'
#' Sanders, R. W., & Robins, R. P. (1991). Discriminating between wealth and
#' information effects in event studies in accounting and finance research.
#' *Review of Quantitative Finance and Accounting*, 1(3), 307-329.
#' \doi{10.1007/BF02408383}
#' @name es_joint
#' @family tests
#' @examples
#' fit <- es_fit(es_data(sim_returns, sim_events, market = "mkt"))
#' es_pretrend(fit, window = c(-5, -1))
#' es_joint_test(fit, window = c(-1, 1))
NULL

#' @rdname es_joint
#' @export
es_pretrend <- function(fit, window = NULL, standardize = FALSE) {
  if (inherits(fit, "event_study")) fit <- fit$fit
  check_fit(fit)
  es_check(isTRUE(standardize) || isFALSE(standardize), "`standardize` must be TRUE or FALSE.")
  ew <- fit$spec$event_window
  es_check(ew[1] < 0, "The event window has no pre-event days.",
           fix = "Use an event window that starts before day 0, e.g. c(-10, 10).")
  w <- check_sub_window(window %||% c(ew[1], -1L), fit$spec)
  es_check(w[2] < 0, "`window` must end before the event day.", fix = "Use e.g. c(-5, -1).")
  ar <- event_rows(fit, w)
  val <- if (standardize) ar$sar else ar$ar
  days <- seq(w[1], w[2])
  A <- matrix(NA_real_, length(fit$params$event_id), length(days))
  A[cbind(match(ar$event_id, fit$params$event_id), match(ar$event_time, days))] <- val
  A <- A[stats::complete.cases(A), , drop = FALSE]
  n <- nrow(A)
  k <- length(days)
  es_check(n > k, sprintf("Hotelling's test needs more complete events (%d) than pre-event days (%d).", n, k),
           type = "no_events", fix = "Shorten `window` or add events.")
  m <- colMeans(A)
  t2 <- n * drop(crossprod(m, solve(stats::cov(A), m)))
  f <- (n - k) / (k * (n - 1)) * t2
  tibble::tibble(test = if (standardize) "hotelling_sar" else "hotelling", n = n, statistic = f,
                 df1 = k, df2 = n - k, distribution = "F",
                 p_value = stats::pf(f, k, n - k, lower.tail = FALSE), window = window_label(w))
}

#' @rdname es_joint
#' @export
es_joint_test <- function(fit, window = c(-1L, 1L)) {
  if (inherits(fit, "event_study")) fit <- fit$fit
  check_fit(fit)
  w <- check_sub_window(window, fit$spec)
  tb <- car_table(fit, w)
  tb <- tb[!is.na(tb$car) & !is.na(tb$var_car), , drop = FALSE]
  n <- nrow(tb)
  es_check(n >= 2, "The joint test needs at least two events with a CAR.", type = "no_events")
  ids <- tb$event_id
  S <- residual_cor_matrix(fit, ids, min(30L, diff(fit$spec$estimation_window) + 1L), fun = stats::cov)
  V <- S * attr(window_overlap(fit, ids, w), "shared")
  diag(V) <- tb$var_car
  ch <- tryCatch(chol(V), error = function(e) NULL)
  es_check(!is.null(ch), "The covariance of the CARs is not positive definite.", type = "test",
           fix = "Use fewer clustered events than estimation days, or a longer estimation window.")
  all0 <- sum(backsolve(ch, tb$car, transpose = TRUE)^2)
  z <- sum(tb$car) / sqrt(sum(V))
  # GLS weights V^{-1} 1 / (1' V^{-1} 1): the minimum-variance unbiased mean
  u <- backsolve(ch, backsolve(ch, rep(1, n), transpose = TRUE))
  gls <- sum(u * tb$car) / sum(u)
  zg <- gls * sqrt(sum(u))
  p <- c(stats::pchisq(all0, n, lower.tail = FALSE), 2 * stats::pnorm(-abs(c(z, zg))))
  tibble::tibble(test = c("all_zero", "mean_zero", "gls_mean"), n = n,
                 estimate = c(NA, mean(tb$car), gls), statistic = c(all0, z, zg),
                 df1 = c(length(ids), NA, NA), df2 = NA_real_, distribution = c("chisq", "normal", "normal"),
                 p_value = p, window = window_label(w))
}
