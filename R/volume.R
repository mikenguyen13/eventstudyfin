#' Abnormal trading volume
#'
#' Runs the event-study pipeline on trading volume instead of returns.
#' Volume is measured as log turnover,
#' \eqn{v_{it} = \log(TO_{it} + c)}, where \eqn{TO} is share turnover (shares
#' traded over shares outstanding) and the small constant \eqn{c} (default
#' 0.000255) keeps zero-volume days finite. The log makes daily volume
#' close to normal, so standard event-study tests are well specified
#' (Ajinkya and Jain 1989; Campbell and Wasley 1996).
#'
#' Expected (normal) volume comes from the estimation window, as for
#' returns:
#' * `model = "mean"`: mean-adjusted, \eqn{AV_{it} = v_{it} - \bar v_i};
#' * `model = "market"`: market model in volume,
#'   \eqn{v_{it} = \alpha_i + \beta_i v_{mt} + \varepsilon_{it}}, where
#'   \eqn{v_{mt}} is the equal-weighted average across all firms in the data
#'   on date \eqn{t} of log turnover in deviation from each firm's mean, or
#'   the log of a series you supply as `market_volume`. It needs calendar
#'   dates: in the event-time layout every event shares relative day 0, so
#'   an index built from the events would absorb the event effect.
#'
#' The result is an ordinary `es_fit`, so [es_aar()], [es_car()],
#' [es_test()], [es_compare()], [es_table()] and `autoplot()` all work: the
#' "abnormal returns" are abnormal log turnover and the "CAR" is cumulative
#' abnormal log volume. Buy-and-hold measures do not apply.
#'
#' @param x An `es_data` object built with `volume =` (turnover column).
#' @param model `"mean"` (default) or `"market"`.
#' @param constant Constant \eqn{c} added before taking logs.
#' @param market_volume Optional numeric vector of market turnover, one
#'   value per date of `x$market`; `NULL` (default) uses the
#'   cross-sectional average of demeaned log turnover.
#' @param quiet Suppress the message about dropped events.
#'
#' @return An `es_fit` for abnormal log turnover, with `spec$outcome =
#'   "volume"`.
#'
#' @references
#' Ajinkya, B. B., & Jain, P. C. (1989). The behavior of daily stock market
#' trading volume. *Journal of Accounting and Economics*, 11(4), 331-359.
#'
#' Campbell, C. J., & Wasley, C. E. (1996). Measuring abnormal daily trading
#' volume for samples of NYSE/ASE and NASDAQ securities using parametric
#' and nonparametric test statistics. *Review of Quantitative Finance and
#' Accounting*, 6(3), 309-326.
#'
#' Landsman, W. R., & Maydew, E. L. (2002). Has the information content of
#' quarterly earnings announcements declined in the past three decades?
#' *Journal of Accounting Research*, 40(3), 797-808.
#' @family analyses
#' @export
#' @examples
#' sim <- es_simulate(n_events = 30, abnormal = 0.02, volume = TRUE,
#'                    abnormal_volume = 0.8, seed = 1)
#' d <- es_data(sim$returns, sim$events, market = "mkt", volume = "turnover")
#' av <- es_volume(d, model = "market")
#' es_test(av, test = c("t", "bmp", "corrado"), window = list(c(0, 0), c(-1, 1)))
es_volume <- function(x, model = c("mean", "market"), constant = 0.000255,
                      market_volume = NULL, quiet = FALSE) {
  es_check(inherits(x, "es_data"), "`x` must be an es_data object.",
           fix = "Create it with es_data(..., volume = \"<turnover column>\").")
  es_check("volume" %in% names(x$panel), "`x` has no volume data.",
           type = "missing_column", fix = "Rebuild it with es_data(..., volume = \"<turnover column>\").")
  model <- match_choice(model, c("mean", "market"), "model")
  es_check(is.numeric(constant) && length(constant) == 1 && constant > 0,
           "`constant` must be a positive number.", fix = "Use the default 0.000255.")
  lv <- function(v) log(v + constant)
  p <- x$panel
  p$ret <- lv(p$volume)
  if (model == "market") {
    # Every event sits on relative day 0, so an index averaged over events
    # in event time would contain, and remove, the event effect itself.
    es_check(identical(x$spec$layout, "calendar"),
             "The volume market model needs calendar dates.", type = "model",
             fix = "Use model = \"mean\", or build `x` with dates and an `events` table.")
    p$market <- if (!is.null(market_volume)) {
      es_check(length(market_volume) == nrow(x$market),
               "`market_volume` must be one value per date of `x$market`.")
      lv(market_volume)[match(p$date, x$market$date)]
    } else {
      # Demeaned by firm so the index does not jump as firms with different
      # normal volume enter or leave the data, which would correlate
      # abnormal volume across events close in time.
      r <- x$returns
      v <- lv(r$volume)
      v <- v - stats::ave(v, r$firm, FUN = function(z) mean(z, na.rm = TRUE))
      mv <- tapply(v, as.numeric(r$date), mean, na.rm = TRUE)
      unname(mv[as.character(as.numeric(p$date))])
    }
  }
  x$panel <- p
  x$spec$outcome <- "volume"
  f <- es_fit(x, model = model, quiet = quiet)
  f$model$label <- paste(f$model$label, "(log turnover)")
  f
}

#' Abnormal volatility and event-induced variance
#'
#' Measures whether the event raised the variance of returns, the
#' "information content" test of Beaver (1968), and quantifies the
#' event-induced variance that the BMP test (Boehmer, Musumeci and Poulsen
#' 1991) adjusts for.
#'
#' * **Daily (Beaver U).** \eqn{U_{it} = SAR_{it}^2}, the squared
#'   standardised abnormal return. Under no volatility effect \eqn{SAR_{it}}
#'   is \eqn{t_{df_i}}, so \eqn{E[U_{it}] = df_i/(df_i-2)}; the column
#'   `abnormal_u` is the mean excess over that, tested with a
#'   cross-sectional t. `cs_var_sar` is the cross-sectional variance of
#'   SARs on the day, the variance ratio BMP divide by (1 under the null).
#' * **Per event.** The variance ratio
#'   \eqn{VR_i = s^2_{i,window}/\hat\sigma_i^2} of event-window ARs to the
#'   estimation-window residual variance, with an F test on
#'   \eqn{(L_i-1, df_i)} degrees of freedom.
#' * **Window summary.** Mean and median \eqn{VR_i}, the share of events
#'   with a significant increase at 5%, the mean \eqn{U} over the window
#'   with its t test, and the cross-sectional variance of SCARs (the BMP
#'   variance ratio for the window).
#'
#' A single day's \eqn{U} is a squared, right-skewed quantity, so its t test
#' over-rejects in small samples (about 9% at the 5% level with 40 events
#' and no effect in simulations). Averaging over a window first makes it
#' close to normal; prefer the window summary.
#'
#' **Against a GARCH benchmark.** Fit with `model = "garch"` (or
#' `"gjr_garch"`, `"egarch"`, `"dcc"`) and the SARs are scaled by the
#' forecast conditional variance \eqn{h_{t|T}} rather than a constant
#' \eqn{\hat\sigma_i^2}, so \eqn{U_{it}} measures volatility above what
#' volatility clustering already predicts (Savickas 2003). This is the
#' abnormal volatility measure that eventstudytools.com calls AVyC.
#'
#' @param fit An `es_fit` (from returns, or from [es_volume()]).
#' @param window Window for the per-event and summary statistics; default
#'   `c(-1, 1)` (clipped to the event window).
#'
#' @return An object of class `es_volatility` with `daily` (tibble per
#'   relative day: `event_time`, `n`, `mean_u`, `expected_u`,
#'   `abnormal_u`, `statistic`, `p_value`, `cs_var_sar`), `events` (per
#'   event: `event_id`, `firm`, `n_days`, `var_ratio`, `p_value`) and
#'   `summary` (one row). `tidy()` returns `daily`; `autoplot()` plots the
#'   mean U by day.
#'
#' @references
#' Beaver, W. H. (1968). The information content of annual earnings
#' announcements. *Journal of Accounting Research*, 6, 67-92.
#'
#' Boehmer, E., Musumeci, J., & Poulsen, A. B. (1991). Event-study
#' methodology under conditions of event-induced variance. *Journal of
#' Financial Economics*, 30(2), 253-272.
#'
#' Landsman, W. R., & Maydew, E. L. (2002). Has the information content of
#' quarterly earnings announcements declined in the past three decades?
#' *Journal of Accounting Research*, 40(3), 797-808.
#'
#' Savickas, R. (2003). Event-induced volatility and tests for abnormal
#' performance. *Journal of Financial Research*, 26(2), 165-178.
#' @family analyses
#' @export
#' @examples
#' sim <- es_simulate(n_events = 40, event_variance = 3,
#'                    abnormal_window = c(0, 1), seed = 2)
#' fit <- es_fit(es_data(sim$returns, sim$events, market = "mkt"))
#' vol <- es_volatility(fit, window = c(0, 1))
#' vol
es_volatility <- function(fit, window = NULL) {
  check_fit(fit)
  window <- check_sub_window(window %||% default_window(fit$spec, "car"), fit$spec)
  ar <- fit$ar[fit$ar$window == "event" & !is.na(fit$ar$sar), , drop = FALSE]
  df <- fit$params$df[match(ar$event_id, fit$params$event_id)]
  ar$u <- ar$sar^2
  ar$e <- df / (df - 2)
  daily <- do.call(rbind, lapply(split(ar, ar$event_time), function(a) {
    n <- nrow(a)
    d <- a$u - a$e
    stat <- mean(d) / (stats::sd(d) / sqrt(n))
    data.frame(event_time = a$event_time[1], n = n, mean_u = mean(a$u), expected_u = mean(a$e),
               abnormal_u = mean(d), statistic = stat, p_value = 2 * stats::pt(-abs(stat), n - 1),
               cs_var_sar = stats::var(a$sar))
  }))
  inw <- ar[ar$event_time >= window[1] & ar$event_time <= window[2], , drop = FALSE]
  ev <- do.call(rbind, lapply(split(inw, factor(inw$event_id, levels = fit$params$event_id)), function(a) {
    j <- match(a$event_id[1], fit$params$event_id)
    L <- nrow(a)
    vr <- if (L > 1) stats::var(a$ar) / fit$params$sigma[j]^2 else NA_real_
    data.frame(event_id = a$event_id[1], firm = a$firm[1], n_days = L, var_ratio = vr,
               p_value = if (L > 1) stats::pf(vr, L - 1, fit$params$df[j], lower.tail = FALSE) else NA_real_,
               stringsAsFactors = FALSE)
  }))
  ev <- ev[!is.na(ev$event_id), , drop = FALSE]
  u <- stats::aggregate(cbind(u = inw$u - inw$e) ~ event_id, data = inw, FUN = mean)$u
  car <- car_table(fit, window)
  tu <- mean(u) / (stats::sd(u) / sqrt(length(u)))
  summ <- tibble::tibble(window = window_label(window), n = length(u),
                         mean_var_ratio = mean(ev$var_ratio, na.rm = TRUE),
                         median_var_ratio = stats::median(ev$var_ratio, na.rm = TRUE),
                         share_significant = mean(ev$p_value < 0.05, na.rm = TRUE),
                         abnormal_u = mean(u), statistic = tu,
                         p_value = 2 * stats::pt(-abs(tu), length(u) - 1),
                         cs_var_scar = stats::var(car$scar, na.rm = TRUE))
  rownames(daily) <- rownames(ev) <- NULL
  structure(list(daily = tibble::as_tibble(daily), events = tibble::as_tibble(ev),
                 summary = summ, window = window, model = fit$model$label),
            class = "es_volatility")
}

#' @export
print.es_volatility <- function(x, ...) {
  s <- x$summary
  cat(sprintf("<es_volatility> %s, window %s, %d events\n", x$model, s$window, s$n))
  cat(sprintf("  Variance ratio (event / estimation): mean %.2f, median %.2f; %.0f%% of events significant at 5%%\n",
              s$mean_var_ratio, s$median_var_ratio, 100 * s$share_significant))
  cat(sprintf("  Abnormal Beaver U over the window: %.3f (t = %.2f, p = %s)\n", s$abnormal_u,
              s$statistic, format_p(s$p_value)))
  cat(sprintf("  Cross-sectional variance of SCAR (BMP variance ratio): %.2f\n", s$cs_var_scar))
  invisible(x)
}

#' @rdname es_tidiers
#' @exportS3Method generics::tidy
tidy.es_volatility <- function(x, ...) as_broom(x$daily)

#' @rdname es_autoplot
#' @exportS3Method ggplot2::autoplot
autoplot.es_volatility <- function(object, ...) {
  d <- object$daily
  q <- stats::qt(0.975, pmax(d$n - 1, 1))
  se <- d$abnormal_u / d$statistic
  d$low <- d$mean_u - q * se
  d$high <- d$mean_u + q * se
  ggplot2::ggplot(d, ggplot2::aes(x = .data$event_time, y = .data$mean_u)) +
    ggplot2::geom_hline(ggplot2::aes(yintercept = mean(.data$expected_u)), linetype = "dashed",
                        colour = "grey40") +
    ggplot2::geom_vline(xintercept = 0, linetype = "dotted", colour = "grey40") +
    ggplot2::geom_ribbon(ggplot2::aes(ymin = .data$low, ymax = .data$high), fill = "#4C72B0", alpha = 0.2) +
    ggplot2::geom_line(colour = "#4C72B0") +
    ggplot2::geom_point(colour = "#4C72B0") +
    ggplot2::labs(x = "Trading day relative to event", y = "Mean squared SAR (Beaver U)",
                  title = "Abnormal volatility around the event",
                  subtitle = "Dashed line: expected value with no volatility effect")
}
