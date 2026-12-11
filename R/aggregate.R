#' Abnormal returns and their aggregates
#'
#' Accessors that turn an [es_fit()] object into tidy tibbles.
#'
#' * `es_ar()`: abnormal returns, one row per event and relative day, with
#'   the single-event test \eqn{p}-value of each event-window AR
#'   (`p_value`, two-sided, \eqn{SAR_{it} \sim t_{df_i}}), then the other
#'   columns of the event table, such as a group or surprise, matched on
#'   `event_id`. An event column named like an AR column is left out.
#' * `es_aar()`: average abnormal return (AAR) per relative day and the
#'   cumulative average abnormal return (CAAR) from the start of `window`,
#'   with cross-sectional standard errors and confidence bands.
#' * `es_car()`: cumulative abnormal return per event over `window`, with
#'   its prediction-error variance, standardised CAR (SCAR) and the
#'   single-event test \eqn{p}-value (`p_value`, two-sided,
#'   \eqn{SCAR_i \sim t_{df_i}}; Campbell, Lo and MacKinlay 1997, ch. 4).
#' * `es_bhar()`: buy-and-hold abnormal return per event over `window`.
#'
#' **Definitions.** With \eqn{N_t} events on relative day \eqn{t},
#' \eqn{AAR_t = N_t^{-1}\sum_i AR_{it}};
#' \eqn{CAR_i(\tau_1,\tau_2) = \sum_{t=\tau_1}^{\tau_2} AR_{it}};
#' \eqn{CAAR = N^{-1}\sum_i CAR_i}. The CAAR band at day \eqn{t} uses the
#' cross-sectional standard deviation of \eqn{CAR_i(\tau_1,t)}, so it
#' accounts for serial correlation and event-induced variance (the
#' "cross-sectional" approach of Brown and Warner 1985).
#' `var_car` is \eqn{\sigma_i^2 \iota' C \iota} (MacKinlay 1997, eq. 13),
#' and \eqn{SCAR_i = CAR_i / \sqrt{var\_car_i}}.
#' \eqn{BHAR_i = \prod_t (1+R_{it}) - \prod_t (1+E[R_{it}])}
#' (Barber and Lyon 1997), with \eqn{E[R_{it}]} from the fitted model
#' (`benchmark = "model"`) or the market return (`benchmark = "market"`).
#'
#' **Return scale.** With `es_data(return_type = "log")` abnormal returns
#' are log returns and the CAR is their sum, which is exact for log returns:
#' \eqn{\exp(CAR_i) - 1} is the gross abnormal return ratio minus one. With
#' simple returns the CAR is the usual arithmetic sum. BHARs always compound
#' on the simple scale, \eqn{\prod_t(1+R_{it}) = \exp(\sum_t \log(1+R_{it}))},
#' so a BHAR is the same number whichever `return_type` you analyse in
#' (up to the benchmark, which is fitted on that scale). With
#' `excess = TRUE` both legs compound excess returns.
#'
#' **BHAR without a model.** `es_bhar()` also accepts an `es_data` object
#' (calendar layout, simple returns) and then compounds each firm's
#' returns against a benchmark role, such as the market or a size and
#' book-to-market reference portfolio supplied as a factor (Barber and Lyon
#' 1997). Like [es_calendar_time()] it reads the full return history, so it
#' needs no estimation window and keeps every event with a known firm and
#' trading date, including newly listed firms (IPOs) and events that
#' [es_data()] dropped under its estimation-window rules; the holding
#' `window` may extend beyond the event window.
#'
#' **BHAR caution.** Goldsmith-Pinkham and Lyu (2025, Lemma 1) show that
#' BHARs are hard to read causally: a buy-and-hold counterfactual must match
#' the event firm's return volatility as well as its mean, and a diversified
#' index is far less volatile than one stock. So BHARs against an index can
#' be systematically non-zero, and are right-skewed with a negative median,
#' without any treatment effect. Prefer cumulative (arithmetic) measures for
#' causal claims, ideally with control-firm counterfactuals
#' ([es_control_models], [es_att()]).
#'
#' @param fit An `es_fit` object.
#' @param window Integer vector `c(start, end)` inside the event window.
#'   `NULL` (`es_ar()`, `es_aar()`) means the whole event window. Default for
#'   `es_car()` is `c(-1, 1)`, the conventional three-day announcement window;
#'   for `es_bhar()` it is the post-event part of the event window.
#' @param level Confidence level for the AAR/CAAR bands. Default 0.95.
#' @param band For `es_aar()`: `"pointwise"` (default) intervals hold day by day;
#'   `"uniform"` (sup-t) bands cover the whole AAR and CAAR paths jointly at
#'   `level`, from a Rademacher multiplier bootstrap over events with each
#'   draw studentized by its own standard error (Montiel Olea and
#'   Plagborg-Moller 2019). Use uniform bands to read a path, e.g.
#'   "no pre-event drift on any day".
#' @param n_boot,seed For `band = "uniform"`: bootstrap draws and seed.
#' @param estimation For `es_ar()`: also return estimation-window residuals?
#' @param benchmark For `es_bhar()`: `"model"` (fitted expected returns) or
#'   `"market"` (the market role). When `fit` is an `es_data` object, any
#'   market or factor role (default `"market"`, which follows
#'   `es_data(market_by = )`).
#' @param missing For `es_bhar()`: how to treat missing firm returns inside
#'   the window (thin trading, or delisting when `max_missing_event` allows
#'   it). `"benchmark"` (default) fills them with the benchmark return, so the
#'   position is assumed reinvested in the benchmark (Lyon, Barber and Tsai
#'   1999); `"drop"` skips those days in both products.
#'
#' @return A tibble. See Details for columns.
#'
#' @references
#' Barber, B. M., & Lyon, J. D. (1997). Detecting long-run abnormal stock
#' returns: The empirical power and specification of test statistics.
#' *Journal of Financial Economics*, 43(3), 341-372.
#'
#' Brown, S. J., & Warner, J. B. (1985). Using daily stock returns: The case
#' of event studies. *Journal of Financial Economics*, 14(1), 3-31.
#'
#' Campbell, J. Y., Lo, A. W., & MacKinlay, A. C. (1997). *The Econometrics
#' of Financial Markets*. Princeton University Press.
#'
#' Goldsmith-Pinkham, P., & Lyu, T. (2025). Causal inference in financial
#' event studies. arXiv:2511.15123.
#'
#' Lyon, J. D., Barber, B. M., & Tsai, C.-L. (1999). Improved methods for
#' tests of long-run abnormal stock returns. *Journal of Finance*, 54(1),
#' 165-201.
#'
#' MacKinlay, A. C. (1997). Event studies in economics and finance.
#' *Journal of Economic Literature*, 35(1), 13-39.
#'
#' @name es_aggregate
#' @family outputs
#' @examples
#' fit <- es_fit(es_data(sim_returns, sim_events, market = "mkt"))
#' es_aar(fit)
#' es_car(fit, window = c(-1, 1))
#' es_bhar(fit, window = c(0, 10))
#' # no model, so no estimation window is needed
#' es_bhar(es_data(sim_returns, sim_events, market = "mkt"), window = c(0, 60))
NULL

#' @rdname es_aggregate
#' @export
es_ar <- function(fit, window = NULL, estimation = FALSE) {
  check_fit(fit)
  w <- if (is.null(window)) fit$spec$event_window else check_sub_window(window, fit$spec)
  in_evt <- fit$ar$window == "event" & fit$ar$event_time >= w[1] & fit$ar$event_time <= w[2]
  out <- fit$ar[in_evt | (estimation & fit$ar$window == "estimation"), , drop = FALSE]
  df <- fit$params$df[match(out$event_id, fit$params$event_id)]
  out$p_value <- ifelse(out$window == "event", 2 * stats::pt(-abs(out$sar), df), NA_real_)
  # event columns go last and never replace an AR column of the same name
  add_event_covariates(out, fit$events[c("event_id", setdiff(names(fit$events), names(out)))])
}

# Event-window rows of fit$ar inside `window`.
event_rows <- function(fit, window) {
  ar <- fit$ar
  ar[ar$window == "event" & ar$event_time >= window[1] & ar$event_time <= window[2], ,
    drop = FALSE
  ]
}

#' @rdname es_aggregate
#' @export
es_aar <- function(fit, window = NULL, level = 0.95, band = c("pointwise", "uniform"),
                   n_boot = 1000L, seed = NULL) {
  check_fit(fit)
  window <- if (is.null(window)) fit$spec$event_window else check_sub_window(window, fit$spec)
  check_level(level)
  band <- match_choice(band, c("pointwise", "uniform"), "band")
  ar <- event_rows(fit, window)
  ar <- ar[order(ar$event_id, ar$event_time), , drop = FALSE]
  # Cumulative AR of each event from the window start. A missing day adds 0
  # (possible only when max_missing_event > 0).
  cum <- stats::ave(ifelse(is.na(ar$ar), 0, ar$ar), ar$event_id, FUN = cumsum)
  day <- factor(ar$event_time, levels = seq(window[1], window[2]))
  n <- as.vector(tapply(!is.na(ar$ar), day, sum, default = 0))
  aar <- as.vector(tapply(ar$ar, day, mean, na.rm = TRUE))
  aar[n == 0] <- NA_real_
  sd <- as.vector(tapply(ar$ar, day, stats::sd, na.rm = TRUE))
  caar <- as.vector(tapply(cum, day, mean))
  # CAAR band from the cross-section of cumulative ARs (Brown and Warner 1985)
  caar_se <- as.vector(tapply(cum, day, function(x) stats::sd(x) / sqrt(length(x))))
  se <- sd / sqrt(n)
  df <- pmax(n - 1, 1)
  q <- qc <- stats::qt(1 - (1 - level) / 2, df)
  if (band == "uniform") {
    n_boot <- check_count(n_boot, "n_boot", min = 99)
    id <- factor(ar$event_id)
    crit <- with_seed(seed, sup_t_crit(
      list(tapply(ar$ar, list(id, day), sum), tapply(cum, list(id, day), sum)),
      list(aar, caar), list(se, caar_se), level, n_boot
    ))
    q <- crit[1]
    qc <- crit[2]
  }
  t <- aar / se
  tibble::tibble(
    event_time = as.integer(levels(day)), n = as.integer(n), aar = aar,
    sd = sd, se = se, t = t, p_value = 2 * stats::pt(-abs(t), df),
    conf_low = aar - q * se, conf_high = aar + q * se,
    caar = caar, caar_se = caar_se,
    caar_low = caar - qc * caar_se, caar_high = caar + qc * caar_se, band = band
  )
}

# Sup-t critical values for paths of means: each event's deviation from the
# daily mean is multiplied by one Rademacher weight shared across days, which
# keeps the serial dependence within events; the level-quantile of the largest
# |t| over days is the critical value (Montiel Olea and Plagborg-Moller 2019).
# Each draw is studentized by its own standard error (a wild bootstrap-t):
# reusing the sample one misses the heavy tails of the max of many t
# statistics, and the band rejected 8-11% at the 5% level with 60 events.
sup_t_crit <- function(mats, means, ses, level, n_boot) {
  N <- nrow(mats[[1]])
  xi <- matrix(sample(c(-1, 1), N * n_boot, TRUE), n_boot)
  vapply(seq_along(mats), function(k) {
    dev <- sweep(mats[[k]], 2, means[[k]])
    n <- colSums(!is.na(dev))
    dev[is.na(dev)] <- 0
    # with xi^2 = 1 the draw's sum of squares is fixed, so its variance about
    # its own mean S / n is (Q - S^2 / n) / (n - 1)
    S <- xi %*% dev
    Q <- rep(colSums(dev^2), each = n_boot)
    nn <- rep(n, each = n_boot)
    r <- abs(S) / sqrt(pmax(Q - S^2 / nn, 0) * nn / (nn - 1))
    r[, !is.finite(ses[[k]]) | ses[[k]] <= 0 | n < 2] <- NA # days with one event or no spread
    tmax <- apply(r, 1, max, na.rm = TRUE)
    unname(stats::quantile(tmax, level, na.rm = TRUE))
  }, 0)
}

#' @rdname es_aggregate
#' @export
es_car <- function(fit, window = c(-1L, 1L)) {
  check_fit(fit)
  out <- car_table(fit, check_sub_window(window, fit$spec))
  out$p_value <- 2 * stats::pt(-abs(out$scar), out$df)
  out
}

car_table <- function(fit, window) {
  ar <- event_rows(fit, window)
  ids <- fit$params$event_id
  rows <- split(seq_len(nrow(ar)), ar$event_id)[ids]
  out <- vapply(seq_along(ids), function(j) {
    r <- ar[rows[[j]], , drop = FALSE]
    t <- as.character(r$event_time[!is.na(r$ar)])
    if (!length(t)) {
      return(c(0, NA, NA))
    } # no observed return in the window
    # var(CAR) = sigma^2 * 1' C 1 over the observed days (MacKinlay 1997, eq. 13)
    c(
      length(t), sum(r$ar, na.rm = TRUE),
      fit$params$sigma[j]^2 * sum(fit$cov[[ids[j]]][t, t, drop = FALSE])
    )
  }, numeric(3))
  res <- data.frame(
    event_id = ids, firm = fit$params$firm, window_start = window[1],
    window_end = window[2], n_days = as.integer(out[1, ]), car = out[2, ],
    var_car = out[3, ], stringsAsFactors = FALSE
  )
  res$sd_car <- sqrt(res$var_car)
  res$scar <- res$car / res$sd_car
  res$df <- fit$params$df
  res$n_estimation <- fit$params$n_estimation
  tibble::as_tibble(add_event_covariates(res, fit$events))
}

#' @rdname es_aggregate
#' @export
es_bhar <- function(fit, window = NULL, benchmark = c("model", "market"),
                    missing = c("benchmark", "drop")) {
  missing <- match_choice(missing, c("benchmark", "drop"), "missing")
  if (inherits(fit, "es_data")) {
    return(bhar_from_data(fit, window, if (base::missing(benchmark)) "market" else benchmark, missing))
  }
  check_fit(fit)
  benchmark <- match_choice(benchmark, c("model", "market"), "benchmark")
  es_check(is_return_outcome(fit$spec), sprintf("Buy-and-hold measures do not apply to %s.", fit$spec$outcome),
    fix = "Use es_car() or es_test(measure = \"car\") for the cumulative abnormal outcome."
  )
  window <- check_sub_window(window %||% default_window(fit$spec, "bhar"), fit$spec)
  ar <- event_rows(fit, window)
  es_check(benchmark == "model" || "market" %in% names(ar),
    "`benchmark = \"market\"` needs the market role.",
    type = "missing_role",
    fix = "Supply `market =` in es_data()."
  )
  bench <- if (benchmark == "market") ar$market else ar$expected
  ret <- ar$ret
  # Missing returns (thin trading, delisting): reinvest in the benchmark
  # (Lyon, Barber and Tsai 1999), or skip the day in both products.
  if (missing == "benchmark") ret <- ifelse(is.na(ret), bench, ret)
  ok <- !is.na(ret) & !is.na(bench)
  lg <- identical(fit$spec$return_type, "log")
  ids <- fit$params$event_id
  rows <- split(seq_len(nrow(ar)), ar$event_id)[ids]
  out <- vapply(rows, function(ix) {
    ix <- ix[ok[ix]]
    if (!length(ix)) {
      return(c(0, NA, NA))
    }
    c(length(ix), compound(ret[ix], lg), compound(bench[ix], lg))
  }, numeric(3))
  res <- data.frame(
    event_id = ids, firm = fit$params$firm, window_start = window[1],
    window_end = window[2], n_days = as.integer(out[1, ]), bhr = out[2, ],
    benchmark_bhr = out[3, ], bhar = out[2, ] - out[3, ],
    stringsAsFactors = FALSE
  )
  tibble::as_tibble(add_event_covariates(res, fit$events))
}

# BHAR straight from the return history (Barber and Lyon 1997): no model,
# so events without an estimation window (IPOs) and events es_data() dropped
# for estimation-window reasons are kept, as in es_calendar_time().
bhar_from_data <- function(x, window, benchmark, missing) {
  es_check(identical(x$spec$layout, "calendar") && !is.null(x$returns),
    "BHARs from es_data() need calendar dates.",
    fix = "Build `x` with the calendar layout, or pass es_fit(x)."
  )
  es_check(!identical(x$spec$return_type, "log"),
    "BHARs from es_data() need simple returns, but `x` uses log returns.",
    fix = "Rebuild `x` with es_data(..., return_type = \"simple\")."
  )
  check_string(benchmark, "benchmark")
  window <- check_window(window %||% default_window(x$spec, "bhar"), "window")
  roles <- setdiff(names(x$market), "date")
  ev <- x$events[!is.na(x$events$trading_date) & x$events$firm %in% x$returns$firm, , drop = FALSE]
  es_check(nrow(ev) > 0, "No events with a known firm and trading date.",
    type = "no_events",
    fix = "Check the `events` table against `returns`."
  )
  # benchmark = "market" follows es_data(market_by = ) when it was used
  role <- if (benchmark == "market" && !is.null(x$spec$market_by)) {
    as.character(ev[[x$spec$market_by]])
  } else {
    rep(benchmark, nrow(ev))
  }
  bad <- setdiff(unique(role), roles)
  es_check(!length(bad), sprintf(
    "Benchmark %s %s not a market or factor role.", fmt_vec(bad),
    if (length(bad) == 1) "is" else "are"
  ),
  type = "missing_role", fix = "Use \"market\" or a role supplied through `factors =`."
  )
  cal <- x$calendar
  by_firm <- split(seq_len(nrow(x$returns)), x$returns$firm)
  out <- vapply(seq_len(nrow(ev)), function(i) {
    days <- match_date(ev$trading_date[i], cal) + window[1]:window[2]
    dates <- cal[days[days >= 1 & days <= length(cal)]]
    fr <- by_firm[[ev$firm[i]]]
    ret <- x$returns$ret[fr][match_date(dates, x$returns$date[fr])]
    bench <- x$market[[role[i]]][match_date(dates, x$market$date)]
    if (missing == "benchmark") ret <- ifelse(is.na(ret), bench, ret)
    ok <- !is.na(ret) & !is.na(bench)
    if (!any(ok)) {
      return(c(0, NA, NA))
    }
    c(sum(ok), compound(ret[ok], FALSE), compound(bench[ok], FALSE))
  }, numeric(3))
  res <- data.frame(
    event_id = ev$event_id, firm = ev$firm, window_start = window[1],
    window_end = window[2], n_days = as.integer(out[1, ]), bhr = out[2, ],
    benchmark_bhr = out[3, ], bhar = out[2, ] - out[3, ],
    stringsAsFactors = FALSE
  )
  tibble::as_tibble(add_event_covariates(res, ev))
}

# Carry the user's event columns (e.g. firm characteristics) into the output.
add_event_covariates <- function(res, events) {
  m <- match(res$event_id, events$event_id)
  for (e in setdiff(names(events), reserved_event_cols)) res[[e]] <- events[[e]][m]
  res
}

check_fit <- function(fit) {
  es_check(inherits(fit, "es_fit"), "`fit` must be an es_fit object.",
    fix = "Create it with es_fit(es_data(...))."
  )
}

check_sub_window <- function(window, spec, arg = "window") {
  window <- check_window(window, arg)
  ew <- spec$event_window
  es_check(window[1] >= ew[1] && window[2] <= ew[2],
    sprintf(
      "`%s = %s` is not inside the event window %s.", arg, window_label(window),
      window_label(ew)
    ),
    type = "window",
    fix = sprintf(
      "Choose a window within %s, or widen `event_window` in es_data() to c(%d, %d).",
      window_label(ew), min(ew[1], window[1]), max(ew[2], window[2])
    )
  )
  window
}
