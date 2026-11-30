#' Abnormal returns and their aggregates
#'
#' Accessors that turn an [es_fit()] object into tidy tibbles.
#'
#' * `es_ar()`: abnormal returns, one row per event and relative day.
#' * `es_aar()`: average abnormal return (AAR) per relative day and the
#'   cumulative average abnormal return (CAAR) from the start of `window`,
#'   with cross-sectional standard errors and confidence bands.
#' * `es_car()`: cumulative abnormal return per event over `window`, with
#'   its prediction-error variance and standardised CAR (SCAR).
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
#' @param fit An `es_fit` object.
#' @param window Integer vector `c(start, end)` inside the event window.
#'   `NULL` (`es_ar()`, `es_aar()`) means the whole event window. Default for
#'   `es_car()` is `c(-1, 1)`, the conventional three-day announcement window;
#'   for `es_bhar()` it is the post-event part of the event window.
#' @param level Confidence level for the AAR/CAAR bands. Default 0.95.
#' @param estimation For `es_ar()`: also return estimation-window residuals?
#' @param benchmark For `es_bhar()`: `"model"` (fitted expected returns) or
#'   `"market"` (the market role).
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
NULL

#' @rdname es_aggregate
#' @export
es_ar <- function(fit, window = NULL, estimation = FALSE) {
  check_fit(fit)
  ar <- fit$ar
  if (!estimation) ar <- ar[ar$window == "event", , drop = FALSE]
  if (!is.null(window)) {
    window <- check_sub_window(window, fit$spec)
    ar <- ar[ar$window == "event" & ar$event_time >= window[1] &
               ar$event_time <= window[2] | (estimation & ar$window == "estimation"), ,
             drop = FALSE]
  }
  ar
}

#' @rdname es_aggregate
#' @export
es_aar <- function(fit, window = NULL, level = 0.95) {
  check_fit(fit)
  window <- if (is.null(window)) fit$spec$event_window else check_sub_window(window, fit$spec)
  check_level(level)
  ar <- fit$ar[fit$ar$window == "event" & fit$ar$event_time >= window[1] &
                 fit$ar$event_time <= window[2], , drop = FALSE]
  ar <- ar[order(ar$event_id, ar$event_time), , drop = FALSE]
  # cumulative AR per event from the window start (missing days count as 0
  # only when max_missing_event > 0 allowed them)
  ar$cum <- stats::ave(ifelse(is.na(ar$ar), 0, ar$ar), ar$event_id, FUN = cumsum)
  days <- seq(window[1], window[2])
  res <- lapply(days, function(d) {
    a <- ar$ar[ar$event_time == d]
    a <- a[!is.na(a)]
    cm <- ar$cum[ar$event_time == d]
    n <- length(a)
    m <- if (n) mean(a) else NA_real_
    s <- if (n > 1) stats::sd(a) else NA_real_
    se <- s / sqrt(n)
    cmm <- if (length(cm)) mean(cm) else NA_real_
    cse <- if (length(cm) > 1) stats::sd(cm) / sqrt(length(cm)) else NA_real_
    c(event_time = d, n = n, aar = m, sd = s, se = se, caar = cmm, caar_se = cse)
  })
  res <- as.data.frame(do.call(rbind, res))
  q <- stats::qt(1 - (1 - level) / 2, df = pmax(res$n - 1, 1))
  res$t <- res$aar / res$se
  res$p_value <- 2 * stats::pt(-abs(res$t), df = pmax(res$n - 1, 1))
  res$conf_low <- res$aar - q * res$se
  res$conf_high <- res$aar + q * res$se
  res$caar_low <- res$caar - q * res$caar_se
  res$caar_high <- res$caar + q * res$caar_se
  res$event_time <- as.integer(res$event_time)
  res$n <- as.integer(res$n)
  tibble::as_tibble(res[c("event_time", "n", "aar", "sd", "se", "t", "p_value",
                          "conf_low", "conf_high", "caar", "caar_se",
                          "caar_low", "caar_high")])
}

#' @rdname es_aggregate
#' @export
es_car <- function(fit, window = c(-1L, 1L)) {
  check_fit(fit)
  window <- check_sub_window(window, fit$spec)
  car_table(fit, window)
}

car_table <- function(fit, window) {
  ar <- fit$ar[fit$ar$window == "event" & fit$ar$event_time >= window[1] &
                 fit$ar$event_time <= window[2], , drop = FALSE]
  ids <- fit$params$event_id
  sp <- split(seq_len(nrow(ar)), ar$event_id)[ids]
  out <- lapply(seq_along(ids), function(j) {
    r <- ar[sp[[j]], , drop = FALSE]
    keep <- !is.na(r$ar)
    C <- fit$cov[[ids[j]]]
    tt <- as.character(r$event_time[keep])
    Csub <- C[tt, tt, drop = FALSE]
    s2 <- fit$params$sigma[j]^2
    v <- s2 * sum(Csub)
    car <- sum(r$ar[keep])
    if (!any(keep)) return(c(n_days = 0, car = NA_real_, var_car = NA_real_))
    c(n_days = sum(keep), car = car, var_car = v)
  })
  out <- as.data.frame(do.call(rbind, out))
  res <- data.frame(event_id = ids, firm = fit$params$firm,
                    window_start = window[1], window_end = window[2],
                    n_days = as.integer(out$n_days), car = out$car,
                    var_car = out$var_car, stringsAsFactors = FALSE)
  res$sd_car <- sqrt(res$var_car)
  res$scar <- res$car / res$sd_car
  res$df <- fit$params$df
  res$n_estimation <- fit$params$n_estimation
  res <- add_event_covariates(res, fit$events)
  tibble::as_tibble(res)
}

#' @rdname es_aggregate
#' @export
es_bhar <- function(fit, window = NULL, benchmark = c("model", "market"),
                    missing = c("benchmark", "drop")) {
  check_fit(fit)
  benchmark <- match_choice(benchmark, c("model", "market"), "benchmark")
  missing <- match_choice(missing, c("benchmark", "drop"), "missing")
  if (is.null(window)) {
    ew <- fit$spec$event_window
    window <- c(max(0L, ew[1]), ew[2])
  }
  window <- check_sub_window(window, fit$spec)
  ar <- fit$ar[fit$ar$window == "event" & fit$ar$event_time >= window[1] &
                 fit$ar$event_time <= window[2], , drop = FALSE]
  if (benchmark == "market") {
    if (!"market" %in% names(ar)) {
      es_abort("`benchmark = \"market\"` needs the market role.", type = "missing_role",
               fix = "Supply `market =` in es_data().")
    }
    ar$bench <- ar$market
  } else {
    ar$bench <- ar$expected
  }
  ids <- fit$params$event_id
  sp <- split(seq_len(nrow(ar)), ar$event_id)[ids]
  out <- lapply(sp, function(ix) {
    r <- ar[ix, , drop = FALSE]
    ret <- r$ret
    if (missing == "benchmark") ret[is.na(ret)] <- r$bench[is.na(ret)]
    keep <- !is.na(ret) & !is.na(r$bench)
    if (!any(keep)) {
      return(c(n_days = 0, bhr = NA_real_, benchmark_bhr = NA_real_, bhar = NA_real_))
    }
    bh <- prod(1 + ret[keep]) - 1
    bb <- prod(1 + r$bench[keep]) - 1
    c(n_days = sum(keep), bhr = bh, benchmark_bhr = bb, bhar = bh - bb)
  })
  out <- as.data.frame(do.call(rbind, out))
  res <- data.frame(event_id = ids, firm = fit$params$firm,
                    window_start = window[1], window_end = window[2],
                    n_days = as.integer(out$n_days), bhr = out$bhr,
                    benchmark_bhr = out$benchmark_bhr, bhar = out$bhar,
                    stringsAsFactors = FALSE)
  res <- add_event_covariates(res, fit$events)
  tibble::as_tibble(res)
}

add_event_covariates <- function(res, events) {
  extra <- setdiff(names(events), c(reserved_event_cols, "event_day"))
  if (!length(extra)) return(res)
  m <- match(res$event_id, events$event_id)
  for (e in extra) res[[e]] <- events[[e]][m]
  res
}

check_fit <- function(fit) {
  if (!inherits(fit, "es_fit")) {
    es_abort("`fit` must be an es_fit object.", type = "input",
             fix = "Create it with es_fit(es_data(...)).")
  }
  invisible(fit)
}

check_level <- function(level) {
  if (!is.numeric(level) || length(level) != 1 || level <= 0 || level >= 1) {
    es_abort("`level` must be a single number between 0 and 1.", type = "input",
             fix = "Use e.g. `level = 0.95`.")
  }
}

check_sub_window <- function(window, spec, arg = "window") {
  window <- check_window(window, arg)
  ew <- spec$event_window
  if (window[1] < ew[1] || window[2] > ew[2]) {
    es_abort(sprintf("`%s = %s` is not inside the event window %s.", arg,
                     window_label(window), window_label(ew)),
             type = "window",
             fix = sprintf("Choose a window within %s, or widen `event_window` in es_data() to c(%d, %d).",
                           window_label(ew), min(ew[1], window[1]), max(ew[2], window[2])))
  }
  window
}
