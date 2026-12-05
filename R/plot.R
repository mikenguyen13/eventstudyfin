#' Plot event-study results
#'
#' ggplot2 plots of an [es_fit()] or [event_study()] result, and of the
#' other result objects listed under Usage.
#'
#' * `type = "caar"` (default): CAAR by relative day with a pointwise
#'   confidence band from the cross-sectional standard deviation of
#'   cumulative ARs (see [es_aar()]).
#' * `type = "aar"`: AAR by relative day with confidence intervals.
#' * `type = "car_dist"`: histogram of event-level CARs over `car_window`,
#'   with the mean (solid) and zero (dashed).
#'
#' Per-event plots, one panel per event in `events`:
#'
#' * `type = "ar"`: abnormal returns with \eqn{t_{df}} intervals from the
#'   prediction-error variance \eqn{\sigma_i^2 C_{tt}}.
#' * `type = "car"`: cumulative AR from the start of `window` with intervals
#'   from \eqn{\sigma_i^2 \iota'C\iota} over the days cumulated (MacKinlay
#'   1997).
#' * `type = "residuals"`: estimation-window residuals over relative days,
#'   with \eqn{\pm 2\sigma_i}.
#' * `type = "qq"`: normal quantile plot of the standardised residuals.
#' * `type = "acf"`: residual autocorrelations up to lag 20 with the
#'   \eqn{\pm z/\sqrt n} band.
#'
#' For an `es_data` object, `autoplot()` draws each firm's cumulative
#' (`type = "cumulative"`, compounded) or daily (`type = "returns"`)
#' returns, with dotted lines at its event dates.
#'
#' @param object A result object: an `es_fit`, `event_study`, `es_data` or
#'   any other class with a method listed under Usage.
#' @param type For fits: `"caar"`, `"aar"`, `"car_dist"`, `"ar"`, `"car"`,
#'   `"residuals"`, `"qq"` or `"acf"`. For `es_data`: `"cumulative"` or
#'   `"returns"`.
#' @param events Event ids for the per-event plots. Default: the first six.
#' @param firms For `es_data`: firms to plot. Default: the first six.
#' @param window Relative days to show (default: the whole event window).
#' @param level Confidence level for bands.
#' @param band `"pointwise"` or `"uniform"` (sup-t) bands; see [es_aar()]. Pass
#'   `seed`, `n_boot` through `...`.
#' @param car_window Window for `type = "car_dist"`. For an `event_study`
#'   the default is its test window.
#' @param x For `plot()`: the object to plot.
#' @param ... Passed from `plot()` to `autoplot()`.
#' @return A ggplot object (`autoplot`), or the object invisibly (`plot`).
#' @name es_autoplot
#' @examples
#' fit <- es_fit(es_data(sim_returns, sim_events, market = "mkt"))
#' autoplot(fit)
#' autoplot(fit, type = "aar")
#' autoplot(fit, type = "car_dist", car_window = c(-1, 1))
#' autoplot(fit, type = "car", events = fit$params$event_id[1:4])
#' autoplot(fit, type = "qq", events = fit$params$event_id[1:4])
#' autoplot(es_data(sim_returns, sim_events, market = "mkt"), firms = c("F001", "F002"))
#' @references
#' MacKinlay, A. C. (1997). Event studies in economics and finance.
#' *Journal of Economic Literature*, 35(1), 13-39.
NULL

fit_plot_types <- c("caar", "aar", "car_dist", "ar", "car", "residuals", "qq", "acf")

#' @rdname es_autoplot
#' @exportS3Method ggplot2::autoplot
autoplot.es_fit <- function(object, type = c("caar", "aar", "car_dist", "ar", "car", "residuals", "qq", "acf"),
                            window = NULL, level = 0.95, band = "pointwise",
                            car_window = c(-1L, 1L), events = NULL, ...) {
  type <- match_choice(type, fit_plot_types, "type")
  lab_model <- object$model$label
  if (type %in% c("ar", "car", "residuals", "qq", "acf")) {
    return(plot_events(object, type, window, level, events))
  }
  if (type == "car_dist") {
    car <- es_car(object, window = car_window)
    m <- mean(car$car)
    return(
      ggplot2::ggplot(car, ggplot2::aes(x = .data$car)) +
        ggplot2::geom_histogram(bins = 30, fill = "#4C72B0", colour = "white",
                                alpha = 0.85) +
        ggplot2::geom_vline(xintercept = 0, linetype = "dashed", colour = "grey40") +
        ggplot2::geom_vline(xintercept = m, colour = "#C44E52", linewidth = 0.9) +
        ggplot2::labs(x = sprintf("CAR%s", window_label(car_window)), y = "Events",
                      title = "Distribution of cumulative abnormal returns",
                      subtitle = sprintf("%s; N = %d, mean = %.4f, median = %.4f",
                                         lab_model, nrow(car), m, stats::median(car$car)))
    )
  }
  a <- es_aar(object, window = window, level = level, band = band, ...)
  base <- ggplot2::ggplot(a, ggplot2::aes(x = .data$event_time)) +
    ggplot2::geom_hline(yintercept = 0, colour = "grey50") +
    ggplot2::geom_vline(xintercept = 0, linetype = "dotted", colour = "grey40")
  if (type == "caar") {
    base +
      ggplot2::geom_ribbon(ggplot2::aes(ymin = .data$caar_low, ymax = .data$caar_high),
                           fill = "#4C72B0", alpha = 0.2) +
      ggplot2::geom_line(ggplot2::aes(y = .data$caar), colour = "#4C72B0", linewidth = 0.9) +
      ggplot2::geom_point(ggplot2::aes(y = .data$caar), colour = "#4C72B0", size = 1.3) +
      ggplot2::labs(x = "Trading days relative to event", y = "CAAR",
                    title = "Cumulative average abnormal return",
                    subtitle = sprintf("%s; N = %d; %g%% %s confidence band",
                                       lab_model, max(a$n), 100 * level, band))
  } else {
    base +
      ggplot2::geom_col(ggplot2::aes(y = .data$aar), fill = "#4C72B0", alpha = 0.8) +
      ggplot2::geom_errorbar(ggplot2::aes(ymin = .data$conf_low, ymax = .data$conf_high),
                             width = 0.3, colour = "grey30") +
      ggplot2::labs(x = "Trading days relative to event", y = "AAR",
                    title = "Average abnormal return",
                    subtitle = sprintf("%s; N = %d; %g%% confidence intervals",
                                       lab_model, max(a$n), 100 * level))
  }
}

#' @rdname es_autoplot
#' @exportS3Method ggplot2::autoplot
autoplot.event_study <- function(object, type = c("caar", "aar", "car_dist", "ar", "car", "residuals", "qq", "acf"),
                                 window = NULL, level = 0.95, band = "pointwise",
                                 car_window = object$window, events = NULL, ...) {
  autoplot.es_fit(object$fit, type = type, window = window, level = level, band = band,
                  car_window = car_window, events = events, ...)
}

# Per-event panels: ARs, CARs and estimation-residual diagnostics.
plot_events <- function(fit, type, window, level, events) {
  check_level(level)
  ids <- events %||% utils::head(fit$params$event_id, 6)
  bad <- setdiff(ids, fit$params$event_id)
  es_check(!length(bad), sprintf("Unknown event id%s: %s.", plural(length(bad)), fmt_vec(bad)),
           fix = "Use ids from fit$params$event_id.")
  j <- match(ids, fit$params$event_id)
  df <- stats::setNames(fit$params$df[j], ids)
  sigma <- stats::setNames(fit$params$sigma[j], ids)
  facet <- ggplot2::facet_wrap(ggplot2::vars(.data$event_id), scales = "free_y")
  zero <- ggplot2::geom_hline(yintercept = 0, colour = "grey50")
  day <- "Trading days relative to event"
  if (type %in% c("ar", "car")) {
    w <- if (is.null(window)) fit$spec$event_window else check_sub_window(window, fit$spec)
    a <- event_rows(fit, w)
    a <- a[a$event_id %in% ids & !is.na(a$ar), , drop = FALSE]
    a <- a[order(a$event_id, a$event_time), , drop = FALSE]
    if (type == "car") {
      a$ar <- stats::ave(a$ar, a$event_id, FUN = cumsum)
      a$var_ar <- unlist(lapply(split(a, factor(a$event_id, levels = unique(a$event_id))), function(d) {
        C <- fit$cov[[d$event_id[1]]]
        t <- as.character(d$event_time)
        sigma[[d$event_id[1]]]^2 * vapply(seq_along(t), function(k) sum(C[t[1:k], t[1:k]]), 0)
      }))
    }
    q <- stats::qt(1 - (1 - level) / 2, df[a$event_id])
    a$low <- a$ar - q * sqrt(a$var_ar)
    a$high <- a$ar + q * sqrt(a$var_ar)
    lab <- if (type == "ar") "AR" else "CAR"
    return(ggplot2::ggplot(a, ggplot2::aes(x = .data$event_time)) + zero +
             ggplot2::geom_vline(xintercept = 0, linetype = "dotted", colour = "grey40") +
             ggplot2::geom_ribbon(ggplot2::aes(ymin = .data$low, ymax = .data$high),
                                  fill = "#4C72B0", alpha = 0.2) +
             ggplot2::geom_line(ggplot2::aes(y = .data$ar), colour = "#4C72B0") +
             ggplot2::geom_point(ggplot2::aes(y = .data$ar), colour = "#4C72B0", size = 1) +
             facet + ggplot2::labs(x = day, y = lab,
                                   title = if (type == "ar") "Abnormal returns by event" else
                                     "Cumulative abnormal returns by event",
                                   subtitle = sprintf("%s; %g%% prediction-error intervals",
                                                      fit$model$label, 100 * level)))
  }
  e <- fit$ar[fit$ar$window == "estimation" & fit$ar$event_id %in% ids & !is.na(fit$ar$ar), ,
              drop = FALSE]
  e <- e[order(e$event_id, e$event_time), , drop = FALSE]
  if (type == "residuals") {
    e$bound <- 2 * sigma[e$event_id]
    return(ggplot2::ggplot(e, ggplot2::aes(x = .data$event_time, y = .data$ar)) + zero +
             ggplot2::geom_line(colour = "grey35", linewidth = 0.3) +
             ggplot2::geom_line(ggplot2::aes(y = .data$bound), linetype = "dashed", colour = "#C44E52") +
             ggplot2::geom_line(ggplot2::aes(y = -.data$bound), linetype = "dashed", colour = "#C44E52") +
             facet + ggplot2::labs(x = day, y = "Residual", title = "Estimation-window residuals",
                                   subtitle = sprintf("%s; dashed: +/- 2 sigma", fit$model$label)))
  }
  if (type == "qq") {
    e$z <- e$ar / sigma[e$event_id]
    return(ggplot2::ggplot(e, ggplot2::aes(sample = .data$z)) +
             ggplot2::geom_abline(slope = 1, intercept = 0, colour = "grey50") +
             ggplot2::stat_qq(size = 0.8, colour = "#4C72B0") +
             ggplot2::facet_wrap(ggplot2::vars(.data$event_id)) +
             ggplot2::labs(x = "Normal quantile", y = "Standardised residual",
                           title = "Normal Q-Q plot of estimation-window residuals"))
  }
  ac <- do.call(rbind, lapply(split(e$ar, factor(e$event_id, levels = ids)), function(x) {
    r <- stats::acf(x, lag.max = min(20L, length(x) - 1L), plot = FALSE)$acf[-1]
    data.frame(lag = seq_along(r), acf = r, bound = stats::qnorm(1 - (1 - level) / 2) / sqrt(length(x)))
  }))
  ac$event_id <- rep(ids, vapply(split(e$ar, factor(e$event_id, levels = ids)),
                                 function(x) min(20L, length(x) - 1L), 1L))
  ggplot2::ggplot(ac, ggplot2::aes(x = .data$lag, y = .data$acf)) + zero +
    ggplot2::geom_col(fill = "#4C72B0", width = 0.6) +
    ggplot2::geom_line(ggplot2::aes(y = .data$bound), linetype = "dashed", colour = "#C44E52") +
    ggplot2::geom_line(ggplot2::aes(y = -.data$bound), linetype = "dashed", colour = "#C44E52") +
    ggplot2::facet_wrap(ggplot2::vars(.data$event_id)) +
    ggplot2::labs(x = "Lag", y = "Autocorrelation", title = "Residual autocorrelation",
                  subtitle = sprintf("dashed: %g%% band under no autocorrelation", 100 * level))
}

#' @rdname es_autoplot
#' @exportS3Method ggplot2::autoplot
autoplot.es_data <- function(object, type = c("cumulative", "returns"), firms = NULL, ...) {
  type <- match_choice(type, c("cumulative", "returns"), "type")
  r <- object$returns
  es_check(!is.null(r) && all(c("firm", "date", "ret") %in% names(r)),
           "This es_data object has no calendar returns to plot.",
           fix = "Build it from a calendar-layout `returns` table.")
  firms <- firms %||% utils::head(unique(r$firm), 6)
  r <- r[r$firm %in% firms & !is.na(r$ret), , drop = FALSE]
  es_check(nrow(r) > 0, "None of `firms` has returns.", fix = "Use firm ids from the returns table.")
  r <- r[order(r$firm, r$date), , drop = FALSE]
  if (type == "cumulative") {
    simple <- if (identical(object$spec$return_type, "log")) expm1(r$ret) else r$ret
    r$ret <- stats::ave(simple, r$firm, FUN = function(x) cumprod(1 + x) - 1)
  }
  ev <- object$events[object$events$firm %in% firms, , drop = FALSE]
  ggplot2::ggplot(r, ggplot2::aes(x = .data$date, y = .data$ret)) +
    ggplot2::geom_hline(yintercept = 0, colour = "grey50") +
    ggplot2::geom_line(colour = "#4C72B0", linewidth = 0.4) +
    ggplot2::geom_vline(data = ev, ggplot2::aes(xintercept = .data$trading_date),
                        linetype = "dotted", colour = "#C44E52") +
    ggplot2::facet_wrap(ggplot2::vars(.data$firm), scales = "free") +
    ggplot2::labs(x = NULL, y = if (type == "cumulative") "Cumulative return" else "Return",
                  title = if (type == "cumulative") "Cumulative returns" else "Daily returns",
                  subtitle = "Dotted lines: event dates")
}

#' @rdname es_autoplot
#' @export
plot.es_fit <- function(x, ...) {
  print(autoplot(x, ...))
  invisible(x)
}

#' @rdname es_autoplot
#' @export
plot.event_study <- function(x, ...) {
  print(autoplot(x, ...))
  invisible(x)
}
