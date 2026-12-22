# broom conventions shared by every tidier, and the base-R model generics
# (coef, vcov, nobs, confint, residuals, fitted, augment) for the regression
# objects. With these, modelsummary, texreg, gtsummary, lmtest, car and
# causalverse's journal tables work on eventstudyfin results without adapters.
# parameters does not: it needs model.frame().

# Native tables keep snake_case (`p_value`, `std_error`); tidy() output uses
# broom's names. Existing intervals (e.g. bootstrap percentiles) are kept;
# otherwise `conf.int = TRUE` adds Wald intervals from estimate, std.error
# and df (normal when df is NA).
as_broom <- function(tb, conf.int = FALSE, conf.level = 0.95) {
  map <- c(
    std_error = "std.error", p_value = "p.value", conf_low = "conf.low",
    conf_high = "conf.high"
  )
  hit <- names(tb) %in% names(map)
  names(tb)[hit] <- map[names(tb)[hit]]
  tb$stars <- NULL
  check_level(conf.level, "conf.level")
  if (isTRUE(conf.int) && !"conf.low" %in% names(tb) && "std.error" %in% names(tb)) {
    p <- 1 - (1 - conf.level) / 2
    df <- if ("df" %in% names(tb)) tb$df else NA_real_
    q <- ifelse(is.na(df), stats::qnorm(p), stats::qt(p, pmax(df, 1)))
    tb$conf.low <- tb$estimate - q * tb$std.error
    tb$conf.high <- tb$estimate + q * tb$std.error
  }
  tibble::as_tibble(tb)
}

# Test tables: one `term` per test and window, and the standard error implied
# by the statistic (estimate / statistic), so the rows render as
# "estimate (std.error)" in regression tables. For rank and sign tests that
# value is only a scale.
tidy_tests <- function(tb, conf.int = FALSE, conf.level = 0.95) {
  tb$term <- paste(tb$test, tb$window)
  tb$std.error <- abs(tb$estimate / tb$statistic)
  key <- intersect(c("term", "estimate", "std.error", "statistic", "p_value"), names(tb))
  as_broom(tb[c(key, setdiff(names(tb), key))], conf.int, conf.level)
}

check_level <- function(level, arg = "level") {
  es_check(is.numeric(level) && length(level) == 1 && level > 0 && level < 1,
    sprintf("`%s` must be a single number between 0 and 1.", arg),
    fix = sprintf("Use e.g. `%s = 0.95`.", arg)
  )
}

# Regression objects ----------------------------------------------------------
# es_cross_section and es_calendar_time store coef table, vcov, residuals,
# fitted values and residual df, so the usual accessors behave as for lm.

reg_classes <- c("es_cross_section", "es_calendar_time")

#' Model accessors for event-study regressions
#'
#' [es_cross_section()] and [es_calendar_time()] fits support the usual
#' accessors, so packages built on them (lmtest, car, marginaleffects,
#' modelsummary) work directly. `nobs()` also works on [es_fit()] and
#' [event_study()] objects (the number of fitted events).
#'
#' @param object,x An `es_cross_section` or `es_calendar_time` object.
#' @param parm,level As in [stats::confint()].
#' @param ... Unused.
#' @return As for [stats::lm()] fits.
#' @name es_accessors
#' @examples
#' fit <- es_fit(es_data(sim_returns, sim_events, market = "mkt"))
#' cs <- es_cross_section(fit, car ~ size)
#' coef(cs)
#' confint(cs)
#' nobs(cs)
#' head(augment(cs))
NULL

#' @rdname es_accessors
#' @exportS3Method stats::coef
coef.es_cross_section <- function(object, ...) stats::setNames(object$coef$estimate, object$coef$term)
#' @exportS3Method stats::coef
coef.es_calendar_time <- coef.es_cross_section

#' @rdname es_accessors
#' @exportS3Method stats::vcov
vcov.es_cross_section <- function(object, ...) object$vcov
#' @exportS3Method stats::vcov
vcov.es_calendar_time <- vcov.es_cross_section

#' @rdname es_accessors
#' @exportS3Method stats::confint
confint.es_cross_section <- function(object, parm, level = 0.95, ...) {
  check_level(level)
  cf <- object$coef
  q <- stats::qt(1 - (1 - level) / 2, pmax(cf$df, 1))
  ci <- cbind(cf$estimate - q * cf$std_error, cf$estimate + q * cf$std_error)
  pct <- paste(format(100 * c((1 - level) / 2, 1 - (1 - level) / 2), trim = TRUE), "%")
  dimnames(ci) <- list(cf$term, pct)
  if (missing(parm)) ci else ci[parm, , drop = FALSE]
}
#' @exportS3Method stats::confint
confint.es_calendar_time <- confint.es_cross_section

#' @rdname es_accessors
#' @exportS3Method stats::residuals
residuals.es_cross_section <- function(object, ...) object$residuals
#' @exportS3Method stats::residuals
residuals.es_calendar_time <- residuals.es_cross_section

#' @rdname es_accessors
#' @exportS3Method stats::fitted
fitted.es_cross_section <- function(object, ...) object$fitted
#' @exportS3Method stats::fitted
fitted.es_calendar_time <- fitted.es_cross_section

#' @rdname es_accessors
#' @exportS3Method stats::df.residual
df.residual.es_cross_section <- function(object, ...) object$coef$df[1]
#' @exportS3Method stats::df.residual
df.residual.es_calendar_time <- df.residual.es_cross_section

#' @rdname es_accessors
#' @exportS3Method stats::nobs
nobs.es_cross_section <- function(object, ...) object$n
#' @exportS3Method stats::nobs
nobs.es_calendar_time <- function(object, ...) object$n_days
#' @exportS3Method stats::nobs
nobs.es_fit <- function(object, ...) nrow(object$params)
#' @exportS3Method stats::nobs
nobs.event_study <- function(object, ...) nrow(object$fit$params)

#' @rdname es_accessors
#' @param data For `augment()`: ignored (the stored data are used).
#' @details `augment()` returns the data used in the fit with `.fitted` and
#'   `.resid`: for an `es_fit`, the abnormal-return panel (`.fitted` is the
#'   expected return, `.resid` the abnormal return); for an
#'   `es_cross_section`, the event table; for an `es_calendar_time`, the
#'   portfolio days used.
#' @exportS3Method generics::augment
augment.es_cross_section <- function(x, data = NULL, ...) {
  out <- x$data
  out$.fitted <- unname(x$fitted)
  out$.resid <- unname(x$residuals)
  out
}

#' @exportS3Method generics::augment
augment.es_calendar_time <- function(x, data = NULL, ...) {
  p <- x$portfolio[x$used, , drop = FALSE]
  p$.fitted <- unname(x$fitted)
  p$.resid <- unname(x$residuals)
  p
}

#' @exportS3Method generics::augment
augment.es_fit <- function(x, data = NULL, ...) {
  ar <- es_ar(x)
  ar$.fitted <- ar$expected
  ar$.resid <- ar$ar
  ar
}

# Coercion and ggplot2 fortify -------------------------------------------------

#' Coerce event-study objects to data frames
#'
#' `as_tibble()` / `as.data.frame()` return the long panel of an `es_data`
#' object and the abnormal-return panel of an `es_fit` (one row per event
#' and relative day), so dplyr verbs apply directly. `fortify()` gives
#' ggplot2 the AAR/CAAR table, so `ggplot(fit, aes(event_time, caar))`
#' works.
#'
#' @param x,model An `es_data`, `es_fit` or `event_study` object.
#' @param row.names,optional,data Unused, as in the generics.
#' @param ... Unused.
#' @return A tibble (`as_tibble`, `fortify`) or data frame.
#' @name es_coerce
#' @examples
#' fit <- es_fit(es_data(sim_returns, sim_events, market = "mkt"))
#' head(tibble::as_tibble(fit))
#' library(ggplot2)
#' ggplot(fit, aes(event_time, caar)) +
#'   geom_line()
NULL

#' @rdname es_coerce
#' @exportS3Method tibble::as_tibble
as_tibble.es_data <- function(x, ...) tibble::as_tibble(x$panel)
#' @exportS3Method tibble::as_tibble
as_tibble.es_fit <- function(x, ...) es_ar(x)
#' @exportS3Method tibble::as_tibble
as_tibble.event_study <- function(x, ...) es_ar(x$fit)

#' @rdname es_coerce
#' @export
as.data.frame.es_data <- function(x, row.names = NULL, optional = FALSE, ...) as.data.frame(x$panel)
#' @export
as.data.frame.es_fit <- function(x, row.names = NULL, optional = FALSE, ...) as.data.frame(es_ar(x))
#' @export
as.data.frame.event_study <- function(x, row.names = NULL, optional = FALSE, ...) {
  as.data.frame(es_ar(x$fit))
}

#' @rdname es_coerce
#' @exportS3Method ggplot2::fortify
fortify.es_fit <- function(model, data, ...) es_aar(model)
#' @exportS3Method ggplot2::fortify
fortify.event_study <- function(model, data, ...) es_aar(model$fit)

# Extra tidiers -----------------------------------------------------------------

#' @rdname es_tidiers
#' @exportS3Method generics::tidy
tidy.es_data <- function(x, ...) x$events

#' @rdname es_tidiers
#' @exportS3Method generics::glance
glance.es_data <- function(x, ...) {
  ev <- x$events
  tibble::tibble(
    nobs = nrow(x$panel), n_events = nrow(ev),
    n_kept = sum(ev$status != "dropped"), n_dropped = sum(ev$status == "dropped"),
    n_firms = length(unique(x$returns$firm)),
    estimation_window = window_label(x$spec$estimation_window),
    event_window = window_label(x$spec$event_window)
  )
}
