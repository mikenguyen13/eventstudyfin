#' The eventstudyfin input contract
#'
#' eventstudyfin separates **data access** from **estimation**. Anything that
#' produces data in the shape described here (a CSV reader, a database
#' query, a data provider's own adapter package) can feed the estimation
#' engine, either directly through [es_data()] or as an [es_source()]
#' adapter passed to `es_data(source = )`.
#'
#' The contract has three tables. Column names below are the **canonical
#' names**; when you call [es_data()] yourself you may use any names and map
#' them with its arguments, but adapters must return canonical names.
#'
#' * `returns` (required): one row per security and trading date.
#'   `firm` (character id), `date` (Date), `ret` (numeric simple return in
#'   decimals, 0.01 = 1%, missing allowed). May also carry role columns.
#' * `events` (required for calendar data): one row per event. `firm`,
#'   `event_date` (Date), optional unique `event_id`; any other columns are
#'   event covariates and are passed through to [es_car()] / [es_bhar()].
#' * `market_data` (optional): one row per trading date. `date` plus numeric
#'   role columns: `market` (total market return), `rf`, and factors
#'   `mktrf`, `smb`, `hml`, `rmw`, `cma`, `umd`, or any other numeric factor
#'   column (its name becomes the role name).
#'
#' All returns are simple, decimal, and per trading period. Dates are
#' trading dates in the provider's exchange calendar; the trading calendar
#' is the set of `market_data` dates with a non-missing `market` value.
#'
#' The contract is versioned by [es_contract_version()] using semantic
#' versioning: adding optional columns is a minor change; renaming or
#' removing columns, or changing types or units, is a major change.
#'
#' @return `es_contract()` returns a tibble with one row per column:
#'   `table`, `column`, `type`, `required`, `description`.
#' @family contract
#' @export
#' @examples
#' es_contract()
#' es_contract_version()
es_contract <- function() {
  tibble::tribble(
    ~table, ~column, ~type, ~required, ~description,
    "returns", "firm", "character", TRUE, "Security identifier.",
    "returns", "date", "Date", TRUE, "Trading date.",
    "returns", "ret", "double", TRUE, "Simple return in decimals (0.01 = 1%); NA if not traded.",
    "events", "firm", "character", TRUE, "Security identifier matching returns$firm.",
    "events", "event_date", "Date", TRUE, "Event (announcement) date; rolled to a trading day.",
    "events", "event_id", "character", FALSE, "Unique event id; default '<firm>_<event_date>'.",
    "events", "<other>", "any", FALSE, "Event covariates, passed through to CAR/BHAR output.",
    "market_data", "date", "Date", TRUE, "Trading date (defines the trading calendar).",
    "market_data", "market", "double", FALSE, "Total market return (role `market`).",
    "market_data", "rf", "double", FALSE, "Risk-free rate per period (role `rf`).",
    "market_data", "mktrf", "double", FALSE, "Market excess return; derived as market - rf if absent.",
    "market_data", "smb", "double", FALSE, "Size factor.",
    "market_data", "hml", "double", FALSE, "Value factor.",
    "market_data", "rmw", "double", FALSE, "Profitability factor.",
    "market_data", "cma", "double", FALSE, "Investment factor.",
    "market_data", "umd", "double", FALSE, "Momentum factor.",
    "market_data", "<other>", "double", FALSE, "Any other factor; its column name is its role."
  )
}

#' @rdname es_contract
#' @export
es_contract_version <- function() "1.0.0"

#' Validate a table against the input contract
#'
#' Checks a `returns`, `events` or `market_data` table for the canonical
#' columns, types and units of [es_contract()], raising the same classed,
#' actionable errors as [es_data()]. Adapter authors can call it in their
#' own tests; [es_data()] calls it on everything an [es_source()] returns.
#'
#' @param x A data frame.
#' @param table Which contract table `x` should satisfy.
#' @return `x` as a tibble, invisibly, if valid; otherwise an error of class
#'   `eventstudyfin_error`.
#' @family contract
#' @export
#' @examples
#' es_validate(sim_events, "events")
#' es_validate(data.frame(date = sim_factors$date, market = sim_factors$mkt),
#'             "market_data")
#' try(es_validate(data.frame(firm = "A", ret = 1.5), "returns"))
es_validate <- function(x, table = c("returns", "events", "market_data")) {
  table <- match_choice(table, c("returns", "events", "market_data"), "table")
  check_data_frame(x, table)
  need <- switch(table,
                 returns = c(firm = "firm", date = "date", ret = "ret"),
                 events = c(firm = "firm", event_date = "event_date"),
                 market_data = c(date = "date"))
  check_columns(x, need, table)
  if ("firm" %in% need && anyNA(x$firm)) {
    es_abort(sprintf("`%s$firm` has missing ids.", table), type = "missing_value",
             fix = "Every row needs a security id.")
  }
  date_col <- if (table == "events") "event_date" else "date"
  d <- as_date_strict(x[[date_col]], date_col, date_col)
  if (anyNA(d)) {
    es_abort(sprintf("`%s$%s` has missing dates.", table, date_col), type = "missing_value",
             fix = "Remove rows without a date.")
  }
  if (table == "returns") {
    check_numeric_col(x$ret, "ret", "ret")
    check_return_scale(x$ret, "ret", "ret")
    key <- match(as.character(x$firm), unique(as.character(x$firm))) * 1e6 + as.numeric(d)
    if (anyDuplicated(key)) {
      es_abort("`returns` has duplicated firm-date rows.", type = "duplicate",
               fix = "Keep one return per firm and date.")
    }
  }
  if (table == "events" && "event_id" %in% names(x)) {
    if (anyNA(x$event_id) || anyDuplicated(x$event_id)) {
      es_abort("`events$event_id` must be unique and non-missing.", type = "duplicate",
               fix = "Make the event id unique, e.g. paste firm and date.")
    }
  }
  if (table == "market_data") {
    if (anyDuplicated(d)) {
      es_abort("`market_data` has duplicated dates.", type = "duplicate",
               fix = "Keep one row per trading date.")
    }
    for (r in contract_roles(x)) {
      check_numeric_col(x[[r]], r, r)
      check_return_scale(x[[r]], r, r)
    }
  }
  invisible(tibble::as_tibble(x))
}

# Role columns in a canonical market_data / returns table.
contract_roles <- function(x, returns = FALSE) {
  cand <- setdiff(names(x), c("date", "firm", "ret", "event_date", "event_id"))
  if (returns) cand <- intersect(cand, builtin_roles)
  cand[vapply(cand, function(n) is.numeric(x[[n]]), logical(1))]
}

#' Data-source adapters
#'
#' An `es_source` wraps a function that fetches data in the shape of the
#' input contract ([es_contract()]). Pass it to `es_data(source = )` and the
#' estimation engine never needs to know where the data came from. A data
#' provider can ship adapters in its own package, built only on
#' `es_source()`, without forking eventstudyfin.
#'
#' The `fetch` function is called as `fetch(events = events, ...)`, where
#' `events` is whatever the user passed to `es_data(events = )` (possibly
#' `NULL`, e.g. when the source itself defines the events) and `...` are the
#' `source_args`. It must return a list with
#' \describe{
#'   \item{returns}{required, contract table `returns`;}
#'   \item{events}{required, contract table `events`;}
#'   \item{market_data}{optional, contract table `market_data`.}
#' }
#' All three are validated with [es_validate()] before use.
#'
#' Credentials and connections belong to the adapter (or to arguments the
#' user passes through `source_args`); eventstudyfin never stores them.
#'
#' @param name Short unique name.
#' @param fetch `function(events = NULL, ...)`, see Details.
#' @param label Human-readable label.
#' @param description One-paragraph description (shown by
#'   [es_list_sources()]).
#' @param version Adapter version string.
#' @param contract Contract version the adapter targets; must share the
#'   major version of [es_contract_version()].
#' @return An object of class `es_source`.
#' @family contract
#' @export
#' @examples
#' # A minimal adapter around in-memory tables
#' src <- es_source("demo", fetch = function(events = NULL, ...) {
#'   list(returns = sim_returns[c("firm", "date", "ret")],
#'        events = if (is.null(events)) sim_events else events,
#'        market_data = data.frame(date = sim_factors$date, market = sim_factors$mkt))
#' })
#' d <- es_data(source = src)
#' d
es_source <- function(name, fetch, label = name, description = "",
                      version = "0.0.0", contract = es_contract_version()) {
  check_string(name, "name")
  if (!is.function(fetch)) {
    es_abort("`fetch` must be a function(events = NULL, ...).", type = "source",
             fix = "See ?es_source for the required return value.")
  }
  major <- function(v) strsplit(as.character(v), ".", fixed = TRUE)[[1]][1]
  if (!identical(major(contract), major(es_contract_version()))) {
    es_abort(sprintf("Source `%s` targets contract %s, but this eventstudyfin implements contract %s.",
                     name, contract, es_contract_version()),
             type = "source", fix = "Update the adapter or eventstudyfin so their major contract versions match.")
  }
  structure(list(name = name, label = label, fetch = fetch, description = description,
                 version = version, contract = contract),
            class = "es_source")
}

#' @export
print.es_source <- function(x, ...) {
  cat(sprintf("<es_source> %s: %s (version %s, contract %s)\n", x$name, x$label,
              x$version, x$contract))
  if (nzchar(x$description)) cat(sprintf("  %s\n", x$description))
  invisible(x)
}

#' @rdname es_source
#' @param source An `es_source` object.
#' @param overwrite Replace an existing registration of the same name?
#' @export
es_register_source <- function(source, overwrite = FALSE) {
  if (!inherits(source, "es_source")) {
    es_abort("`source` must be an es_source object.", type = "source",
             fix = "Create one with es_source().")
  }
  if (!overwrite && source$name %in% names(.es_registry$sources)) {
    es_abort(sprintf("A source named `%s` is already registered.", source$name),
             type = "registry", fix = "Use `overwrite = TRUE` or a different name.")
  }
  .es_registry$sources[[source$name]] <- source
  invisible(source)
}

#' @rdname es_source
#' @export
es_list_sources <- function() {
  s <- .es_registry$sources
  tibble::tibble(
    name = vapply(s, `[[`, "", "name"),
    label = vapply(s, `[[`, "", "label"),
    version = vapply(s, `[[`, "", "version"),
    contract = vapply(s, `[[`, "", "contract"),
    description = vapply(s, `[[`, "", "description")
  )
}

resolve_source <- function(source) {
  if (inherits(source, "es_source")) return(source)
  if (is.character(source) && length(source) == 1) {
    if (source %in% names(.es_registry$sources)) return(.es_registry$sources[[source]])
    es_abort(sprintf("Unknown data source `%s`.", source), type = "source",
             fix = if (length(.es_registry$sources))
               sprintf("Registered sources: %s.", fmt_vec(names(.es_registry$sources)))
             else "No sources are registered; load the adapter package or pass an es_source object.")
  }
  es_abort("`source` must be a source name or an es_source object.", type = "source")
}

# Fetch from a source and return validated canonical tables.
fetch_source <- function(source, events, source_args) {
  src <- resolve_source(source)
  res <- tryCatch(do.call(src$fetch, c(list(events = events), source_args)),
                  eventstudyfin_error = function(e) stop(e),
                  error = function(e) {
                    es_abort(sprintf("Data source `%s` failed: %s", src$name, conditionMessage(e)),
                             type = "source", fix = "Check the arguments passed via `source_args`.")
                  })
  if (!is.list(res) || is.data.frame(res) || is.null(res$returns) || is.null(res$events)) {
    es_abort(sprintf("Data source `%s` must return a list with `returns` and `events`.", src$name),
             type = "source", fix = "See ?es_source for the required return value.")
  }
  es_validate(res$returns, "returns")
  es_validate(res$events, "events")
  if (!is.null(res$market_data)) es_validate(res$market_data, "market_data")
  res$source <- src
  res
}
