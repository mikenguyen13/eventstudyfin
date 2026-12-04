#' Compare models, tests and windows on the same events
#'
#' Runs every combination of expected-return model, test statistic and
#' window on one sample of events and stacks the results in one tidy table.
#' Reporting several models and tests is standard practice: a result that
#' holds under the market model but not under a factor model, or under
#' parametric but not rank tests, says something about the evidence
#' (Brown and Warner 1985; Kolari and Pynnonen 2010, 2011).
#'
#' **Same events.** Models differ in the data they need, so a model can drop
#' events another keeps (for example the Fama-French models need factor
#' data). With `common_events = TRUE` (default) every model is evaluated on
#' the events that all models could fit, so differences between rows come
#' from the method, not from the sample. The dropped events are listed in
#' `$events`.
#'
#' Turn the result into a publication table with [es_table()], or plot it
#' with `autoplot()`.
#'
#' @param x An `es_data` object (models are fitted here), an `es_fit`, or a
#'   named list of `es_fit` objects (then `models` is ignored).
#' @param models Character vector of model names (or a list of `es_model`
#'   objects). Default `"market"`.
#' @param test Test names (see [es_tests]). Default: [es_default_tests()]
#'   for the measure.
#' @param windows A list of windows `c(start, end)`. Default
#'   [es_windows()]: the standard set that fits inside the event window.
#' @param measure `"car"` (default) or `"bhar"`.
#' @param common_events Evaluate every model on the events that all models
#'   could fit? Default `TRUE`.
#' @param ... Passed to [es_test()] (`alternative`, `benchmark`,
#'   `winsorize`, `trim`).
#' @param quiet Suppress fitting messages. Default `TRUE`.
#'
#' @return An object of class `es_compare`: a list with `results` (tibble:
#'   `model`, then the columns of [es_test()]), `fits` (named list of
#'   `es_fit`), `events` (event table with the common-sample status) and
#'   `measure`. `tidy()` returns `results`; `print()` shows a compact wide
#'   table; `autoplot()` draws estimates with significance by window.
#'
#' @references
#' Brown, S. J., & Warner, J. B. (1985). Using daily stock returns: The case
#' of event studies. *Journal of Financial Economics*, 14(1), 3-31.
#'
#' Kolari, J. W., & Pynnonen, S. (2010). Event study testing with
#' cross-sectional correlation of abnormal returns. *Review of Financial
#' Studies*, 23(11), 3996-4025.
#'
#' Kolari, J. W., & Pynnonen, S. (2011). Nonparametric rank tests for event
#' studies. *Journal of Empirical Finance*, 18(5), 953-971.
#' @family reporting
#' @export
#' @examples
#' d <- es_data(sim_returns, sim_events, market = "mkt", rf = "rf",
#'              factors = c(smb = "smb", hml = "hml"))
#' cmp <- es_compare(d, models = c("market", "mean", "ff3"),
#'                   test = c("t", "bmp", "corrado"))
#' cmp
#' es_table(cmp)
es_compare <- function(x, models = "market", test = NULL, windows = NULL,
                       measure = c("car", "bhar"), common_events = TRUE, ...,
                       quiet = TRUE) {
  measure <- match_choice(measure, c("car", "bhar"), "measure")
  fits <- if (inherits(x, "es_data")) {
    if (!is.list(models)) models <- as.list(models)
    m <- lapply(models, resolve_model)
    stats::setNames(lapply(m, function(mm) es_fit(x, mm, quiet = quiet)),
                    vapply(m, `[[`, "", "name"))
  } else if (inherits(x, "es_fit")) {
    stats::setNames(list(x), x$model$name)
  } else {
    es_check(is.list(x) && length(x) && all(vapply(x, inherits, NA, "es_fit")) &&
               !is.null(names(x)) && all(nzchar(names(x))),
             "`x` must be an es_data, an es_fit or a named list of es_fit objects.",
             fix = "Use e.g. es_compare(es_data(...), models = c(\"market\", \"ff3\")).")
    x
  }
  es_check(!anyDuplicated(names(fits)), "Model names must be unique.",
           fix = "Name the list of fits, e.g. list(market = f1, market_long = f2).")
  ids <- Reduce(intersect, lapply(fits, function(f) f$params$event_id))
  if (common_events && length(fits) > 1) {
    es_check(length(ids) > 0, "No event was fitted by every model.", type = "no_events",
             fix = "Use `common_events = FALSE`, or check the factor data of the failing model.")
    fits <- lapply(fits, subset_fit, ids = ids)
  }
  spec <- fits[[1]]$spec
  windows <- windows %||% es_windows(spec$event_window, measure = measure)
  if (!is.list(windows)) windows <- list(windows)
  res <- do.call(rbind, Map(function(f, nm) {
    cbind(model = nm, es_test(f, test = test, window = windows, measure = measure, ...),
          stringsAsFactors = FALSE)
  }, fits, names(fits)))
  structure(list(results = tibble::as_tibble(res), fits = fits,
                 events = fits[[1]]$events, measure = measure,
                 common_events = common_events),
            class = "es_compare")
}

# Restrict a fit to the given event ids; other events are marked dropped.
subset_fit <- function(fit, ids) {
  keep <- fit$params$event_id %in% ids
  if (all(keep)) return(fit)
  drop <- fit$events$status == "ok" & !fit$events$event_id %in% ids
  fit$events$status[drop] <- "dropped"
  fit$events$reason[drop] <- "not fitted by every compared model"
  fit$params <- fit$params[keep, , drop = FALSE]
  fit$ar <- fit$ar[fit$ar$event_id %in% ids, , drop = FALSE]
  fit$cov <- fit$cov[fit$params$event_id]
  fit
}

#' Standard event windows
#'
#' The windows most often reported in short-horizon studies: the event day
#' and the day after (`(0,1)`), the three-day announcement window
#' (`(-1,1)`), and wider symmetric windows that pick up leakage and
#' post-event drift (`(-5,5)`, `(-10,10)`, `(-20,20)`), plus pre- and
#' post-event windows. MacKinlay (1997) reports `(-20,20)` around earnings
#' announcements; Brown and Warner (1985) show power falls as the window
#' widens, so the short windows are the primary tests and the wide ones
#' robustness checks.
#'
#' @param event_window The event window `c(start, end)` (or an `es_data`,
#'   `es_fit` object); windows outside it are dropped.
#' @param set `"short"` (default): `(-1,1)`, `(0,1)`, `(0,0)`, `(-5,5)`,
#'   `(-10,10)`, `(-20,20)`; `"pre_post"`: adds `(-20,-2)`, `(-10,-2)`,
#'   `(2,10)`, `(2,20)` for leakage and drift.
#' @param measure For `"bhar"`, only windows starting at or after day 0.
#' @return A named list of integer windows.
#' @references
#' MacKinlay, A. C. (1997). Event studies in economics and finance.
#' *Journal of Economic Literature*, 35(1), 13-39.
#' @family reporting
#' @export
#' @examples
#' es_windows(c(-10, 10))
#' es_windows(c(-20, 20), set = "pre_post")
es_windows <- function(event_window = c(-20L, 20L), set = c("short", "pre_post"),
                       measure = c("car", "bhar")) {
  set <- match_choice(set, c("short", "pre_post"), "set")
  measure <- match_choice(measure, c("car", "bhar"), "measure")
  if (inherits(event_window, c("es_data", "es_fit"))) event_window <- event_window$spec$event_window
  ew <- check_window(event_window, "event_window")
  w <- list(c(-1L, 1L), c(0L, 1L), c(0L, 0L), c(-5L, 5L), c(-10L, 10L), c(-20L, 20L))
  if (set == "pre_post") w <- c(w, list(c(-20L, -2L), c(-10L, -2L), c(2L, 10L), c(2L, 20L)))
  w <- Filter(function(v) v[1] >= ew[1] && v[2] <= ew[2] && (measure == "car" || v[1] >= 0), w)
  if (measure == "bhar" && !length(w)) w <- list(c(max(0L, ew[1]), ew[2]))
  stats::setNames(w, vapply(w, window_label, ""))
}

#' @export
print.es_compare <- function(x, ...) {
  r <- x$results
  cat(sprintf("<es_compare> %d model%s x %d test%s x %d window%s, %d events (%s)\n",
              length(x$fits), plural(length(x$fits)), length(unique(r$test)),
              plural(length(unique(r$test))), length(unique(r$window)),
              plural(length(unique(r$window))), nrow(x$fits[[1]]$params),
              if (x$common_events) "common sample" else "each model's own sample"))
  print(es_table(x, digits = 2), row.names = FALSE, right = FALSE)
  cat("  Long format: tidy(x); publication table: es_table(x, format = \"latex\")\n")
  invisible(x)
}

#' @rdname es_tidiers
#' @exportS3Method generics::tidy
tidy.es_compare <- function(x, conf.int = FALSE, conf.level = 0.95, ...) {
  tidy_tests(x$results, conf.int, conf.level)
}

#' @rdname es_autoplot
#' @exportS3Method ggplot2::autoplot
autoplot.es_compare <- function(object, ...) {
  first <- object$results$test[1]
  r <- object$results[object$results$test == first, , drop = FALSE]
  r$window <- factor(r$window, levels = unique(r$window))
  r$sig <- ifelse(r$p_value < 0.05, "p < 0.05", "p >= 0.05")
  lab <- if (object$measure == "bhar") "Mean BHAR" else "CAAR"
  ggplot2::ggplot(r, ggplot2::aes(x = .data$window, y = .data$estimate, colour = .data$model,
                                  shape = .data$sig)) +
    ggplot2::geom_hline(yintercept = 0, colour = "grey50") +
    ggplot2::geom_point(size = 2.6, position = ggplot2::position_dodge(width = 0.5)) +
    ggplot2::scale_shape_manual(values = c("p < 0.05" = 16, "p >= 0.05" = 1)) +
    ggplot2::labs(x = "Window", y = lab, colour = "Model",
                  shape = sprintf("Test `%s`", first),
                  title = sprintf("%s by model and window", lab))
}
