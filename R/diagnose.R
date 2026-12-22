#' Check the assumptions behind the test statistics
#'
#' Every test in [es_tests] is valid only under some assumptions: events
#' independent, no event-induced variance, roughly symmetric CARs, enough
#' events. `es_diagnose()` measures each assumption on the fitted sample,
#' flags those that fail, names the tests a failure invalidates and lists the
#' built-in tests that survive every flagged problem.
#'
#' Where a problem inflates the variance of the mean CAR by a factor
#' \eqn{v}, a test that ignores it rejects a true null with probability
#' \eqn{2\Phi(-z_{1-\alpha/2}/\sqrt v)} (column `size`). Such checks are
#' flagged when this implied size exceeds \eqn{2\alpha}:
#'
#' * **correlation**: events whose windows share calendar days share
#'   shocks. With \eqn{r_{ij}} the estimation-window residual correlation
#'   (as in [residual_correlation()]) and \eqn{o_{ij}} the share of event
#'   days the two windows have in common, \eqn{\bar\rho = \overline{r_{ij}
#'   o_{ij}}} and \eqn{v = (1 + (N-1)\bar\rho)/(1-\bar\rho)} (Kolari and
#'   Pynnonen 2010). Invalidates tests that treat events as independent.
#'   Without calendar dates (event-time layout) every pair is assumed to
#'   overlap.
#' * **kp_calibration** (CARs): the KP test divides by the same factor but
#'   with the average correlation of *all* pairs, overlapping or not. When
#'   events are spread over time and residuals are correlated (a mean or
#'   market-adjusted model leaves the market in the residuals), it
#'   over-corrects and almost never rejects. Flagged when its implied size
#'   is below \eqn{\alpha/2} or above \eqn{2\alpha}.
#' * **event_variance** (CARs): \eqn{v} is the cross-sectional variance of
#'   SCAR over its null value \eqn{\overline{df/(df-2)}} (Boehmer, Musumeci
#'   and Poulsen 1991). Invalidates tests that take the variance from the
#'   estimation window.
#' * **autocorrelation** (CARs over more than one day): \eqn{\bar\rho_1} is
#'   the mean lag-1 autocorrelation of estimation residuals, and
#'   \eqn{v = 1 + 2\sum_{k=1}^{L-1}(1-k/L)\bar\rho_1^k} the error in a
#'   variance summed over \eqn{L} days as if they were independent.
#'
#' The other checks are rules of thumb:
#'
#' * **skewness**: sample skewness of the CARs (BHARs) beyond \eqn{\pm 1}
#'   biases mean-based tests (Lyon, Barber and Tsai 1999) and the plain sign
#'   test, whose null assumes half the measures are positive (Cowan 1992).
#' * **tails**: excess kurtosis above 3. One outlier then moves the mean
#'   and the sample skewness together, so `skew_adj_t` over-rejects.
#' * **sample_size**: fewer than 30 events, where tests with a normal
#'   reference distribution are approximate (sign tests turn conservative).
#' * **event_dates**: fewer than 20 distinct event dates, too few clusters
#'   for the event-date clustered test; with \eqn{G} dates and
#'   \eqn{2/2^G > \alpha}, also too few for the CRS test to reject.
#' * **thin_trading**: more than 10% zero returns in the estimation window
#'   bias betas and variances (Scholes and Williams 1977; Maynes and Rumsey
#'   1993). It names no test; screen with `es_data(max_zero_returns = )`.
#'
#' These are diagnostics, not guarantees: thresholds are conventions and
#' the statistics are estimated. [es_placebo()] measures the actual size of
#' each test on your own data.
#'
#' @param fit An `es_fit` or `event_study` object.
#' @param window,measure,benchmark Test window, `"car"` or `"bhar"`, and
#'   BHAR benchmark, as in [es_test()].
#' @param alpha Significance level of the tests being checked.
#'
#' @return An object of class `es_diagnose`: a list with `checks` (tibble:
#'   `check`, `statistic`, `value`, `size` (implied rejection rate of a
#'   nominal-`alpha` test that ignores the problem, `NA` for rules of
#'   thumb), `flagged`, `affects` (tests the problem invalidates, comma
#'   separated), `detail`), `recommended` (built-in tests for `measure`
#'   that no flagged check invalidates), `n`, `window`, `measure`, `alpha`
#'   and `model`. `tidy()` returns `checks`.
#'
#' @references
#' Boehmer, E., Musumeci, J., & Poulsen, A. B. (1991). Event-study
#' methodology under conditions of event-induced variance. *Journal of
#' Financial Economics*, 30(2), 253-272.
#'
#' Cowan, A. R. (1992). Nonparametric event study tests. *Review of
#' Quantitative Finance and Accounting*, 2(4), 343-358.
#'
#' Kolari, J. W., & Pynnonen, S. (2010). Event study testing with
#' cross-sectional correlation of abnormal returns. *Review of Financial
#' Studies*, 23(11), 3996-4025.
#'
#' Lyon, J. D., Barber, B. M., & Tsai, C.-L. (1999). Improved methods for
#' tests of long-run abnormal stock returns. *Journal of Finance*, 54(1),
#' 165-201.
#'
#' Maynes, E., & Rumsey, J. (1993). Conducting event studies with thinly
#' traded stocks. *Journal of Banking & Finance*, 17(1), 145-157.
#'
#' Scholes, M., & Williams, J. (1977). Estimating betas from nonsynchronous
#' data. *Journal of Financial Economics*, 5(3), 309-327.
#' @family tests
#' @seealso [es_test()], [es_placebo()], [es_volatility()].
#' @export
#' @examples
#' fit <- es_fit(es_data(sim_returns, sim_events, market = "mkt"))
#' es_diagnose(fit)
#'
#' # Same-date events with correlated returns
#' sim <- es_simulate(n_events = 40, clustered = TRUE, cross_correlation = 0.3, seed = 1)
#' d <- es_data(sim$returns, sim$events, market = "mkt", quiet = TRUE)
#' dg <- es_diagnose(es_fit(d))
#' dg
#' es_test(es_fit(d), test = dg$recommended)
es_diagnose <- function(fit, window = NULL, measure = c("car", "bhar"),
                        benchmark = c("model", "market"), alpha = 0.05) {
  if (inherits(fit, "event_study")) fit <- fit$fit
  check_fit(fit)
  measure <- match_choice(measure, c("car", "bhar"), "measure")
  benchmark <- match_choice(benchmark, c("model", "market"), "benchmark")
  es_check(is.numeric(alpha) && length(alpha) == 1 && alpha > 0 && alpha < 0.5,
    "`alpha` must be a single number between 0 and 0.5.",
    fix = "Use e.g. `alpha = 0.05`."
  )
  w <- check_sub_window(window %||% default_window(fit$spec, measure), fit$spec)
  car <- measure == "car"
  tb <- if (car) car_table(fit, w) else es_bhar(fit, w, benchmark = benchmark)
  x <- if (car) tb$car else tb$bhar
  ok <- !is.na(x) & (if (car) !is.na(tb$scar) else TRUE)
  tb <- tb[ok, , drop = FALSE]
  x <- x[ok]
  ids <- tb$event_id
  n <- length(x)
  es_check(n >= 3, sprintf(
    "es_diagnose() needs at least 3 events with a defined %s; there are %d.",
    toupper(measure), n
  ),
  type = "no_events", fix = "Use a window where more events have returns."
  )
  L <- w[2] - w[1] + 1L
  size <- function(v) 2 * stats::pnorm(-stats::qnorm(1 - alpha / 2) / sqrt(pmax(v, 1e-12)))
  too_big <- function(s) is.finite(s) && s > 2 * alpha
  pct <- function(p) sprintf("%.0f%%", 100 * p)
  found <- new.env()
  found$checks <- list()
  add <- function(check, statistic, value, size, flagged, affects, detail) {
    found$checks[[length(found$checks) + 1L]] <- list(
      check = check, statistic = statistic, value = value,
      size = size, flagged = isTRUE(flagged),
      affects = paste(affects, collapse = ", "),
      detail = detail
    )
  }
  ignores_corr <- c(
    "t", "patell", "bmp", "sign", "gen_sign", "skew_adj_t", "wilcoxon", "hall",
    "permutation", "pw", "egls", "egls_z"
  )
  ignores_ev <- c("patell", "adj_patell", "crude", "corrado", "cz_sign", "date_portfolio", "egls_z", "lamb")
  # Mean-based tests, plus those assuming symmetry (sign-flip, signed-rank) or
  # half the measures positive (plain sign test, Cowan 1992): skewness breaks all.
  skew_biased <- c(
    "t", "crude", "patell", "adj_patell", "bmp", "kp", "kp_overlap", "cluster", "dutta",
    "wilcoxon", "date_portfolio", "permutation", "pw", "crs", "egls", "egls_z", "lamb",
    "pooled", "fama_macbeth", "sign"
  )
  normal_ref <- c(
    "patell", "adj_patell", "corrado", "cz_sign", "sign", "gen_sign", "skew_adj_t",
    "wilcoxon", "hall", "date_portfolio", "grank_z", "egls_z", "lamb"
  )

  # Correlation matters only on days two event windows share.
  R <- residual_cor_matrix(fit, ids, min(30L, diff(fit$spec$estimation_window) + 1L))
  O <- window_overlap(fit, ids, w)
  dated <- attr(O, "dated")
  rho_w <- sum(R * O) / (n * (n - 1))
  v_corr <- (1 + (n - 1) * rho_w) / (1 - rho_w)
  s_corr <- size(v_corr)
  add(
    "correlation", "variance inflation", v_corr, s_corr, too_big(s_corr), ignores_corr,
    sprintf(
      paste(
        "Event windows share calendar days and their residuals are correlated (mean %.3f over shared days)%s;",
        "tests that treat events as independent reject a true null %s of the time."
      ),
      rho_w, if (dated) "" else ", assuming every window overlaps (no dates)", pct(s_corr)
    )
  )

  if (car) {
    r_kp <- sum(R) / (n * (n - 1))
    k <- (1 + (n - 1) * r_kp) / (1 - r_kp)
    s_kp <- if (k > 0) size(v_corr / k) else NA_real_
    add(
      "kp_calibration", "KP / actual variance factor", k / v_corr, s_kp,
      !is.finite(s_kp) || s_kp < alpha / 2 || s_kp > 2 * alpha, "kp",
      sprintf(
        paste(
          "KP corrects for a mean correlation of %.3f across all pairs, against %.3f on the days windows",
          "actually share; the KP test rejects a true null %s of the time (\"kp_overlap\" uses the latter)."
        ),
        r_kp, rho_w, if (is.finite(s_kp)) pct(s_kp) else "(undefined)"
      )
    )

    v_ev <- stats::var(tb$scar) / mean(tb$df / (tb$df - 2))
    s_ev <- size(v_ev)
    # sq draws its null from estimation-window CARs, so event variance breaks it,
    # but its multi-day windows already carry any autocorrelation
    add(
      "event_variance", "SCAR variance ratio", v_ev, s_ev, too_big(s_ev), c(ignores_ev, "sq"),
      sprintf(
        paste(
          "CARs vary %.2f times as much as the estimation window predicts; tests using the",
          "estimation-window variance reject a true null %s of the time."
        ),
        v_ev, pct(s_ev)
      )
    )

    if (L > 1) {
      est <- fit$ar[fit$ar$window == "estimation" & fit$ar$event_id %in% ids & !is.na(fit$ar$ar), ,
        drop = FALSE
      ]
      est <- est[order(est$event_id, est$event_time), , drop = FALSE]
      e <- est$ar - stats::ave(est$ar, est$event_id)
      nx <- nrow(est)
      lag <- which(c(FALSE, est$event_id[-1] == est$event_id[-nx] & diff(est$event_time) == 1))
      num <- tapply(e[lag] * e[lag - 1], factor(est$event_id[lag], levels = ids), sum)
      rho1 <- mean(num / tapply(e^2, factor(est$event_id, levels = ids), sum), na.rm = TRUE)
      v_ac <- 1 + 2 * sum((1 - seq_len(L - 1) / L) * rho1^seq_len(L - 1))
      s_ac <- size(v_ac)
      # pooled and Fama-MacBeth take their variance from dates treated as independent
      add(
        "autocorrelation", "residual lag-1 autocorrelation", rho1, s_ac, too_big(s_ac),
        c(ignores_ev, "pooled", "fama_macbeth"),
        sprintf(
          paste(
            "Residuals are autocorrelated (%.3f), so a %d-day variance built from daily variances",
            "is off by a factor %.2f; those tests reject a true null %s of the time."
          ),
          rho1, L, v_ac, pct(s_ac)
        )
      )
    }
  }

  s <- stats::sd(x)
  g <- mean((x - mean(x))^3) / s^3
  kurt <- mean((x - mean(x))^4) / s^4 - 3
  add(
    "skewness", "skewness", g, NA_real_, abs(g) > 1, skew_biased,
    sprintf(
      paste(
        "%ss are %s (skewness %.2f). Mean-based tests and the plain sign test are biased.",
        "Use skew_adj_t, the generalized sign or rank tests (CARs), or es_bootstrap(method = \"skew_adj\")."
      ),
      toupper(measure), if (g > 0) "right-skewed" else "left-skewed", g
    )
  )
  add(
    "tails", "excess kurtosis", kurt, NA_real_, kurt > 3, "skew_adj_t",
    sprintf(paste(
      "Fat tails (excess kurtosis %.1f): an outlier moves the mean and the sample skewness together,",
      "so skew_adj_t over-rejects."
    ), kurt)
  )
  add(
    "sample_size", "events", n, NA_real_, n < 30, normal_ref,
    sprintf("Only %d events: tests with a normal reference distribution are approximate.", n)
  )

  G <- length(unique(stats::na.omit(fit$events$trading_date[match(ids, fit$events$event_id)])))
  # the smallest two-sided p-value of the sign-change test is 2 / 2^G
  crs_off <- 2 / 2^G > alpha
  add(
    "event_dates", "distinct event dates", G, NA_real_, G < 20, c("cluster", if (crs_off) "crs"),
    sprintf(
      "%d distinct event date%s: too few clusters for the event-date clustered test%s.", G, plural(G),
      if (crs_off) " and for the CRS test to reject" else ""
    )
  )

  if (is_return_outcome(fit$spec)) {
    r <- fit$ar[fit$ar$window == "estimation" & fit$ar$event_id %in% ids & !is.na(fit$ar$ret), ,
      drop = FALSE
    ]
    zero <- mean(tapply(r$ret == 0, r$event_id, mean))
    add(
      "thin_trading", "share of zero returns", zero, NA_real_, zero > 0.1, character(),
      sprintf(
        paste(
          "%s of estimation-window returns are zero: betas and residual variances are biased.",
          "Screen with es_data(max_zero_returns = ) or check sizes with es_placebo()."
        ),
        pct(zero)
      )
    )
  }

  checks <- tibble::as_tibble(do.call(rbind, lapply(found$checks, as.data.frame, stringsAsFactors = FALSE)))
  bad <- unlist(strsplit(checks$affects[checks$flagged], ", ", fixed = TRUE))
  avail <- names(Filter(function(f) measure %in% f()$measures, builtin_tests()))
  structure(
    list(
      checks = checks, recommended = setdiff(avail, bad), n = n, window = w,
      measure = measure, alpha = alpha, model = fit$model$label
    ),
    class = "es_diagnose"
  )
}

#' @export
print.es_diagnose <- function(x, ...) {
  ck <- x$checks
  cat(sprintf(
    "<es_diagnose> %s, %s %s, %d events, checked for %g%% tests\n", x$model,
    toupper(x$measure), window_label(x$window), x$n, 100 * x$alpha
  ))
  for (i in seq_len(nrow(ck))) {
    sz <- if (is.na(ck$size[i])) "" else sprintf("  size %.1f%%", 100 * ck$size[i])
    v <- ck$value[i]
    cat(sprintf(
      "  %s %-16s %-31s %8s%s\n", if (ck$flagged[i]) "!!" else "ok", ck$check[i],
      ck$statistic[i], if (v == round(v) && abs(v) >= 1) sprintf("%.0f", v) else sprintf("%.3f", v),
      sz
    ))
    if (ck$flagged[i]) {
      cat(strwrap(ck$detail[i], indent = 6, exdent = 6, width = 90), sep = "\n")
      if (nzchar(ck$affects[i])) cat(sprintf("      Unreliable: %s\n", ck$affects[i]))
    }
  }
  cat(if (length(x$recommended)) {
    sprintf(
      "Tests robust to every flagged problem: %s\n",
      paste(x$recommended, collapse = ", ")
    )
  } else {
    "No built-in test is robust to every flagged problem; see es_bootstrap() or es_calendar_time().\n"
  })
  cat("Rules of thumb, not guarantees: es_placebo() measures each test's size on your data.\n")
  invisible(x)
}

#' @rdname es_tidiers
#' @exportS3Method generics::tidy
tidy.es_diagnose <- function(x, ...) as_broom(x$checks)
