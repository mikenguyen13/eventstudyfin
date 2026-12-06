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
#' es_validate(
#'   data.frame(date = sim_factors$date, market = sim_factors$mkt),
#'   "market_data"
#' )
#' try(es_validate(data.frame(firm = "A", ret = 1.5), "returns"))
es_validate <- function(x, table = c("returns", "events", "market_data")) {
  table <- match_choice(table, c("returns", "events", "market_data"), "table")
  check_data_frame(x, table)
  need <- switch(table,
    returns = c(firm = "firm", date = "date", ret = "ret"),
    events = c(firm = "firm", event_date = "event_date"),
    market_data = c(date = "date")
  )
  check_columns(x, need, table)
  es_check(!"firm" %in% need || !anyNA(x$firm), sprintf("`%s$firm` has missing ids.", table),
    type = "missing_value", fix = "Every row needs a security id."
  )
  date_col <- if (table == "events") "event_date" else "date"
  d <- as_date_strict(x[[date_col]], date_col, date_col)
  es_check(!anyNA(d), sprintf("`%s$%s` has missing dates.", table, date_col),
    type = "missing_value", fix = "Remove rows without a date."
  )
  if (table == "returns") {
    check_numeric_col(x$ret, "ret", "ret")
    check_return_scale(x$ret, "ret", "ret")
    es_check(!anyDuplicated(match(x$firm, unique(x$firm)) * 1e6 + as.numeric(d)),
      "`returns` has duplicated firm-date rows.",
      type = "duplicate",
      fix = "Keep one return per firm and date."
    )
  }
  if (table == "events" && "event_id" %in% names(x)) {
    es_check(!anyNA(x$event_id) && !anyDuplicated(x$event_id),
      "`events$event_id` must be unique and non-missing.",
      type = "duplicate",
      fix = "Make the event id unique, e.g. paste firm and date."
    )
  }
  if (table == "market_data") {
    es_check(!anyDuplicated(d), "`market_data` has duplicated dates.",
      type = "duplicate",
      fix = "Keep one row per trading date."
    )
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
#'   list(
#'     returns = sim_returns[c("firm", "date", "ret")],
#'     events = if (is.null(events)) sim_events else events,
#'     market_data = data.frame(
#'       date = sim_factors$date,
#'       market = sim_factors$mkt
#'     )
#'   )
#' })
#' d <- es_data(source = src)
#' d
es_source <- function(name, fetch, label = name, description = "",
                      version = "0.0.0", contract = es_contract_version()) {
  check_string(name, "name")
  es_check(is.function(fetch), "`fetch` must be a function(events = NULL, ...).",
    type = "source",
    fix = "See ?es_source for the required return value."
  )
  # Semantic versioning: only a different major version breaks the contract.
  major <- function(v) sub("[.].*$", "", v)
  es_check(major(contract) == major(es_contract_version()),
    sprintf(
      "Source `%s` targets contract %s, but this eventstudyfin implements contract %s.",
      name, contract, es_contract_version()
    ),
    type = "source", fix = "Update the adapter or eventstudyfin so their major contract versions match."
  )
  structure(
    list(
      name = name, label = label, fetch = fetch, description = description,
      version = version, contract = contract
    ),
    class = "es_source"
  )
}

#' @export
print.es_source <- function(x, ...) {
  cat(sprintf(
    "<es_source> %s: %s (version %s, contract %s)\n", x$name, x$label,
    x$version, x$contract
  ))
  if (nzchar(x$description)) cat(sprintf("  %s\n", x$description))
  invisible(x)
}

#' @rdname es_source
#' @param source An `es_source` object.
#' @param overwrite Replace an existing registration of the same name?
#' @export
es_register_source <- function(source, overwrite = FALSE) {
  registry_add("sources", source, "es_source", list(), overwrite, fix = "Create one with es_source().")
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

resolve_source <- function(source) registry_get("sources", source, "es_source", list(), "source")

#' Check a data-source adapter against the input contract
#'
#' A conformance kit for adapter authors: runs an [es_source()] (or a
#' registered source name) and checks, one by one, that its output meets
#' the input contract and goes through [es_data()]. Use it in the adapter
#' package's tests, with small `events` and offline `source_args` (for
#' example a fixture file or a mocked connection):
#'
#' ```
#' test_that("adapter conforms", expect_no_error(es_check_source(my_source, strict = TRUE)))
#' ```
#'
#' Checks, in order: the object is an `es_source` with a compatible
#' contract version; `fetch()` runs; it returns a list with `returns` and
#' `events`; each table passes [es_validate()]; ids are character (not
#' factors) and dates are `Date`; every event firm has returns; event dates
#' fall inside the return history; `market_data`, when supplied, has a
#' `market` column covering the return dates; given `events`, the source
#' returns no firms beyond them; and `es_data(source = )` builds. If one of
#' the first three fails, the rest are skipped.
#'
#' @param source An `es_source` object or the name of a registered source.
#' @param events Optional `events` passed to `fetch()`.
#' @param source_args List of further arguments for `fetch()`.
#' @param strict If `TRUE`, raise an error listing the failed checks.
#' @return An object of class `es_source_check`: a tibble with columns
#'   `check`, `status` (`"pass"`, `"fail"`, `"skip"`) and `message`,
#'   returned invisibly when `strict = TRUE` and every check passes.
#' @family contract
#' @export
#' @examples
#' src <- es_source("demo", fetch = function(events = NULL, ...) {
#'   list(
#'     returns = sim_returns[c("firm", "date", "ret")],
#'     events = if (is.null(events)) sim_events else events,
#'     market_data = data.frame(date = sim_factors$date, market = sim_factors$mkt)
#'   )
#' })
#' es_check_source(src)
es_check_source <- function(source, events = NULL, source_args = list(), strict = FALSE) {
  es_check(is.list(source_args), "`source_args` must be a list.", type = "source")
  state <- new.env()
  state$rows <- list()
  state$failed <- FALSE
  # Run one check; the first three gate the rest, which need fetched tables.
  chk <- function(name, expr, gate = FALSE) {
    if (state$failed) {
      state$rows[[length(state$rows) + 1]] <- c(name, "skip", "skipped after an earlier failure")
      return(invisible(NULL))
    }
    msg <- tryCatch(
      {
        res <- force(expr)
        if (isTRUE(res)) "" else if (is.character(res)) res else "check returned FALSE"
      },
      error = function(e) conditionMessage(e)
    )
    state$rows[[length(state$rows) + 1]] <- c(name, if (nzchar(msg)) "fail" else "pass", msg)
    if (gate && nzchar(msg)) state$failed <- TRUE
  }
  src <- NULL
  res <- NULL
  chk("is an es_source with a compatible contract",
    {
      src <- if (is.character(source)) resolve_source(source) else source
      if (!inherits(src, "es_source")) stop("not an es_source object") else TRUE
    },
    gate = TRUE
  )
  chk("fetch() runs",
    {
      res <- do.call(src$fetch, c(list(events = events), source_args))
      TRUE
    },
    gate = TRUE
  )
  chk("returns a list with `returns` and `events`",
    is.list(res) && !is.data.frame(res) && !is.null(res$returns) && !is.null(res$events),
    gate = TRUE
  )
  for (tb in c("returns", "events", "market_data")) {
    chk(
      sprintf("`%s` meets the contract", tb),
      is.null(res[[tb]]) && tb == "market_data" || {
        es_validate(res[[tb]], tb)
        TRUE
      }
    )
  }
  chk("ids are character and dates are Date", {
    bad <- c(
      if (!is.character(res$returns$firm)) "returns$firm",
      if (!is.character(res$events$firm)) "events$firm",
      if (!inherits(res$returns$date, "Date")) "returns$date",
      if (!inherits(res$events$event_date, "Date")) "events$event_date",
      if (!is.null(res$market_data) && !inherits(res$market_data$date, "Date")) "market_data$date"
    )
    if (length(bad)) sprintf("wrong type: %s", paste(bad, collapse = ", ")) else TRUE
  })
  chk("every event firm has returns", {
    miss <- setdiff(res$events$firm, res$returns$firm)
    if (length(miss)) sprintf("no returns for %s", fmt_vec(utils::head(miss, 5))) else TRUE
  })
  chk("event dates fall inside the return history", {
    rg <- range(res$returns$date)
    out <- sum(res$events$event_date < rg[1] | res$events$event_date > rg[2])
    if (out) sprintf("%d event date%s outside %s to %s", out, plural(out), rg[1], rg[2]) else TRUE
  })
  chk("`market_data` has `market` covering the return dates", {
    md <- res$market_data
    if (is.null(md)) {
      TRUE
    } else if (!"market" %in% names(md)) {
      "no `market` column"
    } else {
      gap <- setdiff(unique(res$returns$date), md$date[!is.na(md$market)])
      if (length(gap)) sprintf("%d return date%s without a market return", length(gap), plural(length(gap))) else TRUE
    }
  })
  chk("honours the `events` it is given", {
    if (is.null(events)) {
      TRUE
    } else {
      extra <- setdiff(res$events$firm, events$firm)
      if (length(extra)) {
        sprintf("returned events for firms not asked for: %s", fmt_vec(utils::head(extra, 5)))
      } else {
        TRUE
      }
    }
  })
  chk("es_data(source = ) builds", {
    es_data(source = src, events = events, source_args = source_args, quiet = TRUE)
    TRUE
  })
  out <- tibble::as_tibble(stats::setNames(
    as.data.frame(do.call(rbind, state$rows), stringsAsFactors = FALSE),
    c("check", "status", "message")
  ))
  class(out) <- c("es_source_check", class(out))
  if (strict) {
    bad <- out$check[out$status == "fail"]
    es_check(!length(bad), sprintf(
      "Source fails %d contract check%s: %s.", length(bad), plural(length(bad)),
      paste(sprintf("%s (%s)", bad, out$message[out$status == "fail"]),
        collapse = "; "
      )
    ),
    type = "source", fix = "See ?es_contract and ?es_source."
    )
    return(invisible(out))
  }
  out
}

#' @export
print.es_source_check <- function(x, ...) {
  n <- table(factor(x$status, c("pass", "fail", "skip")))
  cat(sprintf("<es_source_check> %d passed, %d failed, %d skipped\n", n[["pass"]], n[["fail"]], n[["skip"]]))
  mark <- c(pass = "ok  ", fail = "FAIL", skip = "skip")
  for (i in seq_len(nrow(x))) {
    cat(sprintf(
      "  [%s] %s%s\n", mark[[x$status[i]]], x$check[i],
      if (nzchar(x$message[i]) && x$status[i] != "skip") paste0(": ", x$message[i]) else ""
    ))
  }
  invisible(x)
}

# Fetch from a source and return validated canonical tables. Adapter
# failures are rethrown as eventstudyfin_error_source naming the adapter.
fetch_source <- function(source, events, source_args) {
  src <- resolve_source(source)
  res <- tryCatch(do.call(src$fetch, c(list(events = events), source_args)),
    eventstudyfin_error = function(e) stop(e),
    error = function(e) {
      es_abort(sprintf("Data source `%s` failed: %s", src$name, conditionMessage(e)),
        type = "source", fix = "Check the arguments passed via `source_args`."
      )
    }
  )
  es_check(is.list(res) && !is.data.frame(res) && !is.null(res$returns) && !is.null(res$events),
    sprintf("Data source `%s` must return a list with `returns` and `events`.", src$name),
    type = "source", fix = "See ?es_source for the required return value."
  )
  es_validate(res$returns, "returns")
  es_validate(res$events, "events")
  if (!is.null(res$market_data)) es_validate(res$market_data, "market_data")
  res$source <- src
  res
}
