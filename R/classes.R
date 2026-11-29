#' eventstudyfin S3 classes: stable fields and extension rules
#'
#' Downstream packages may build on the objects eventstudyfin returns. The
#' fields listed here are part of the public API: within a major version
#' they are never removed, renamed or changed in type (new fields may be
#' added). Fields not listed are internal and may change.
#'
#' | class | created by | stable fields |
#' |---|---|---|
#' | `es_data` | [es_data()] | `panel`, `events`, `spec`, `calendar` |
#' | `es_fit` | [es_fit()] | `ar`, `params`, `events`, `model`, `cov`, `spec` |
#' | `event_study` | [event_study()] | `data`, `fit`, `tests`, `aar`, `car`, `window` |
#' | `es_calendar_time` | [es_calendar_time()] | `coef`, `portfolio`, `model`, `window`, `sigma`, `r_squared`, `n_days` |
#' | `es_brown_warner` | [es_brown_warner()] | `summary`, `raw`, `settings` |
#' | `es_model` | [es_model()], [es_linear_model()] | `name`, `label`, `fit`, `predict`, `requires`, `forecast_cov`, `reference` |
#' | `es_test_method` | [es_test_method()] | `name`, `label`, `fn`, `measures`, `reference` |
#' | `es_source` | [es_source()] | `name`, `label`, `fetch`, `description`, `version`, `contract` |
#'
#' Column sets of the tibbles (`panel`, `ar`, `params`, ...) are documented
#' on the functions that create them; columns are only ever added.
#'
#' **Extending.** To add behaviour, *prepend* a class and keep the object's
#' fields, e.g. `class(fit) <- c("my_fit", class(fit))`, then write methods
#' for `my_fit`; all eventstudyfin code tests classes with [inherits()], so
#' subclasses keep working with [es_test()], [es_aar()], `tidy()` and
#' friends. Call `validate_es_fit()` (etc.) in your constructor to check that
#' an object still satisfies the contract.
#'
#' @param x An object.
#' @return `is_*()` return `TRUE`/`FALSE`. `validate_*()` return `x`
#'   invisibly or raise an `eventstudyfin_error_class` error naming the
#'   missing fields or columns.
#' @name es_classes
#' @family contract
#' @examples
#' fit <- es_fit(es_data(sim_returns, sim_events, market = "mkt"))
#' is_es_fit(fit)
#' validate_es_fit(fit)
#'
#' # A downstream subclass keeps working with every eventstudyfin function
#' class(fit) <- c("my_fit", class(fit))
#' es_test(fit, test = "bmp")
NULL

#' @rdname es_classes
#' @export
is_es_data <- function(x) inherits(x, "es_data")

#' @rdname es_classes
#' @export
is_es_fit <- function(x) inherits(x, "es_fit")

#' @rdname es_classes
#' @export
is_event_study <- function(x) inherits(x, "event_study")

#' @rdname es_classes
#' @export
is_es_model <- function(x) inherits(x, "es_model")

#' @rdname es_classes
#' @export
is_es_test_method <- function(x) inherits(x, "es_test_method")

#' @rdname es_classes
#' @export
is_es_source <- function(x) inherits(x, "es_source")

check_fields <- function(x, cls, fields, columns = list()) {
  if (!inherits(x, cls)) {
    es_abort(sprintf("Expected an object of class `%s`, got `%s`.", cls,
                     paste(class(x), collapse = "/")),
             type = "class", fix = sprintf("Create it with the eventstudyfin constructor for `%s`.", cls))
  }
  miss <- setdiff(fields, names(x))
  if (length(miss)) {
    es_abort(sprintf("`%s` object is missing field%s %s.", cls,
                     if (length(miss) > 1) "s" else "", fmt_vec(miss)),
             type = "class", fix = "Do not remove documented fields; see ?es_classes.")
  }
  for (f in names(columns)) {
    mc <- setdiff(columns[[f]], names(x[[f]]))
    if (length(mc)) {
      es_abort(sprintf("`%s$%s` is missing column%s %s.", cls, f,
                       if (length(mc) > 1) "s" else "", fmt_vec(mc)),
               type = "class", fix = "Do not remove documented columns; see ?es_classes.")
    }
  }
  invisible(x)
}

#' @rdname es_classes
#' @export
validate_es_data <- function(x) {
  check_fields(x, "es_data", c("panel", "events", "spec", "calendar"),
               list(panel = c("event_id", "firm", "event_time", "date", "window", "ret"),
                    events = c("event_id", "firm", "status", "reason", "overlap")))
}

#' @rdname es_classes
#' @export
validate_es_fit <- function(x) {
  check_fields(x, "es_fit", c("ar", "params", "events", "model", "cov", "spec"),
               list(ar = c("event_id", "firm", "event_time", "window", "ret", "expected",
                           "ar", "var_ar", "sar"),
                    params = c("event_id", "firm", "n_estimation", "df", "sigma")))
  if (!is_es_model(x$model)) {
    es_abort("`es_fit$model` must be an es_model.", type = "class")
  }
  miss <- setdiff(x$params$event_id, names(x$cov))
  if (length(miss)) {
    es_abort(sprintf("`es_fit$cov` lacks matrices for %d events.", length(miss)), type = "class",
             fix = "Every fitted event needs an event-window prediction-error matrix.")
  }
  invisible(x)
}
