# Internal helpers: conditions, argument checks, small utilities. Not exported.

# ---------------------------------------------------------------------------
# Conditions. Every error has classes `eventstudyfin_error_<type>` and
# `eventstudyfin_error`, so callers (and AI agents) can catch it by type, and
# its message ends with "i Fix: ..." saying what to change.

es_abort <- function(message, type = "input", fix = NULL, call = es_caller(), data = list()) {
  msg <- if (is.null(fix)) message else paste0(message, "\ni Fix: ", fix)
  stop(structure(
    class = c(
      paste0("eventstudyfin_error_", type), "eventstudyfin_error",
      "error", "condition"
    ),
    c(list(message = msg, call = call), data)
  ))
}

# The innermost exported eventstudyfin call on the stack, so a condition
# names the function the user called rather than an internal helper.
es_caller <- function() {
  ex <- getNamespaceExports("eventstudyfin")
  calls <- sys.calls()
  for (cl in rev(calls)) {
    f <- cl[[1]]
    if (is.call(f) && is.name(f[[1]]) && as.character(f[[1]]) %in% c("::", ":::")) f <- f[[3]]
    if (is.name(f) && as.character(f) %in% ex) {
      return(cl)
    }
  }
  NULL
}

# Abort unless `ok`: keeps each check on one line.
es_check <- function(ok, message, type = "input", fix = NULL, data = list()) {
  if (!isTRUE(ok)) es_abort(message, type = type, fix = fix, data = data)
  invisible(TRUE)
}

es_warn <- function(message, type = "warning") {
  warning(structure(
    class = c(
      paste0("eventstudyfin_warning_", type), "eventstudyfin_warning",
      "warning", "condition"
    ),
    list(message = message, call = es_caller())
  ))
}

es_inform <- function(message, quiet = FALSE) {
  if (!isTRUE(quiet)) message(message)
  invisible(NULL)
}

# ---------------------------------------------------------------------------
# Message formatting

# `a`, `b`, `c` (+ 3 more)
fmt_vec <- function(x, max = 5) {
  if (!length(x)) {
    return("(none)")
  }
  out <- paste0("`", utils::head(as.character(x), max), "`", collapse = ", ")
  if (length(x) > max) paste0(out, sprintf(" (+%d more)", length(x) - max)) else out
}

# "s" when n != 1, for messages like "3 columns"
plural <- function(n) if (n == 1) "" else "s"

window_label <- function(w) sprintf("(%d,%d)", w[1], w[2])

`%||%` <- function(x, y) if (is.null(x)) y else x

# ---------------------------------------------------------------------------
# Argument checks

check_data_frame <- function(x, arg) {
  es_check(is.data.frame(x), sprintf("`%s` must be a data frame, not %s.", arg, class(x)[1]),
    fix = sprintf("Pass a data.frame or tibble to `%s`.", arg)
  )
  es_check(nrow(x) > 0, sprintf("`%s` has zero rows.", arg),
    fix = sprintf("Supply a non-empty data frame to `%s`.", arg)
  )
  invisible(x)
}

# Column arguments take a string or, as in dplyr, a bare name (`firm = permno`,
# `factors = c(smb = SMB)`). A bare name that is a column of one of `tables`
# is taken literally; anything else is evaluated as usual, so a variable
# holding the column name still works.
quote_columns <- function(args, tables, env = parent.frame()) {
  cols <- unique(unlist(lapply(tables, names)))
  for (a in args) {
    e <- eval(call("substitute", as.name(a)), env)
    parts <- if (is.call(e) && identical(e[[1]], as.name("c"))) as.list(e)[-1] else list(e)
    if (!length(parts) || !all(vapply(parts, is.name, TRUE))) next
    nm <- vapply(parts, as.character, "")
    if (all(nm %in% cols)) assign(a, nm, envir = env)
  }
}

check_string <- function(x, arg, null_ok = FALSE) {
  es_check(
    (null_ok && is.null(x)) ||
      (is.character(x) && length(x) == 1 && !is.na(x) && nzchar(x)),
    sprintf("`%s` must be a single column name (a string).", arg),
    fix = sprintf("Use e.g. `%s = \"my_column\"`.", arg)
  )
}

# Several columns requested through one argument, named for check_columns().
arg_cols <- function(x, arg) if (length(x)) stats::setNames(x, rep(arg, length(x)))

check_columns <- function(df, cols, arg_df, args = names(cols)) {
  miss <- !cols %in% names(df)
  es_check(!any(miss),
    sprintf(
      "Column%s %s not found in `%s` (requested via %s).", plural(sum(miss)),
      fmt_vec(cols[miss]), arg_df, fmt_vec(args[miss])
    ),
    type = "missing_column",
    fix = sprintf(
      "Available columns: %s. Set the matching argument to the right column name.",
      fmt_vec(names(df), max = 12)
    ),
    data = list(missing = cols[miss])
  )
}

check_window <- function(w, arg) {
  es_check(is.numeric(w) && length(w) == 2 && all(is.finite(w)) && all(abs(w - round(w)) < 1e-8),
    sprintf("`%s` must be two whole numbers c(start, end) in trading days relative to the event.", arg),
    type = "window", fix = sprintf("Use e.g. `%s = c(-1, 1)`.", arg)
  )
  w <- as.integer(round(w))
  es_check(w[1] <= w[2], sprintf("`%s` start (%d) is after its end (%d).", arg, w[1], w[2]),
    type = "window", fix = sprintf("Use `%s = c(%d, %d)`.", arg, w[2], w[1])
  )
  w
}

check_count <- function(x, arg, min = 0) {
  es_check(is.numeric(x) && length(x) == 1 && is.finite(x) && x >= min && abs(x - round(x)) < 1e-8,
    sprintf("`%s` must be a single whole number >= %d.", arg, min),
    fix = sprintf("Use e.g. `%s = %d`.", arg, max(min, 1))
  )
  as.integer(round(x))
}

check_numeric_col <- function(x, col, arg) {
  es_check(is.numeric(x), sprintf("Column `%s` (`%s`) must be numeric, not %s.", col, arg, class(x)[1]),
    type = "column_type",
    fix = sprintf("Convert it first, e.g. `df$%s <- as.numeric(df$%s)`.", col, col)
  )
  es_check(!any(is.infinite(x)), sprintf("Column `%s` (`%s`) contains infinite values.", col, arg),
    type = "column_type", fix = "Replace Inf/-Inf with NA (missing) or correct the data."
  )
}

# Returns must be simple and decimal. Percent data are the most common input
# mistake, so they are an error rather than a silent 100x error in every CAR.
check_return_scale <- function(x, col, arg) {
  v <- x[!is.na(x)]
  if (!length(v)) {
    return(invisible(TRUE))
  }
  es_check(stats::quantile(abs(v), 0.99, names = FALSE) <= 1,
    sprintf(
      "Column `%s` (`%s`) looks like it is in percent (99th percentile of |x| is above 1, i.e. above 100%%).",
      col, arg
    ),
    type = "return_scale",
    fix = "eventstudyfin expects simple returns in decimal units (0.01 = 1%). Divide by 100 first."
  )
  es_check(all(v >= -1),
    sprintf("Column `%s` (`%s`) has values below -1. Simple returns cannot fall below -100%%.", col, arg),
    type = "return_scale",
    fix = "Supply simple decimal returns. Convert log returns with exp(r) - 1; divide percentages by 100."
  )
}

match_choice <- function(x, choices, arg) {
  es_check(is.character(x) && length(x) >= 1, sprintf("`%s` must be one of %s.", arg, fmt_vec(choices, 10)))
  es_check(x[1] %in% choices, sprintf("`%s = \"%s\"` is not a valid option.", arg, x[1]),
    fix = sprintf("Use one of %s.", fmt_vec(choices, 10))
  )
  x[1]
}

# ---------------------------------------------------------------------------
# Dates

as_date_strict <- function(x, col, arg) {
  if (inherits(x, "Date")) {
    return(x)
  }
  if (inherits(x, "POSIXt")) {
    return(posix_to_date(x))
  }
  es_check(is.character(x) || is.factor(x),
    sprintf("Column `%s` (`%s`) must be a Date (or ISO date string), not %s.", col, arg, class(x)[1]),
    type = "column_type",
    fix = "Convert with as.Date(), or use `event_time =` for data already in event time."
  )
  out <- suppressWarnings(as.Date(as.character(x), optional = TRUE))
  bad <- !is.na(x) & is.na(out)
  es_check(!any(bad),
    sprintf(
      "Column `%s` (`%s`) could not be parsed as dates, e.g. %s.", col, arg,
      fmt_vec(unique(x[bad]), 3)
    ),
    type = "column_type", fix = "Convert to Date first, e.g. `as.Date(x, format = \"%Y-%m-%d\")`."
  )
  out
}

# Calendar date of a date-time in its own time zone, not UTC:
# an announcement at 21:00 New York time on 2 March is a 2 March event.
posix_tz <- function(x) {
  tz <- attr(as.POSIXct(x), "tzone")
  if (is.null(tz) || !nzchar(tz[1])) "" else tz[1]
}
posix_to_date <- function(x) as.Date(format(as.POSIXct(x), "%Y-%m-%d", tz = posix_tz(x)))

# match() on two Dates compares them as text, about 75 times slower than
# comparing day numbers. floor() keeps the text version's day granularity.
match_date <- function(x, table) {
  if (inherits(x, "Date") && inherits(table, "Date")) {
    match(floor(unclass(x)), floor(unclass(table)))
  } else {
    match(x, table)
  }
}

# do.call(rbind, x) on many data frames is slow. When every piece has the
# same plain columns in the same order, join column by column instead.
rbind_frames <- function(x) {
  x <- x[!vapply(x, is.null, NA)]
  if (length(x) < 2) return(if (length(x)) x[[1]])
  cols <- function(d) vapply(d, function(v) if (is.atomic(v) && is.null(dim(v))) class(v)[1] else NA_character_, "")
  cls <- cols(x[[1]])
  if (anyNA(cls) || !all(vapply(x, function(d) identical(cols(d), cls), NA))) return(do.call(rbind, x))
  list2DF(lapply(stats::setNames(nm = names(cls)), function(n) unname(do.call(c, unname(lapply(x, `[[`, n))))))
}

# ---------------------------------------------------------------------------
# Inference helpers

p_value <- function(stat, distribution, df = NA_real_, alternative = "two.sided") {
  cdf <- if (distribution == "t") function(q) stats::pt(q, df) else stats::pnorm
  switch(alternative,
    two.sided = 2 * cdf(-abs(stat)),
    greater = 1 - cdf(stat),
    less = cdf(stat)
  )
}

# *** p < 0.01, ** p < 0.05, * p < 0.10
sig_stars <- function(p) {
  s <- as.character(cut(p, c(-Inf, 0.01, 0.05, 0.10, Inf), c("***", "**", "*", ""), right = FALSE))
  s[is.na(s)] <- ""
  s
}

# ---------------------------------------------------------------------------
# Registries for models, tests and sources share one implementation.
# `builtins` is a named list of constructors; built-in names are protected.

registry_add <- function(slot, obj, cls, builtins, overwrite, fix) {
  es_check(inherits(obj, cls), sprintf("Expected an `%s` object.", cls), type = "registry", fix = fix)
  es_check(!obj$name %in% names(builtins),
    sprintf("`%s` is a built-in name and cannot be replaced.", obj$name),
    type = "registry", fix = "Choose a different `name`."
  )
  es_check(overwrite || !obj$name %in% names(.es_registry[[slot]]),
    sprintf("`%s` is already registered.", obj$name),
    type = "registry", fix = "Use `overwrite = TRUE` or a different name."
  )
  .es_registry[[slot]][[obj$name]] <- obj
  invisible(obj)
}

registry_get <- function(slot, x, cls, builtins, what) {
  if (inherits(x, cls)) {
    return(x)
  }
  known <- c(names(builtins), names(.es_registry[[slot]]))
  es_check(is.character(x) && length(x) == 1,
    sprintf("`%s` must be a name or an `%s` object.", what, cls),
    type = what
  )
  es_check(x %in% known, sprintf("Unknown %s `%s`.", what, x),
    type = what,
    fix = if (length(known)) {
      sprintf("Use one of %s, or pass an `%s` object.", fmt_vec(known, 12), cls)
    } else {
      sprintf("Nothing is registered; load the adapter package or pass an `%s` object.", cls)
    }
  )
  if (x %in% names(builtins)) builtins[[x]]() else .es_registry[[slot]][[x]]
}
