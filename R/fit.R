#' Estimate expected returns and abnormal returns
#'
#' Step two of the pipeline [es_data()] -> `es_fit()` -> [es_test()]. For
#' every usable event, fits the expected-return `model` on the estimation
#' window and computes abnormal returns (AR) in the event window together
#' with their prediction-error variance, which the standardised tests use.
#'
#' Events are dropped (and listed in `$events` with a reason) if fewer than
#' `min_estimation` estimation-window rows have the return *and* every role
#' the model needs, if the regressors are collinear, or if more than
#' `max_missing_event` event-window abnormal returns are missing (both rules
#' are taken from the [es_data()] settings).
#'
#' Standardised abnormal returns are \eqn{SAR_{it} = AR_{it}/s_{it}} with
#' \eqn{s_{it}^2 = \sigma_i^2 C_{tt}}, where \eqn{C} is the model's
#' prediction-error matrix (for OLS models \eqn{I + X_0 (X'X)^{-1} X_0'},
#' MacKinlay 1997). In the estimation window, `ar` holds the residuals and
#' `sar` the residuals divided by \eqn{\sigma_i}.
#'
#' @param x An `es_data` object from [es_data()].
#' @param model Expected-return model: a name (`"market"`, `"mean"`,
#'   `"market_adjusted"`, `"capm"`, `"ff3"`, `"carhart"`, `"ff5"`, or a
#'   registered name) or an `es_model` object. Default `"market"`; see
#'   [es_models] for the reasoning and references.
#' @param quiet If `TRUE`, suppress the message about dropped events.
#'
#' @return An object of class `es_fit`: a list with
#' \describe{
#'   \item{ar}{tibble with one row per event and relative day: `event_id`,
#'     `firm`, `event_time`, `date`, `window`, `ret`, `expected`, `ar`,
#'     `var_ar` (prediction-error variance) and `sar`.}
#'   \item{params}{tibble with one row per event: `event_id`, `firm`,
#'     `n_estimation`, `df`, `sigma` and the estimated coefficients.}
#'   \item{events}{event table from [es_data()], with `status`/`reason`
#'     updated for events dropped at this stage.}
#'   \item{model}{the `es_model` used.}
#'   \item{cov}{named list of event-window prediction-error matrices
#'     \eqn{C} (one per event; rows/columns are relative days).}
#'   \item{spec}{settings inherited from [es_data()].}
#' }
#' @family pipeline
#' @seealso [es_aar()], [es_car()], [es_bhar()], [es_test()].
#' @export
#' @examples
#' d <- es_data(sim_returns, sim_events, market = "mkt")
#' fit <- es_fit(d, model = "market")
#' fit
#' head(es_aar(fit))
es_fit <- function(x, model = "market", quiet = FALSE) {
  es_check(inherits(x, "es_data"), "`x` must be an es_data object.",
    fix = "Create it first with es_data(returns, events, ...)."
  )
  model <- resolve_model(model)
  # Control-firm models build their control matrix from the data first.
  if (is.function(model$prepare)) model <- model$prepare(x)
  have <- available_roles(x)
  need <- setdiff(model$requires, have)
  es_check(!length(need),
    sprintf(
      "Model `%s` needs role%s %s, but the data only provide %s.", model$name,
      plural(length(need)), fmt_vec(need),
      if (length(have)) fmt_vec(have) else "(no market or factor roles)"
    ),
    type = "missing_role", fix = role_fix(need), data = list(missing_roles = need)
  )

  panel <- as.data.frame(x$panel)
  ids <- x$events$event_id[x$events$status == "ok"]
  rows <- split(seq_len(nrow(panel)), panel$event_id)[ids]
  fits <- lapply(rows, fit_event, panel = panel, model = model, spec = x$spec)

  # A fit is either a result list or a drop reason (a string).
  dropped <- vapply(fits, is.character, logical(1))
  events <- x$events
  m <- match(ids[dropped], events$event_id)
  events$status[m] <- "dropped"
  events$reason[m] <- unlist(fits[dropped])
  es_check(!all(dropped),
    sprintf(
      "Model `%s` could not be fitted for any event (%s).", model$name,
      summarise_reasons(events)
    ),
    type = "no_events",
    fix = "Check that the model's factor columns are non-missing in the estimation window."
  )
  if (any(dropped)) {
    es_inform(sprintf(
      "es_fit(): dropped %d of %d events (%s).", sum(dropped), length(ids),
      summarise_reasons(events[m, , drop = FALSE])
    ), quiet)
  }

  fits <- fits[!dropped]
  ar <- do.call(rbind, lapply(fits, `[[`, "ar"))
  ar$sar <- ar$ar / sqrt(ar$var_ar)
  rownames(ar) <- NULL
  # Control-firm models with unequal weights report them per event.
  w <- Filter(Negate(is.null), lapply(fits, `[[`, "weights"))
  w <- if (length(w)) do.call(rbind, Map(function(id, wi) cbind(event_id = id, wi), names(w), w))
  structure(
    c(
      list(
        ar = tibble::as_tibble(ar),
        params = tibble::as_tibble(bind_rows_fill(lapply(fits, `[[`, "params"))),
        events = events, model = model, cov = lapply(fits, `[[`, "cov"),
        spec = x$spec, calendar = x$calendar
      ),
      if (!is.null(w)) list(weights = tibble::as_tibble(w))
    ),
    class = "es_fit"
  )
}

# Fit one event: estimate on the estimation window, predict the event window.
# Returns list(ar, params, cov), or a drop reason as a string.
fit_event <- function(idx, panel, model, spec) {
  rows <- panel[idx, , drop = FALSE]
  cols <- c("ret", model$requires)
  usable <- stats::complete.cases(rows[cols])
  est <- rows$window == "estimation"
  est_c <- rows[est & usable, , drop = FALSE]
  if (nrow(est_c) < spec$min_estimation) {
    return(sprintf(
      "insufficient estimation data for model `%s` (%d < min_estimation = %d)",
      model$name, nrow(est_c), spec$min_estimation
    ))
  }
  fitted <- tryCatch(model$fit(est_c), error = function(e) e)
  if (inherits(fitted, "error")) {
    return(paste("model fit failed:", conditionMessage(fitted)))
  }
  validate_fitted(fitted, est_c, model)
  if (!is.finite(fitted$sigma) || fitted$sigma <= 0) {
    return("zero or undefined residual variance in the estimation window")
  }
  evt <- !est
  n_bad <- sum(evt & !usable)
  if (n_bad > spec$max_missing_event) {
    return(sprintf(
      "missing event-window returns or factors (%d > max_missing_event = %d)",
      n_bad, spec$max_missing_event
    ))
  }

  # Expected returns wherever the model inputs exist, also on days without a
  # firm return, so BHAR can fill missing returns with the benchmark.
  expected <- rep(NA_real_, nrow(rows))
  pred <- evt & (if (length(model$requires)) stats::complete.cases(rows[model$requires]) else TRUE)
  expected[pred] <- model$predict(fitted, rows[pred, , drop = FALSE])
  expected[est & usable] <- est_c$ret - fitted$residuals

  # Prediction-error matrix C, Cov(AR) = sigma^2 C, over event days with an AR;
  # standardised tests need it (MacKinlay 1997, eq. 7-8).
  ok <- evt & usable
  C <- matrix(NA_real_, sum(evt), sum(evt), dimnames = rep(list(rows$event_time[evt]), 2))
  C[ok[evt], ok[evt]] <- if (is.null(model$forecast_cov)) {
    diag(sum(ok))
  } else {
    model$forecast_cov(fitted, rows[ok, , drop = FALSE])
  }

  s2 <- fitted$sigma^2
  var_ar <- rep(s2, nrow(rows))
  var_ar[evt] <- s2 * diag(C)
  ar <- rows[intersect(c("event_id", "firm", "event_time", "date", "window", "ret"), names(rows))]
  ar$expected <- expected
  ar$ar <- rows$ret - expected
  ar$var_ar <- var_ar
  if ("market" %in% names(rows)) ar$market <- rows$market
  list(
    ar = ar, cov = C, weights = fitted$weights,
    params = c(
      list(
        event_id = rows$event_id[1], firm = rows$firm[1],
        n_estimation = nrow(est_c), df = fitted$df, sigma = fitted$sigma
      ),
      as.list(fitted$coef), fitted$params
    )
  )
}

validate_fitted <- function(fitted, est, model) {
  miss <- setdiff(c("coef", "sigma", "df", "residuals"), names(fitted))
  es_check(!length(miss),
    sprintf("The `fit` function of model `%s` did not return %s.", model$name, fmt_vec(miss)),
    type = "model", fix = "See ?es_model for the required return value."
  )
  long <- names(Filter(function(p) length(p) != 1, fitted$params))
  es_check(!length(long),
    sprintf("Model `%s` returned `params` that are not single values: %s.", model$name, fmt_vec(long)),
    type = "model", fix = "Keep one number per name in `params`; store vectors elsewhere in the fitted list."
  )
  es_check(length(fitted$residuals) == nrow(est),
    sprintf(
      "Model `%s` returned %d residuals for %d estimation rows.", model$name,
      length(fitted$residuals), nrow(est)
    ),
    type = "model", fix = "Return one residual per estimation-window row."
  )
}

# Tell the user which es_data() arguments supply the missing roles.
role_fix <- function(need) {
  parts <- c(
    if ("market" %in% need) "`market = \"<market return column>\"`",
    if ("rf" %in% need) "`rf = \"<risk-free column>\"`",
    if ("mktrf" %in% need) "`mktrf` (from `market` and `rf`, or `factors = c(mktrf = \"Mkt-RF\")`)"
  )
  other <- setdiff(need, c("market", "rf", "mktrf"))
  if (length(other)) {
    parts <- c(parts, sprintf(
      "`factors = c(%s)`",
      paste(sprintf("%s = \"<column>\"", other), collapse = ", ")
    ))
  }
  paste0("Supply ", paste(parts, collapse = " and "), " in es_data().")
}

# rbind named lists whose names differ (models with different coefficients).
bind_rows_fill <- function(lst) {
  nms <- unique(unlist(lapply(lst, names)))
  cols <- lapply(nms, function(n) unlist(lapply(lst, function(l) l[[n]] %||% NA)))
  as.data.frame(stats::setNames(cols, nms), stringsAsFactors = FALSE, check.names = FALSE)
}

#' @export
print.es_fit <- function(x, ...) {
  n <- nrow(x$params)
  cat(sprintf("<es_fit> %s, %d events\n", x$model$label, n))
  cat(sprintf(
    "  Estimation window: %s; event window: %s\n",
    window_label(x$spec$estimation_window), window_label(x$spec$event_window)
  ))
  cat(sprintf(
    "  Median estimation obs: %d; median sigma: %.4f\n",
    as.integer(stats::median(x$params$n_estimation)), stats::median(x$params$sigma)
  ))
  a <- es_aar(x)
  d0 <- a[a$event_time == 0, ]
  if (nrow(d0)) {
    cat(sprintf(
      "  AAR(0) = %.5f (t = %.2f); CAAR%s = %.5f\n", d0$aar, d0$t,
      window_label(x$spec$event_window), utils::tail(a$caar, 1)
    ))
  }
  nd <- sum(x$events$status == "dropped")
  if (nd) cat(sprintf("  Dropped events: %d (see `$events`)\n", nd))
  nb <- if ("balanced" %in% names(x$params)) sum(!x$params$balanced) else 0
  if (nb) cat(sprintf("  Entropy balancing out of reach for %d of %d events: equal weights used\n", nb, n))
  cat("  Next: es_test(fit, window = c(-1, 1)), es_car(), es_aar(), autoplot()\n")
  invisible(x)
}
