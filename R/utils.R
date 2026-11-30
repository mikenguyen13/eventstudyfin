# Internal helpers: conditions, argument checks, small utilities.
# Nothing in this file is exported.

# Signal a classed, actionable error.
#
# Every error raised by the package inherits from `eventstudyfin_error` and a
# more specific class `eventstudyfin_error_<type>`, so callers (and AI agents)
# can catch them programmatically with `tryCatch(..., eventstudyfin_error =)`.
# `fix` is a one-line instruction telling the user what to change.
es_abort <- function(message, type = "input", fix = NULL, call = NULL,
                     data = list()) {
  msg <- message
  if (!is.null(fix)) msg <- paste0(msg, "\n", "i Fix: ", fix)
  cond <- structure(
    class = c(paste0("eventstudyfin_error_", type), "eventstudyfin_error",
              "error", "condition"),
    c(list(message = msg, call = call), data)
  )
  stop(cond)
}

es_inform <- function(message, quiet = FALSE) {
  if (!isTRUE(quiet)) message(message)
  invisible(NULL)
}

# Format a vector for messages: `a`, `b`, `c` (+ 3 more)
fmt_vec <- function(x, max = 5) {
  x <- as.character(x)
  n <- length(x)
  if (n == 0) return("(none)")
  shown <- paste0("`", utils::head(x, max), "`", collapse = ", ")
  if (n > max) shown <- paste0(shown, sprintf(" (+%d more)", n - max))
  shown
}

check_data_frame <- function(x, arg) {
  if (!is.data.frame(x)) {
    es_abort(
      sprintf("`%s` must be a data frame, not %s.", arg, class(x)[1]),
      type = "input",
      fix = sprintf("Pass a data.frame or tibble to `%s`.", arg)
    )
  }
  if (nrow(x) == 0) {
    es_abort(sprintf("`%s` has zero rows.", arg), type = "input",
             fix = sprintf("Supply a non-empty data frame to `%s`.", arg))
  }
  invisible(x)
}

check_string <- function(x, arg, null_ok = FALSE) {
  if (is.null(x) && null_ok) return(invisible(x))
  if (!is.character(x) || length(x) != 1 || is.na(x) || !nzchar(x)) {
    es_abort(sprintf("`%s` must be a single column name (a string).", arg),
             type = "input",
             fix = sprintf("Use e.g. `%s = \"my_column\"`.", arg))
  }
  invisible(x)
}

check_columns <- function(df, cols, arg_df, args = names(cols)) {
  miss <- !cols %in% names(df)
  if (any(miss)) {
    bad <- cols[miss]
    which_args <- args[miss]
    es_abort(
      sprintf("Column%s %s not found in `%s` (requested via %s).",
              if (length(bad) > 1) "s" else "", fmt_vec(bad), arg_df,
              fmt_vec(which_args)),
      type = "missing_column",
      fix = sprintf("Available columns: %s. Set the matching argument to the right column name.",
                    fmt_vec(names(df), max = 12)),
      data = list(missing = bad)
    )
  }
  invisible(TRUE)
}

check_window <- function(w, arg) {
  ok <- is.numeric(w) && length(w) == 2 && all(is.finite(w)) &&
    all(abs(w - round(w)) < 1e-8)
  if (!ok) {
    es_abort(sprintf("`%s` must be two whole numbers c(start, end) in trading days relative to the event.", arg),
             type = "window",
             fix = sprintf("Use e.g. `%s = c(-1, 1)`.", arg))
  }
  w <- as.integer(round(w))
  if (w[1] > w[2]) {
    es_abort(sprintf("`%s` start (%d) is after its end (%d).", arg, w[1], w[2]),
             type = "window",
             fix = sprintf("Use `%s = c(%d, %d)`.", arg, w[2], w[1]))
  }
  w
}

check_count <- function(x, arg, min = 0) {
  if (!is.numeric(x) || length(x) != 1 || !is.finite(x) || x < min ||
      abs(x - round(x)) > 1e-8) {
    es_abort(sprintf("`%s` must be a single whole number >= %d.", arg, min),
             type = "input", fix = sprintf("Use e.g. `%s = %d`.", arg, max(min, 1)))
  }
  as.integer(round(x))
}

check_numeric_col <- function(x, col, arg) {
  if (!is.numeric(x)) {
    es_abort(sprintf("Column `%s` (`%s`) must be numeric, not %s.", col, arg,
                     class(x)[1]),
             type = "column_type",
             fix = sprintf("Convert it first, e.g. `df$%s <- as.numeric(df$%s)`.", col, col))
  }
  if (any(is.infinite(x))) {
    es_abort(sprintf("Column `%s` (`%s`) contains infinite values.", col, arg),
             type = "column_type",
             fix = "Replace Inf/-Inf with NA (missing) or correct the data.")
  }
  invisible(x)
}

# Simple-return sanity checks used for firm, market and factor returns.
check_return_scale <- function(x, col, arg) {
  v <- x[!is.na(x)]
  if (!length(v)) return(invisible(x))
  if (stats::quantile(abs(v), 0.99, names = FALSE) > 1) {
    es_abort(sprintf("Column `%s` (`%s`) looks like it is in percent (99th percentile of |x| is above 1, i.e. above 100%%).", col, arg),
             type = "return_scale",
             fix = "eventstudyfin expects simple returns in decimal units (0.01 = 1%). Divide by 100 first.")
  }
  if (any(v < -1)) {
    es_abort(sprintf("Column `%s` (`%s`) has values below -1. Simple returns cannot fall below -100%%.", col, arg),
             type = "return_scale",
             fix = "Supply simple returns in decimal units (0.01 = 1%). If these are log returns, convert with exp(r) - 1; if percentages, divide by 100.")
  }
  invisible(x)
}

as_date_strict <- function(x, col, arg) {
  if (inherits(x, "Date")) return(x)
  if (inherits(x, "POSIXt")) return(posix_to_date(x))
  if (is.character(x) || is.factor(x)) {
    out <- suppressWarnings(as.Date(as.character(x), optional = TRUE))
    bad <- !is.na(x) & is.na(out)
    if (!any(bad)) return(out)
    es_abort(sprintf("Column `%s` (`%s`) could not be parsed as dates, e.g. %s.",
                     col, arg, fmt_vec(unique(x[bad]), 3)),
             type = "column_type",
             fix = "Convert to Date first, e.g. `as.Date(x, format = \"%Y-%m-%d\")`.")
  }
  es_abort(sprintf("Column `%s` (`%s`) must be a Date (or ISO date string), not %s.",
                   col, arg, class(x)[1]),
           type = "column_type",
           fix = "Convert with as.Date(), or use `event_time =` for data already in event time.")
}

# Choose one value from a set of options, with a helpful error.
match_choice <- function(x, choices, arg) {
  if (!is.character(x) || length(x) < 1) {
    es_abort(sprintf("`%s` must be one of %s.", arg, fmt_vec(choices, 10)),
             type = "input")
  }
  x <- x[1]
  if (!x %in% choices) {
    es_abort(sprintf("`%s = \"%s\"` is not a valid option.", arg, x),
             type = "input",
             fix = sprintf("Use one of %s.", fmt_vec(choices, 10)))
  }
  x
}

new_tibble_df <- function(x) tibble::as_tibble(x)

# Two-sided / one-sided p-values for a statistic with a reference distribution.
p_value <- function(stat, distribution, df = NA_real_,
                    alternative = "two.sided") {
  cdf <- switch(distribution,
                normal = function(q) stats::pnorm(q),
                t = function(q) stats::pt(q, df = df),
                es_abort(sprintf("Unknown reference distribution `%s`.", distribution),
                         type = "test", fix = "Test methods must return distribution \"normal\" or \"t\"."))
  switch(alternative,
         two.sided = 2 * cdf(-abs(stat)),
         greater = 1 - cdf(stat),
         less = cdf(stat))
}

sig_stars <- function(p) {
  out <- ifelse(is.na(p), "",
                ifelse(p < 0.01, "***", ifelse(p < 0.05, "**",
                                               ifelse(p < 0.10, "*", ""))))
  out
}

window_label <- function(w) sprintf("(%d,%d)", w[1], w[2])

`%||%` <- function(x, y) if (is.null(x)) y else x

# Calendar date of a date-time in its own time zone (not UTC): an
# announcement at 21:00 New York time on 2 March is a 2 March event.
posix_to_date <- function(x) {
  x <- as.POSIXct(x)
  tz <- attr(x, "tzone")
  tz <- if (is.null(tz) || !nzchar(tz[1])) "" else tz[1]
  as.Date(format(x, "%Y-%m-%d", tz = tz))
}

posix_hhmm <- function(x) {
  x <- as.POSIXct(x)
  tz <- attr(x, "tzone")
  tz <- if (is.null(tz) || !nzchar(tz[1])) "" else tz[1]
  format(x, "%H:%M", tz = tz)
}

es_warn <- function(message, type = "warning") {
  cond <- structure(
    class = c(paste0("eventstudyfin_warning_", type), "eventstudyfin_warning",
              "warning", "condition"),
    list(message = message, call = NULL)
  )
  warning(cond)
}
