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
  if (!inherits(x, "es_data")) {
    es_abort("`x` must be an es_data object.", type = "input",
             fix = "Create it first with es_data(returns, events, ...).")
  }
  model <- resolve_model(model)
  have <- available_roles(x)
  need <- setdiff(model$requires, have)
  if (length(need)) {
    es_abort(
      sprintf("Model `%s` needs role%s %s, but the data only provide %s.",
              model$name, if (length(need) > 1) "s" else "", fmt_vec(need),
              if (length(have)) fmt_vec(have) else "(no market or factor roles)"),
      type = "missing_role",
      fix = role_fix(need),
      data = list(missing_roles = need)
    )
  }

  spec <- x$spec
  cols <- c("ret", model$requires)
  panel <- as.data.frame(x$panel)
  n_all <- nrow(panel)
  by_event <- split(seq_len(n_all), panel$event_id)
  ids <- x$events$event_id[x$events$status == "ok"]
  by_event <- by_event[ids]
  cc_all <- stats::complete.cases(panel[cols])
  is_est <- panel$window == "estimation"

  expected <- rep(NA_real_, n_all)
  arv <- rep(NA_real_, n_all)
  var_ar <- rep(NA_real_, n_all)
  keep_row <- logical(n_all)
  par_list <- vector("list", length(ids))
  cov_list <- vector("list", length(ids))
  names(cov_list) <- ids
  drop_reason <- stats::setNames(rep(NA_character_, length(ids)), ids)

  for (j in seq_along(ids)) {
    idx <- by_event[[j]]
    ie <- idx[is_est[idx]]
    iv <- idx[!is_est[idx]]
    ie_c <- ie[cc_all[ie]]
    if (length(ie_c) < spec$min_estimation) {
      drop_reason[j] <- sprintf("insufficient estimation data for model `%s` (%d < min_estimation = %d)",
                                model$name, length(ie_c), spec$min_estimation)
      next
    }
    est_c <- panel[ie_c, , drop = FALSE]
    fitted <- tryCatch(model$fit(est_c), error = function(e) e)
    if (inherits(fitted, "error")) {
      drop_reason[j] <- paste("model fit failed:", conditionMessage(fitted))
      next
    }
    validate_fitted(fitted, est_c, model)
    if (!is.finite(fitted$sigma) || fitted$sigma <= 0) {
      drop_reason[j] <- "zero or undefined residual variance in the estimation window"
      next
    }
    ok_evt <- cc_all[iv]
    n_bad <- sum(!ok_evt)
    if (n_bad > spec$max_missing_event) {
      drop_reason[j] <- sprintf("missing event-window returns or factors (%d > max_missing_event = %d)",
                                n_bad, spec$max_missing_event)
      next
    }
    iv_ok <- iv[ok_evt]
    evt_ok <- panel[iv_ok, , drop = FALSE]
    # expected returns wherever the model inputs exist (also on days without a
    # firm return, so BHAR can fill missing returns with the benchmark)
    iv_pred <- if (length(model$requires)) iv[stats::complete.cases(panel[iv, model$requires, drop = FALSE])] else iv
    expected[iv_pred] <- model$predict(fitted, panel[iv_pred, , drop = FALSE])
    C <- matrix(NA_real_, length(iv), length(iv))
    C[ok_evt, ok_evt] <- if (is.null(model$forecast_cov)) diag(length(iv_ok)) else
      model$forecast_cov(fitted, evt_ok)
    tt <- panel$event_time[iv]
    dimnames(C) <- list(tt, tt)
    cov_list[[j]] <- C

    s2 <- fitted$sigma^2
    arv[ie_c] <- fitted$residuals
    expected[ie_c] <- panel$ret[ie_c] - fitted$residuals
    arv[iv] <- panel$ret[iv] - expected[iv]
    var_ar[ie] <- s2
    var_ar[iv] <- s2 * diag(C)
    keep_row[idx] <- TRUE
    par_list[[j]] <- c(list(event_id = ids[j], firm = panel$firm[idx[1]],
                            n_estimation = length(ie_c), df = fitted$df,
                            sigma = fitted$sigma), as.list(fitted$coef))
  }

  kept <- is.na(drop_reason)
  events <- x$events
  if (any(!kept)) {
    m <- match(names(drop_reason)[!kept], events$event_id)
    events$status[m] <- "dropped"
    events$reason[m] <- drop_reason[!kept]
  }
  if (!any(kept)) {
    es_abort(sprintf("Model `%s` could not be fitted for any event (%s).", model$name,
                     summarise_reasons(events)),
             type = "no_events",
             fix = "Check that the model's factor columns are non-missing in the estimation window.")
  }
  if (any(!kept)) {
    es_inform(sprintf("es_fit(): dropped %d of %d events (%s).", sum(!kept),
                      length(kept), summarise_reasons(events[m, , drop = FALSE])), quiet)
  }

  base_cols <- intersect(c("event_id", "firm", "event_time", "date", "window", "ret"), names(panel))
  ar <- panel[keep_row, base_cols, drop = FALSE]
  ar$expected <- expected[keep_row]
  ar$ar <- arv[keep_row]
  ar$var_ar <- var_ar[keep_row]
  if ("market" %in% names(panel)) ar$market <- panel$market[keep_row]
  rownames(ar) <- NULL
  ar$sar <- ar$ar / sqrt(ar$var_ar)
  params <- bind_rows_fill(par_list[kept])

  out <- list(
    ar = tibble::as_tibble(ar),
    params = tibble::as_tibble(params),
    events = events,
    model = model,
    cov = cov_list[kept],
    spec = spec,
    calendar = x$calendar
  )
  class(out) <- "es_fit"
  out
}

validate_fitted <- function(fitted, est, model) {
  need <- c("coef", "sigma", "df", "residuals")
  miss <- setdiff(need, names(fitted))
  if (length(miss)) {
    es_abort(sprintf("The `fit` function of model `%s` did not return %s.", model$name,
                     fmt_vec(miss)),
             type = "model", fix = "See ?es_model for the required return value.")
  }
  if (length(fitted$residuals) != nrow(est)) {
    es_abort(sprintf("Model `%s` returned %d residuals for %d estimation rows.", model$name,
                     length(fitted$residuals), nrow(est)),
             type = "model", fix = "Return one residual per estimation-window row.")
  }
  invisible(TRUE)
}

role_fix <- function(need) {
  parts <- character()
  if ("market" %in% need) parts <- c(parts, "`market = \"<market return column>\"`")
  if ("rf" %in% need) parts <- c(parts, "`rf = \"<risk-free column>\"`")
  if ("mktrf" %in% need) parts <- c(parts, "`mktrf` (from `market` and `rf`, or `factors = c(mktrf = \"Mkt-RF\")`)")
  other <- setdiff(need, c("market", "rf", "mktrf"))
  if (length(other)) {
    parts <- c(parts, sprintf("`factors = c(%s)`",
                              paste(sprintf("%s = \"<column>\"", other), collapse = ", ")))
  }
  paste0("Supply ", paste(parts, collapse = " and "), " in es_data().")
}

bind_rows_fill <- function(lst) {
  nms <- unique(unlist(lapply(lst, names)))
  cols <- lapply(nms, function(n) {
    vals <- lapply(lst, function(l) if (is.null(l[[n]])) NA else l[[n]])
    unlist(vals)
  })
  names(cols) <- nms
  as.data.frame(cols, stringsAsFactors = FALSE, check.names = FALSE)
}

#' @export
print.es_fit <- function(x, ...) {
  n <- nrow(x$params)
  cat(sprintf("<es_fit> %s, %d events\n", x$model$label, n))
  cat(sprintf("  Estimation window: %s; event window: %s\n",
              window_label(x$spec$estimation_window), window_label(x$spec$event_window)))
  cat(sprintf("  Median estimation obs: %d; median sigma: %.4f\n",
              as.integer(stats::median(x$params$n_estimation)), stats::median(x$params$sigma)))
  a <- es_aar(x)
  d0 <- a[a$event_time == 0, ]
  if (nrow(d0)) {
    cat(sprintf("  AAR(0) = %.5f (t = %.2f); CAAR%s = %.5f\n", d0$aar, d0$t,
                window_label(x$spec$event_window), utils::tail(a$caar, 1)))
  }
  nd <- sum(x$events$status == "dropped")
  if (nd) cat(sprintf("  Dropped events: %d (see `$events`)\n", nd))
  cat("  Next: es_test(fit, window = c(-1, 1)), es_car(), es_aar(), autoplot()\n")
  invisible(x)
}
