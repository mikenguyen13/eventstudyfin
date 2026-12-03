#' Event-study test statistics
#'
#' Test statistics are objects of class `es_test_method`, passed to
#' [es_test()] by name (`test = "bmp"`) or as objects. Each returns a
#' statistic and its reference distribution; [es_test()] computes the
#' p-value for the requested alternative. Write your own with
#' [es_test_method()].
#'
#' Notation: \eqn{N} events, \eqn{CAR_i} over a window of \eqn{L} days,
#' \eqn{SCAR_i = CAR_i/\hat\sigma(CAR_i)} using the exact prediction-error
#' variance (see [es_car()]), \eqn{df_i} residual degrees of freedom of the
#' event's estimation regression, \eqn{T} the estimation-window length.
#'
#' | name | statistic | null distribution | robust to |
#' |---|---|---|---|
#' | `"t"` | \eqn{\overline{CAR}/(s_{CAR}/\sqrt N)} | \eqn{t_{N-1}} | event-induced variance |
#' | `"crude"` | \eqn{\overline{CAR}/(\sqrt L\, s_{AAR})}, \eqn{s_{AAR}} from estimation-window AARs | \eqn{t_{T-1}} | cross-correlation (same-date events) |
#' | `"patell"` | \eqn{\sum_i SCAR_i / \sqrt{\sum_i df_i/(df_i-2)}} | \eqn{N(0,1)} | heteroskedasticity across firms |
#' | `"bmp"` | \eqn{\overline{SCAR}/(s_{SCAR}/\sqrt N)} | \eqn{t_{N-1}} | + event-induced variance |
#' | `"kp"` | BMP \eqn{\times\sqrt{(1-\bar r)/(1+(N-1)\bar r)}} | \eqn{t_{N-1}} | + cross-correlation |
#' | `"corrado"` | \eqn{\sum_{t\in w}\bar U_t/(\sqrt L\, S_U)} | \eqn{N(0,1)} | non-normality |
#' | `"sign"` | \eqn{(w - N/2)/\sqrt{N/4}} | \eqn{N(0,1)} | non-normality |
#' | `"gen_sign"` | \eqn{(w - N\hat p)/\sqrt{N\hat p(1-\hat p)}} | \eqn{N(0,1)} | non-normality, skewness |
#' | `"grank"` | \eqn{Z\sqrt{(T-2)/(T-1-Z^2)}} | \eqn{t_{T-2}} | non-normality, event-induced variance, multi-day CARs |
#' | `"cluster"` | \eqn{\overline{CAR}/se_{CR}}, \eqn{se_{CR}} clustered by event date | \eqn{t_{G-1}} | cross-correlation of same-date events |
#' | `"skew_adj_t"` | \eqn{\sqrt N (S + \hat\gamma S^2/3 + \hat\gamma/(6N))} | \eqn{N(0,1)} | skewness (BHAR) |
#'
#' Details:
#'
#' * **t** (cross-sectional): uses only the cross-section of CARs, so it is
#'   robust to event-induced variance but not to cross-sectional correlation.
#' * **crude**: Brown and Warner's (1980, 1985) crude dependence adjustment;
#'   \eqn{s_{AAR}} is the time-series standard deviation of the average
#'   residual over the estimation window, so it absorbs cross-sectional
#'   correlation when events share calendar dates.
#' * **patell**: Patell (1976) standardised-residual test; each
#'   \eqn{SCAR_i} is \eqn{t_{df_i}} under the null with variance
#'   \eqn{df_i/(df_i-2)}.
#' * **bmp**: Boehmer, Musumeci and Poulsen (1991) standardised
#'   cross-sectional test.
#' * **kp**: Kolari and Pynnonen (2010) adjustment of BMP for average
#'   cross-correlation \eqn{\bar r} of estimation-window residuals (see
#'   [residual_correlation()]). Whenever dates are available, residuals are
#'   aligned by calendar date, so partially clustered samples get the
#'   correlation of the days they actually share. Pairs sharing fewer than
#'   `min(30, estimation length)` dates contribute \eqn{r_{ij}=0}. Without
#'   dates (event-time layout) residuals are aligned by relative day, which
#'   treats events as fully clustered. If \eqn{1 + (N-1)\bar r \le 0} the
#'   adjustment is undefined, and the statistic is `NA` with a warning.
#' * **corrado**: Corrado (1989) rank test using the Corrado and Zivney
#'   (1992) uniform ranks \eqn{U_{it} = rank_{it}/(T_i+1) - 1/2} over the
#'   estimation and event windows, \eqn{\bar U_t} the cross-sectional mean
#'   on day \eqn{t} and \eqn{S_U = \sqrt{T^{-1}\sum_t (N_t/N)\bar U_t^2}}
#'   (the \eqn{N_t/N} weight only matters for unbalanced data);
#'   multi-day windows follow Cowan (1992).
#' * **sign**: \eqn{w} = number of positive CARs, null proportion 1/2.
#' * **gen_sign**: Cowan (1992) generalized sign test, \eqn{\hat p} the
#'   average fraction of positive estimation-window abnormal returns.
#' * **grank**: Kolari and Pynnonen (2011) generalized rank test. The CAR is
#'   treated as one day: \eqn{SCAR_i^* = SCAR_i/s_{SCAR}} is ranked together
#'   with the estimation-window standardised residuals; \eqn{Z = \bar U_0/S_{\bar U}},
#'   \eqn{S_{\bar U}^2 = T^{-1}\sum_t (N_t/N)\bar U_t^2}.
#' * **cluster**: cross-sectional t with CR1 standard errors clustered by
#'   the event's trading date (\eqn{G} dates), so events on the same date,
#'   which share market and omitted-factor shocks, are not treated as
#'   independent; Goldsmith-Pinkham and Lyu (2025, Remark 2) recommend
#'   clustering on event timing. `NA` (with a warning) for one date.
#' * **skew_adj_t**: Johnson (1978) skewness-adjusted t as used for BHAR by
#'   Lyon, Barber and Tsai (1999); \eqn{S = \bar x / s_x},
#'   \eqn{\hat\gamma} the sample skewness. (Their bootstrapped version is on
#'   the roadmap.)
#'
#' @references
#' Boehmer, E., Musumeci, J., & Poulsen, A. B. (1991). Event-study
#' methodology under conditions of event-induced variance. *Journal of
#' Financial Economics*, 30(2), 253-272.
#'
#' Brown, S. J., & Warner, J. B. (1980). Measuring security price
#' performance. *Journal of Financial Economics*, 8(3), 205-258.
#'
#' Brown, S. J., & Warner, J. B. (1985). Using daily stock returns: The case
#' of event studies. *Journal of Financial Economics*, 14(1), 3-31.
#'
#' Corrado, C. J. (1989). A nonparametric test for abnormal security-price
#' performance in event studies. *Journal of Financial Economics*, 23(2),
#' 385-395.
#'
#' Corrado, C. J., & Zivney, T. L. (1992). The specification and power of the
#' sign test in event study hypothesis tests using daily stock returns.
#' *Journal of Financial and Quantitative Analysis*, 27(3), 465-478.
#'
#' Cowan, A. R. (1992). Nonparametric event study tests. *Review of
#' Quantitative Finance and Accounting*, 2(4), 343-358.
#'
#' Johnson, N. J. (1978). Modified t tests and confidence intervals for
#' asymmetrical populations. *Journal of the American Statistical
#' Association*, 73(363), 536-544.
#'
#' Kolari, J. W., & Pynnonen, S. (2010). Event study testing with
#' cross-sectional correlation of abnormal returns. *Review of Financial
#' Studies*, 23(11), 3996-4025.
#'
#' Kolari, J. W., & Pynnonen, S. (2011). Nonparametric rank tests for event
#' studies. *Journal of Empirical Finance*, 18(5), 953-971.
#'
#' Lyon, J. D., Barber, B. M., & Tsai, C.-L. (1999). Improved methods for
#' tests of long-run abnormal stock returns. *Journal of Finance*, 54(1),
#' 165-201.
#'
#' Patell, J. M. (1976). Corporate forecasts of earnings per share and stock
#' price behavior: Empirical tests. *Journal of Accounting Research*, 14(2),
#' 246-276.
#'
#' @name es_tests
#' @family tests
#' @return An `es_test_method` object.
#' @examples
#' es_list_tests()
#' es_test_bmp()
NULL

#' Build a custom test statistic
#'
#' @param name Short, unique name.
#' @param fn `function(ctx)` returning a list with `statistic`,
#'   `distribution` (`"normal"` or `"t"`) and, for `"t"`, `df`. Optionally
#'   `estimate` (defaults to the mean of `ctx$values`) and `n`. `ctx` is a
#'   list with:
#'   \describe{
#'     \item{values}{numeric vector of the measure per event (CARs or BHARs).}
#'     \item{table}{the full per-event tibble from [es_car()] or [es_bhar()].}
#'     \item{ar}{`fit$ar`: abnormal returns and residuals for all windows.}
#'     \item{window}{the test window `c(start, end)`.}
#'     \item{measure}{`"car"` or `"bhar"`.}
#'     \item{fit}{the `es_fit` object.}
#'   }
#' @param measures Measures the test applies to: `"car"`, `"bhar"` or both.
#' @param label Human-readable label.
#' @param reference Citation string.
#' @return An `es_test_method` object.
#' @family extending
#' @export
#' @examples
#' # Wilcoxon signed-rank test on CARs, normal approximation
#' wilcoxon <- es_test_method("wilcoxon", function(ctx) {
#'   x <- ctx$values
#'   n <- length(x)
#'   w <- sum(rank(abs(x))[x > 0])
#'   z <- (w - n * (n + 1) / 4) / sqrt(n * (n + 1) * (2 * n + 1) / 24)
#'   list(statistic = z, distribution = "normal")
#' }, measures = c("car", "bhar"), label = "Wilcoxon signed-rank")
#' fit <- es_fit(es_data(sim_returns, sim_events, market = "mkt"))
#' es_test(fit, test = list(wilcoxon, "bmp"))
es_test_method <- function(name, fn, measures = "car", label = name,
                           reference = "") {
  check_string(name, "name")
  es_check(is.function(fn), "`fn` must be a function(ctx).", type = "test",
           fix = "See ?es_test_method for the context object passed to `fn`.")
  es_check(length(measures) && all(measures %in% c("car", "bhar")),
           "`measures` must be \"car\", \"bhar\" or both.", type = "test")
  structure(list(name = name, label = label, fn = fn, measures = measures,
                 reference = reference),
            class = "es_test_method")
}

#' @export
print.es_test_method <- function(x, ...) {
  cat(sprintf("<es_test_method> %s: %s\n", x$name, x$label))
  cat(sprintf("  Measures: %s\n", paste(x$measures, collapse = ", ")))
  if (nzchar(x$reference)) cat(sprintf("  Reference: %s\n", x$reference))
  invisible(x)
}

# ---------------------------------------------------------------------------
# Built-in tests. es_test() passes only events with a defined measure (and,
# for CARs, a defined SCAR), so ctx$values and ctx$table need no NA filtering.

# Corrado-Zivney uniform ranks, centred at zero: rank / (T + 1) - 1/2.
urank <- function(a) rank(a) / (length(a) + 1) - 0.5

# Estimation-window residual rows of the events being tested.
est_rows <- function(ctx) {
  ctx$ar[ctx$ar$window == "estimation" & !is.na(ctx$ar$ar) &
           ctx$ar$event_id %in% ctx$table$event_id, , drop = FALSE]
}

#' @rdname es_tests
#' @export
es_test_t <- function() {
  es_test_method("t", function(ctx) {
    x <- ctx$values
    list(statistic = mean(x) / (stats::sd(x) / sqrt(length(x))), distribution = "t",
         df = length(x) - 1)
  }, measures = c("car", "bhar"), label = "Cross-sectional t",
  reference = "Brown and Warner (1985)")
}

#' @rdname es_tests
#' @export
es_test_crude <- function() {
  es_test_method("crude", function(ctx) {
    # time-series SD of the estimation-window average residual
    aar <- tapply(ctx$ar$ar[ctx$ar$window == "estimation"],
                  ctx$ar$event_time[ctx$ar$window == "estimation"], mean, na.rm = TRUE)
    L <- diff(ctx$window) + 1
    list(statistic = mean(ctx$values) / (sqrt(L) * stats::sd(aar, na.rm = TRUE)),
         distribution = "t", df = sum(!is.na(aar)) - 1)
  }, label = "Crude dependence adjustment", reference = "Brown and Warner (1980, 1985)")
}

#' @rdname es_tests
#' @export
es_test_patell <- function() {
  es_test_method("patell", function(ctx) {
    tb <- ctx$table
    es_check(all(tb$df > 2), "Patell test needs more than 2 residual degrees of freedom per event.",
             type = "test", fix = "Increase `min_estimation`.")
    # each SCAR is t(df) under H0, with variance df / (df - 2)
    list(statistic = sum(tb$scar) / sqrt(sum(tb$df / (tb$df - 2))), distribution = "normal")
  }, label = "Patell standardised residual", reference = "Patell (1976)")
}

#' @rdname es_tests
#' @export
es_test_bmp <- function() {
  es_test_method("bmp", function(ctx) {
    list(statistic = bmp_stat(ctx$table$scar), distribution = "t", df = nrow(ctx$table) - 1)
  }, label = "Boehmer-Musumeci-Poulsen", reference = "Boehmer, Musumeci and Poulsen (1991)")
}

bmp_stat <- function(s) mean(s) / (stats::sd(s) / sqrt(length(s)))

#' @rdname es_tests
#' @export
es_test_kp <- function() {
  es_test_method("kp", function(ctx) {
    n <- nrow(ctx$table)
    r <- residual_correlation(ctx$fit, ctx$table$event_id)
    # the adjustment needs 1 + (N - 1) r > 0 (positive-definite correlation)
    ok <- is.finite(r) && 1 + (n - 1) * r > 0
    if (!ok) {
      es_warn(sprintf("Mean residual correlation %.4f is at or below -1/(N-1); the Kolari-Pynnonen adjustment is undefined, so the statistic is NA.", r),
              type = "kp_undefined")
    }
    adj <- if (ok) sqrt((1 - r) / (1 + (n - 1) * r)) else NA_real_
    list(statistic = bmp_stat(ctx$table$scar) * adj, distribution = "t", df = n - 1,
         extra = list(mean_correlation = r))
  }, label = "Kolari-Pynnonen adjusted BMP", reference = "Kolari and Pynnonen (2010)")
}

#' Average pairwise correlation of estimation-window residuals
#'
#' Used by the Kolari-Pynnonen (2010) adjusted BMP test. Residuals are
#' aligned by calendar date whenever dates are available (always in the
#' calendar layout), otherwise by relative day. Pairs with fewer than
#' `min_overlap` common observations contribute zero correlation.
#'
#' @param fit An `es_fit` object.
#' @param event_ids Events to include (default: all fitted events).
#' @param min_overlap Minimum common observations for a pair to count.
#'   Default `NULL` means `min(30, estimation window length)`. A value larger
#'   than the estimation window gives a warning, because it zeroes every pair
#'   and turns KP into BMP.
#' @return A single number, the average off-diagonal correlation.
#' @family tests
#' @export
#' @examples
#' fit <- es_fit(es_data(sim_returns, sim_events, market = "mkt"))
#' residual_correlation(fit)
residual_correlation <- function(fit, event_ids = fit$params$event_id, min_overlap = NULL) {
  check_fit(fit)
  n <- length(event_ids)
  if (n < 2) return(0)
  est_len <- diff(fit$spec$estimation_window) + 1L
  if (is.null(min_overlap)) {
    min_overlap <- min(30L, est_len)
  } else {
    min_overlap <- check_count(min_overlap, "min_overlap", min = 2)
    if (min_overlap > est_len) {
      es_warn(sprintf("`min_overlap = %d` exceeds the estimation window length (%d), so every pair gets zero correlation and the KP test reduces to BMP.",
                      min_overlap, est_len), type = "min_overlap")
    }
  }
  sum(residual_cor_matrix(fit, event_ids, min_overlap)) / (n * (n - 1))
}

# Pairwise correlations of estimation-window residuals with a zero diagonal;
# shared by residual_correlation() and es_diagnose().
residual_cor_matrix <- function(fit, event_ids, min_overlap) {
  n <- length(event_ids)
  est <- fit$ar[fit$ar$window == "estimation" & fit$ar$event_id %in% event_ids &
                  !is.na(fit$ar$ar), , drop = FALSE]
  # Correlation arises from shared calendar days, so align by date whenever
  # dates exist; relative days are the fallback (treated as fully clustered).
  use_date <- any(!is.na(est$date))
  if (use_date) est <- est[!is.na(est$date), , drop = FALSE]
  key <- if (use_date) as.numeric(est$date) else est$event_time
  rows <- sort(unique(key))
  W <- matrix(NA_real_, length(rows), n)
  W[cbind(match(key, rows), match(est$event_id, event_ids))] <- est$ar
  R <- suppressWarnings(stats::cor(W, use = "pairwise.complete.obs"))
  R[crossprod(!is.na(W)) < min_overlap | is.na(R)] <- 0
  diag(R) <- 0
  R
}

#' @rdname es_tests
#' @export
es_test_corrado <- function() {
  es_test_method("corrado", function(ctx) {
    ar <- ctx$ar[ctx$ar$event_id %in% ctx$table$event_id & !is.na(ctx$ar$ar), , drop = FALSE]
    # ranks over each event's estimation + event window
    U <- stats::ave(ar$ar, ar$event_id, FUN = urank)
    Ubar <- tapply(U, ar$event_time, mean)
    Nt <- tapply(U, ar$event_time, length)
    S <- sqrt(mean((Nt / nrow(ctx$table)) * Ubar^2))   # N_t / N weights thin days
    t <- as.integer(names(Ubar))
    inw <- t >= ctx$window[1] & t <= ctx$window[2]
    list(statistic = sum(Ubar[inw]) / (sqrt(sum(inw)) * S), distribution = "normal")
  }, label = "Corrado rank", reference = "Corrado (1989); Corrado and Zivney (1992); Cowan (1992)")
}

#' @rdname es_tests
#' @export
es_test_sign <- function() {
  es_test_method("sign", function(ctx) {
    n <- length(ctx$values)
    list(statistic = (sum(ctx$values > 0) - n / 2) / sqrt(n / 4), distribution = "normal")
  }, measures = c("car", "bhar"), label = "Sign", reference = "Cowan (1992)")
}

#' @rdname es_tests
#' @export
es_test_gen_sign <- function() {
  es_test_method("gen_sign", function(ctx) {
    est <- est_rows(ctx)
    # null share of positive returns, from each event's estimation window
    p <- mean(tapply(est$ar > 0, est$event_id, mean))
    n <- length(ctx$values)
    list(statistic = (sum(ctx$values > 0) - n * p) / sqrt(n * p * (1 - p)),
         distribution = "normal", extra = list(p_hat = p))
  }, label = "Generalized sign", reference = "Cowan (1992)")
}

#' @rdname es_tests
#' @export
es_test_grank <- function() {
  es_test_method("grank", function(ctx) {
    tb <- ctx$table
    n <- nrow(tb)
    est <- est_rows(ctx)
    # The CAR enters as one extra "day" (re-standardised SCAR) ranked with the
    # estimation-window standardised residuals; day0 is a placeholder label.
    day0 <- max(ctx$fit$spec$event_window) + 1L
    g <- data.frame(id = c(est$event_id, tb$event_id),
                    t = c(est$event_time, rep(day0, n)),
                    x = c(est$sar, tb$scar / stats::sd(tb$scar)))
    U <- stats::ave(g$x, g$id, FUN = urank)
    Ubar <- tapply(U, g$t, mean)
    Nt <- tapply(U, g$t, length)
    Tn <- length(Ubar)
    Z <- Ubar[[as.character(day0)]] / sqrt(sum((Nt / n) * Ubar^2) / Tn)
    list(statistic = Z * sqrt((Tn - 2) / (Tn - 1 - Z^2)), distribution = "t",
         df = Tn - 2, extra = list(z = Z))
  }, label = "Kolari-Pynnonen generalized rank", reference = "Kolari and Pynnonen (2011)")
}

#' @rdname es_tests
#' @export
es_test_skew_adj_t <- function() {
  es_test_method("skew_adj_t", function(ctx) {
    x <- ctx$values
    n <- length(x)
    S <- mean(x) / stats::sd(x)
    g <- mean((x - mean(x))^3) / stats::sd(x)^3   # sample skewness
    list(statistic = sqrt(n) * (S + g * S^2 / 3 + g / (6 * n)), distribution = "normal",
         extra = list(skewness = g))
  }, measures = c("car", "bhar"), label = "Skewness-adjusted t",
  reference = "Johnson (1978); Lyon, Barber and Tsai (1999)")
}

#' @rdname es_tests
#' @export
es_test_cluster <- function() {
  es_test_method("cluster", function(ctx) {
    ev <- ctx$fit$events
    cl <- format(ev$trading_date[match(ctx$table$event_id, ev$event_id)])
    G <- length(unique(cl))
    if (G < 2) es_warn("The event-date clustered test needs at least two event dates; it is NA.")
    se <- cluster_se(ctx$values, rep(1, length(cl)), cl)
    list(statistic = mean(ctx$values) / se, distribution = "t", df = max(G - 1, 1))
  }, measures = c("car", "bhar"), label = "Event-date clustered t",
  reference = "Goldsmith-Pinkham and Lyu (2025)")
}

builtin_tests <- function() {
  list(t = es_test_t, crude = es_test_crude, patell = es_test_patell, cluster = es_test_cluster,
       bmp = es_test_bmp, kp = es_test_kp, corrado = es_test_corrado,
       sign = es_test_sign, gen_sign = es_test_gen_sign, grank = es_test_grank,
       skew_adj_t = es_test_skew_adj_t)
}

#' Default test batteries
#'
#' The tests [event_study()] and [es_test()] run when `test` is not given.
#' For CARs: the cross-sectional t, Patell, BMP, Kolari-Pynnonen adjusted
#' BMP, Corrado rank, generalized sign and generalized rank tests, a
#' battery that covers parametric/nonparametric and the main robustness
#' concerns (event-induced variance: BMP, Boehmer et al. 1991; cross-
#' correlation: Kolari and Pynnonen 2010; non-normality: Corrado 1989, Cowan
#' 1992, Kolari and Pynnonen 2011). For BHARs: t, skewness-adjusted t and
#' sign tests (Lyon, Barber and Tsai 1999).
#'
#' @param measure `"car"` or `"bhar"`.
#' @return Character vector of test names.
#' @family tests
#' @export
#' @examples
#' es_default_tests()
es_default_tests <- function(measure = "car") {
  measure <- match_choice(measure, c("car", "bhar"), "measure")
  if (measure == "car") {
    c("t", "patell", "bmp", "kp", "corrado", "gen_sign", "grank")
  } else {
    c("t", "skew_adj_t", "sign")
  }
}

#' @rdname es_register_model
#' @export
es_register_test <- function(test, overwrite = FALSE) {
  registry_add("tests", test, "es_test_method", builtin_tests(), overwrite,
               fix = "Create one with es_test_method().")
}

#' List available tests
#'
#' @return A tibble with one row per test: `name`, `label`, `measures`,
#'   `source`, `reference`.
#' @family tests
#' @export
#' @examples
#' es_list_tests()
es_list_tests <- function() {
  b <- lapply(builtin_tests(), function(f) f())
  u <- .es_registry$tests
  all <- c(b, u)
  tibble::tibble(
    name = vapply(all, `[[`, "", "name"),
    label = vapply(all, `[[`, "", "label"),
    measures = vapply(all, function(t) paste(t$measures, collapse = ", "), ""),
    source = c(rep("built-in", length(b)), rep("registered", length(u))),
    reference = vapply(all, `[[`, "", "reference")
  )
}

resolve_test <- function(test) registry_get("tests", test, "es_test_method", builtin_tests(), "test")
