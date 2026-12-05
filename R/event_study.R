#' Run a complete finance event study in one call
#'
#' `event_study()` is a convenience front door that runs
#' [es_data()] -> [es_fit()] -> [es_test()] and bundles the results. It
#' takes exactly the same arguments as those functions, so moving from the
#' one-liner to the step-by-step pipeline never requires renaming anything.
#'
#' **Why a pipeline plus a front door?** Each step returns an inspectable
#' object (which events were dropped and why, the fitted parameters, the
#' abnormal returns), and each step can be swapped: re-fit the same data with
#' another model, or re-test the same fit with other windows, without
#' rebuilding anything. The front door is for the common case.
#'
#' @inheritParams es_data
#' @inheritParams es_test
#' @param model Expected-return model (name or `es_model`). Default
#'   `"market"`.
#' @param ... Further arguments passed to [es_data()] (e.g. `market`, `rf`,
#'   `factors`, `estimation_window`, `event_window`, `min_estimation`).
#'
#' @return An object of class `event_study`: a list with `data` (`es_data`),
#'   `fit` (`es_fit`), `tests` (tibble from [es_test()]), `aar` (tibble from
#'   [es_aar()]), `car` (tibble from [es_car()] for the first window),
#'   `bhar` (tibble from [es_bhar()] when `measure = "bhar"`, else `NULL`),
#'   `measure` and `window`.
#' @family pipeline
#' @export
#' @examples
#' es <- event_study(sim_returns, sim_events, market = "mkt",
#'                   model = "market", window = c(-1, 1))
#' es
#' summary(es)
#' tidy(es)
#' autoplot(es)
event_study <- function(returns, events = NULL, ..., model = "market",
                        test = NULL, window = NULL,
                        alternative = c("two.sided", "greater", "less"),
                        measure = c("car", "bhar"), benchmark = c("model", "market"),
                        quiet = FALSE) {
  measure <- match_choice(measure, c("car", "bhar"), "measure")
  benchmark <- match_choice(benchmark, c("model", "market"), "benchmark")
  d <- es_data(returns, events, ..., quiet = quiet)
  f <- es_fit(d, model = model, quiet = quiet)
  if (is.null(window)) window <- default_window(f$spec, measure)
  tt <- es_test(f, test = test, window = window, alternative = alternative,
                measure = measure, benchmark = benchmark)
  w1 <- resolve_windows(window, f$spec)[[1]]
  # with "daily"/"cumulative", report the CAR over the whole event window
  if (is.character(window)) w1 <- f$spec$event_window
  out <- list(data = d, fit = f, tests = tt, aar = es_aar(f),
              car = es_car(f, window = w1), window = w1, measure = measure,
              bhar = if (measure == "bhar") es_bhar(f, window = w1, benchmark = benchmark))
  class(out) <- "event_study"
  out
}

#' @export
print.event_study <- function(x, ...) {
  f <- x$fit
  cat(sprintf("<event_study> %d events, %s\n", nrow(f$params), f$model$label))
  cat(sprintf("  Estimation %s, event window %s\n",
              window_label(f$spec$estimation_window), window_label(f$spec$event_window)))
  if (identical(x$measure, "bhar")) {
    v <- x$bhar$bhar[!is.na(x$bhar$bhar)]
    lab <- c("Mean BHAR", "BHAR")
  } else {
    v <- x$car$car[!is.na(x$car$car)]
    lab <- c("CAAR", "CAR")
  }
  cat(sprintf("  %s%s = %.4f (%.2f%%), median %s = %.4f, %.0f%% positive\n",
              lab[1], window_label(x$window), mean(v), 100 * mean(v), lab[2],
              stats::median(v), 100 * mean(v > 0)))
  tt <- x$tests
  cat("\n")
  show <- data.frame(test = tt$test, window = tt$window,
                     statistic = sprintf("%.3f", tt$statistic),
                     p_value = format.pval(tt$p_value, digits = 3, eps = 1e-4),
                     sig = tt$stars)
  print(show, row.names = FALSE, right = FALSE)
  nd <- sum(x$fit$events$status == "dropped")
  if (nd) cat(sprintf("\n  %d events dropped; see `x$fit$events`.\n", nd))
  invisible(x)
}
