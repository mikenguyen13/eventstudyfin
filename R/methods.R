#' @importFrom generics tidy glance augment
#' @export
generics::tidy

#' @export
generics::glance

#' @export
generics::augment

#' @importFrom ggplot2 autoplot
#' @export
ggplot2::autoplot

#' Tidy and glance methods
#'
#' `tidy()` returns the main table of an object as a tibble; `glance()`
#' returns a one-row summary. Both follow the broom conventions, so
#' `modelsummary::modelsummary()`, `texreg` and `gtsummary` read them
#' directly, and `causalverse::journal_table()` sets them in a journal's
#' style. texreg skips the text columns of `glance()` (such as `model`) and
#' warns that it did.
#'
#' Coefficient-like tables use broom's column names (`term`, `estimate`,
#' `std.error`, `statistic`, `p.value`, and `conf.low`/`conf.high` with
#' `conf.int = TRUE`); the underlying `es_*()` tables keep snake_case
#' (`p_value`). Intervals a method computes itself (bootstrap percentiles,
#' cluster-t) are kept; otherwise `conf.int = TRUE` adds Wald intervals from
#' `estimate`, `std.error` and `df`. For test tables `term` is
#' `"<test> <window>"` and `std.error` is the standard error implied by the
#' statistic, `|estimate / statistic|` (for rank and sign tests only a scale).
#'
#' * `tidy(<es_fit>, what = "aar")` (default) AAR by relative day as terms
#'   `AAR[k]`, with the CAAR alongside; `what = "car"` per-event CARs over
#'   `window`; `"ar"` abnormal returns; `"params"` per-event model
#'   parameters; `"events"` the event table with status and drop reasons.
#'   `"weights"` gives the control-firm weights of [es_model_control()] and
#'   [es_model_did()] fitted with `weights = "kernel"` or `"ebal"`.
#' * `tidy(<event_study>)` the test results.
#' * `tidy(<es_data>)` the event table with status and drop reasons.
#' * `glance()` one row with `nobs` and, for regressions, `r.squared`,
#'   `adj.r.squared`, `sigma` and `df.residual`.
#'
#' @param x An eventstudyfin result object.
#' @param what Which table (for `es_fit`, `es_att`).
#' @param window Window for `what = "car"`.
#' @param conf.int Add `conf.low`/`conf.high` where the table has none.
#' @param conf.level Confidence level for `conf.int`.
#' @param ... Unused.
#' @return A tibble.
#' @name es_tidiers
#' @examples
#' es <- event_study(sim_returns, sim_events, market = "mkt")
#' tidy(es)
#' glance(es)
#' tidy(es$fit, what = "car", window = c(0, 1))
NULL

#' @rdname es_tidiers
#' @exportS3Method generics::tidy
tidy.es_fit <- function(x, what = c("aar", "car", "ar", "params", "events", "weights"),
                        window = c(-1L, 1L), conf.int = FALSE, conf.level = 0.95, ...) {
  what <- match_choice(what, c("aar", "car", "ar", "params", "events", "weights"), "what")
  es_check(what != "weights" || !is.null(x$weights), "This fit stores no control-firm weights.",
    fix = "Fit es_model_control() or es_model_did() with `weights = \"kernel\"` or `\"ebal\"`."
  )
  switch(what,
    aar = {
      a <- es_aar(x)
      as_broom(
        tibble::tibble(
          term = sprintf("AAR[%d]", a$event_time), event_time = a$event_time,
          estimate = a$aar, std.error = a$se, statistic = a$t,
          df = pmax(a$n - 1, 1), p.value = a$p_value, n = a$n,
          caar = a$caar, caar_se = a$caar_se
        ),
        conf.int, conf.level
      )
    },
    car = es_car(x, window = window),
    ar = es_ar(x),
    params = x$params,
    events = x$events,
    weights = x$weights
  )
}

#' @rdname es_tidiers
#' @exportS3Method generics::glance
glance.es_fit <- function(x, ...) {
  a <- es_aar(x)
  g <- tibble::tibble(
    nobs = nrow(x$params),
    model = x$model$name,
    n_events = nrow(x$params),
    n_dropped = sum(x$events$status == "dropped"),
    n_firms = length(unique(x$params$firm)),
    estimation_window = window_label(x$spec$estimation_window),
    event_window = window_label(x$spec$event_window),
    median_n_estimation = stats::median(x$params$n_estimation),
    median_sigma = stats::median(x$params$sigma),
    caar = utils::tail(a$caar, 1)
  )
  # Entropy-balanced fits count the events that fell back to equal weights.
  if ("balanced" %in% names(x$params)) g$n_unbalanced <- sum(!x$params$balanced)
  g
}

#' @rdname es_tidiers
#' @exportS3Method generics::tidy
tidy.event_study <- function(x, conf.int = FALSE, conf.level = 0.95, ...) {
  tidy_tests(x$tests, conf.int, conf.level)
}

#' @rdname es_tidiers
#' @exportS3Method generics::glance
glance.event_study <- function(x, ...) {
  g <- glance(x$fit)
  g$caar <- NULL
  g$window <- window_label(x$window)
  g$measure <- x$measure %||% "car"
  g$caar_window <- mean(x$car$car, na.rm = TRUE)
  if (identical(g$measure, "bhar")) g$mean_bhar <- mean(x$bhar$bhar, na.rm = TRUE)
  g
}

#' Summaries
#'
#' `summary()` methods print a compact report and return (invisibly) a list
#' of the underlying tables.
#'
#' @param object An `es_fit` or `event_study` object.
#' @param window Test window for the summary's test table (`es_fit`).
#' @param ... Unused.
#' @return Invisibly, a list of class `summary.es_fit` or
#'   `summary.event_study` with elements `glance`, `params`, `aar`, `tests`
#'   and `dropped`.
#' @name es_summary
#' @examples
#' fit <- es_fit(es_data(sim_returns, sim_events, market = "mkt"))
#' summary(fit)
NULL

#' @rdname es_summary
#' @export
summary.es_fit <- function(object, window = c(-1L, 1L), ...) {
  out <- list(
    glance = glance(object),
    params = param_summary(object$params),
    aar = es_aar(object),
    tests = es_test(object, window = window),
    dropped = object$events[
      object$events$status == "dropped",
      c("event_id", "firm", "reason")
    ]
  )
  class(out) <- "summary.es_fit"
  out
}

#' @rdname es_summary
#' @export
summary.event_study <- function(object, ...) {
  out <- list(
    glance = glance(object),
    params = param_summary(object$fit$params),
    aar = object$aar,
    tests = object$tests,
    dropped = object$fit$events[
      object$fit$events$status == "dropped",
      c("event_id", "firm", "reason")
    ]
  )
  class(out) <- c("summary.event_study", "summary.es_fit")
  out
}

param_summary <- function(params) {
  num <- setdiff(names(params), c("event_id", "firm"))
  rows <- lapply(num, function(n) {
    v <- params[[n]]
    q <- stats::quantile(v, c(0, 0.25, 0.5, 0.75, 1), na.rm = TRUE, names = FALSE)
    data.frame(
      parameter = n, mean = mean(v, na.rm = TRUE), min = q[1], q25 = q[2],
      median = q[3], q75 = q[4], max = q[5]
    )
  })
  tibble::as_tibble(do.call(rbind, rows))
}

#' @export
print.summary.es_fit <- function(x, ...) {
  g <- x$glance
  cat(sprintf(
    "Event study summary: model `%s`, %d events (%d firms), %d dropped\n",
    g$model, g$n_events, g$n_firms, g$n_dropped
  ))
  cat(sprintf(
    "Estimation window %s, event window %s\n\n", g$estimation_window,
    g$event_window
  ))
  cat("Model parameters across events:\n")
  p <- as.data.frame(x$params)
  p[-1] <- lapply(p[-1], function(v) signif(v, 4))
  print(p, row.names = FALSE)
  cat("\nAverage abnormal returns:\n")
  a <- as.data.frame(x$aar[c("event_time", "n", "aar", "t", "caar", "caar_low", "caar_high")])
  a[c("aar", "caar", "caar_low", "caar_high")] <- lapply(a[c("aar", "caar", "caar_low", "caar_high")], signif, 4)
  a$t <- round(a$t, 2)
  print(a, row.names = FALSE)
  cat("\nTests:\n")
  tt <- as.data.frame(x$tests[c("test", "window", "n", "estimate", "statistic", "p_value", "stars")])
  tt$estimate <- signif(tt$estimate, 4)
  tt$statistic <- round(tt$statistic, 3)
  tt$p_value <- signif(tt$p_value, 3)
  print(tt, row.names = FALSE)
  if (nrow(x$dropped)) {
    cat(sprintf("\nDropped events (%d):\n", nrow(x$dropped)))
    print(utils::head(as.data.frame(x$dropped), 10), row.names = FALSE)
    if (nrow(x$dropped) > 10) cat("  ...\n")
  }
  invisible(x)
}
