#' Plot event-study results
#'
#' ggplot2 plots of an [es_fit()] or [event_study()] result.
#'
#' * `type = "caar"` (default): CAAR by relative day with a pointwise
#'   confidence band from the cross-sectional standard deviation of
#'   cumulative ARs (see [es_aar()]).
#' * `type = "aar"`: AAR by relative day with confidence intervals.
#' * `type = "car_dist"`: histogram of event-level CARs over `car_window`,
#'   with the mean (solid) and zero (dashed).
#'
#' @param object An `es_fit` or `event_study` object.
#' @param type `"caar"`, `"aar"` or `"car_dist"`.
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
NULL

#' @rdname es_autoplot
#' @exportS3Method ggplot2::autoplot
autoplot.es_fit <- function(object, type = c("caar", "aar", "car_dist"),
                            window = NULL, level = 0.95, band = "pointwise",
                            car_window = c(-1L, 1L), ...) {
  type <- match_choice(type, c("caar", "aar", "car_dist"), "type")
  lab_model <- object$model$label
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
autoplot.event_study <- function(object, type = c("caar", "aar", "car_dist"),
                                 window = NULL, level = 0.95, band = "pointwise",
                                 car_window = object$window, ...) {
  autoplot.es_fit(object$fit, type = type, window = window, level = level, band = band,
                  car_window = car_window, ...)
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
