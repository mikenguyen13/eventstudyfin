#' Exchange profiles
#'
#' An exchange profile holds the market conventions an event study depends
#' on, keyed by the exchange's ISO 10383 market identifier code (MIC):
#' country (ISO 3166-1 alpha-2), currency (ISO 4217), time zone (IANA),
#' trading hours, settlement cycle, daily price limits, main indices and the
#' Yahoo Finance tickers. Functions that need a market rule take an
#' `exchange` argument and read it from here, so the same code runs on any
#' exchange: [es_limit_hits()] reads the price limit in force on each date,
#' [es_source_yahoo()] the index and ticker suffix, and
#' [es_source_tables()] the market index and the index symbols to keep out
#' of stock returns.
#'
#' `es_exchange()` returns one profile by MIC or acronym (`"XSTC"` or
#' `"HOSE"`, any case); `es_exchanges()` lists the built-in and registered
#' profiles with their current rules. Every built-in value cites a source
#' (`es_exchange(x)$sources`); a value that could not be verified is `NA`.
#' Rules change, so check them against your sample period, and correct or
#' add an exchange with [es_exchange_profile()] and
#' [es_register_exchange()].
#'
#' @param x A MIC or acronym, or an `es_exchange` object (returned as is).
#' @param country Optional ISO 3166-1 alpha-2 codes to filter by.
#' @return `es_exchange()`: an `es_exchange` object. `es_exchanges()`: a
#'   tibble with one row per exchange and the rules in force today.
#' @family exchanges
#' @export
#' @examples
#' es_exchange("HOSE")
#' es_exchanges(country = c("VN", "US"))
es_exchange <- function(x) {
  if (inherits(x, "es_exchange")) {
    return(x)
  }
  check_string(x, "exchange")
  mic <- exchange_aliases()[toupper(x)]
  es_check(!is.na(mic), sprintf("Unknown exchange `%s`.", x),
    type = "exchange",
    fix = "Use a MIC or acronym from es_exchanges(), or build one with es_exchange_profile()."
  )
  .es_registry$exchanges[[mic]] %||% builtin_exchanges()[[mic]]()
}

#' @rdname es_exchange
#' @export
es_exchanges <- function(country = NULL) {
  ex <- lapply(names(exchange_aliases_by_mic()), es_exchange)
  today <- Sys.Date()
  out <- tibble::tibble(
    mic = vapply(ex, `[[`, "", "mic"),
    acronym = vapply(ex, function(e) e$acronym[1] %||% NA_character_, ""),
    name = vapply(ex, `[[`, "", "name"),
    country = vapply(ex, `[[`, "", "country"),
    currency = vapply(ex, `[[`, "", "currency"),
    tz = vapply(ex, `[[`, "", "tz"),
    open = vapply(ex, `[[`, "", "open"),
    close = vapply(ex, `[[`, "", "close"),
    settlement = vapply(ex, function(e) as.integer(rule_at(e$settlement, "days", today)), 1L),
    limit_type = vapply(ex, `[[`, "", "limit_type"),
    limit = vapply(ex, function(e) exchange_limit(e, today), 1),
    index = vapply(ex, `[[`, "", "index"),
    index_symbol = vapply(ex, function(e) e$index_symbols[1] %||% NA_character_, ""),
    yahoo_index = vapply(ex, `[[`, "", "yahoo_index"),
    yahoo_suffix = vapply(ex, `[[`, "", "yahoo_suffix")
  )
  if (!is.null(country)) out <- out[out$country %in% toupper(country), , drop = FALSE]
  out[order(out$country, out$mic), , drop = FALSE]
}

#' Create, register and check an exchange profile
#'
#' `es_exchange_profile()` builds an `es_exchange` object for a market the
#' package does not cover, or to correct a built-in one for your own work.
#' `es_register_exchange()` makes it available by MIC and acronym for the
#' session, replacing a built-in profile of the same MIC if `overwrite =
#' TRUE`; an adapter package can register its exchanges in `.onLoad()`.
#' [es_unregister()] with `what = "exchange"` removes it.
#' `es_check_exchange()` is the conformance kit: it checks codes and formats
#' against the ISO and IANA standards, that rules are dated and in range,
#' and that every rule cites a source. Run it in the tests of any profile
#' you contribute.
#'
#' @param mic ISO 10383 MIC of the equity market: the segment MIC where the
#'   operator runs several markets (`"XTKS"` for the Tokyo Stock Exchange,
#'   operated under `"XJPX"`), else the operating MIC (`"XSTC"`).
#' @param name Exchange name.
#' @param country ISO 3166-1 alpha-2 country code.
#' @param currency ISO 4217 code of the trading currency.
#' @param tz IANA time zone, e.g. `"Asia/Ho_Chi_Minh"`; see [OlsonNames()].
#' @param open,close Local regular-session open and closing-price times,
#'   `"HH:MM"`.
#' @param acronym Other names the exchange is known by (any case), e.g.
#'   `"HOSE"`.
#' @param settlement Settlement cycle: data frame with `from` (date the
#'   cycle took effect; `NA` if unknown, then it is taken to apply to all
#'   earlier dates) and `days` (n in T+n).
#' @param limit_type `"none"` (no daily price limit), `"flat"` (one
#'   percentage limit, in `limits`) or `"tiered"` (limits by price level or
#'   security; pass them to [es_limit_hits()] yourself).
#' @param limits Daily price limits for `limit_type = "flat"`: data frame
#'   with `from`, `limit` (decimal, 0.07 = 7%) and optionally `board`
#'   (default `"main"`).
#' @param index Name of the main index, e.g. `"VN-Index"`.
#' @param index_symbols Symbols that local data vendors use for the main
#'   indices in price tables, e.g. `c("VNINDEX", "VN30")`; the first is the
#'   default market of [es_source_tables()].
#' @param yahoo_index,yahoo_suffix Yahoo Finance index ticker and stock
#'   ticker suffix (`""` if tickers carry none, `NA` if unknown).
#' @param sources Named character vector of source URLs: `identity`, and
#'   `hours`, `settlement`, `limits`, `index`, `index_symbols`, `yahoo` for
#'   the rules given.
#' @param notes Free text.
#' @return `es_exchange_profile()`: an `es_exchange` object.
#'   `es_check_exchange()`: an `es_exchange_check` tibble with columns
#'   `check`, `status` and `message`.
#' @family exchanges
#' @export
#' @examples
#' bvc <- es_exchange_profile(
#'   mic = "XBOG", name = "Bolsa de Valores de Colombia", country = "CO",
#'   currency = "COP", tz = "America/Bogota", acronym = "BVC",
#'   sources = c(identity = "https://www.iso20022.org/market-identifier-codes")
#' )
#' es_check_exchange(bvc)
es_exchange_profile <- function(mic, name, country, currency, tz, open = NA_character_, close = NA_character_,
                                acronym = character(), settlement = NULL, limit_type = NA_character_,
                                limits = NULL, index = NA_character_, index_symbols = character(),
                                yahoo_index = NA_character_, yahoo_suffix = NA_character_,
                                sources = character(), notes = "") {
  for (a in c("mic", "name", "country", "currency", "tz")) check_string(get(a), a)
  rule_table <- function(x, cols, arg) {
    if (is.null(x)) {
      return(NULL)
    }
    check_data_frame(x, arg)
    check_columns(x, stats::setNames(cols, cols), arg)
    x$from <- as_date_strict(x$from, "from", arg)
    if ("board" %in% cols || arg == "limits") x$board <- x$board %||% "main"
    x <- x[order(x$from, na.last = FALSE), , drop = FALSE]
    rownames(x) <- NULL
    x
  }
  structure(
    list(
      mic = toupper(mic), name = name, country = toupper(country), currency = toupper(currency), tz = tz,
      open = as.character(open), close = as.character(close), acronym = as.character(acronym),
      settlement = rule_table(settlement, c("from", "days"), "settlement"),
      limit_type = as.character(limit_type),
      limits = rule_table(limits, c("from", "limit"), "limits"),
      index = as.character(index), index_symbols = as.character(index_symbols),
      yahoo_index = as.character(yahoo_index),
      yahoo_suffix = as.character(yahoo_suffix), sources = sources, notes = notes
    ),
    class = "es_exchange"
  )
}

#' @export
print.es_exchange <- function(x, ...) {
  today <- Sys.Date()
  lim <- exchange_limit(x, today)
  alias <- if (length(x$acronym)) paste0(" (", x$acronym[1], ")") else ""
  cat(sprintf("<es_exchange> %s%s: %s\n", x$mic, alias, x$name))
  cat(sprintf("  %s, %s, %s, %s-%s local\n", x$country, x$currency, x$tz, x$open, x$close))
  cat(sprintf(
    "  Settlement T+%s; price limit %s\n", rule_at(x$settlement, "days", today),
    if (is.na(lim)) x$limit_type else sprintf("%g%%", 100 * lim)
  ))
  if (!is.na(x$index) || length(x$index_symbols)) {
    syms <- if (length(x$index_symbols)) sprintf(" (symbols %s)", paste(x$index_symbols, collapse = ", ")) else ""
    cat(sprintf("  Index: %s%s\n", x$index, syms))
  }
  yahoo <- c(
    if (!is.na(x$yahoo_index)) paste("index", x$yahoo_index),
    if (!is.na(x$yahoo_suffix)) sprintf("suffix \"%s\"", x$yahoo_suffix)
  )
  if (length(yahoo)) cat(sprintf("  Yahoo: %s\n", paste(yahoo, collapse = ", ")))
  invisible(x)
}

#' @rdname es_exchange_profile
#' @param exchange An `es_exchange` object.
#' @param overwrite Replace an existing registration of the same MIC?
#' @export
es_register_exchange <- function(exchange, overwrite = FALSE) {
  es_check(inherits(exchange, "es_exchange"), "Expected an `es_exchange` object.",
    type = "registry", fix = "Create one with es_exchange_profile()."
  )
  known <- c(names(builtin_exchanges()), names(.es_registry$exchanges))
  es_check(overwrite || !exchange$mic %in% known, sprintf("Exchange `%s` already exists.", exchange$mic),
    type = "registry", fix = "Use `overwrite = TRUE` to replace it for this session."
  )
  .es_registry$exchanges[[exchange$mic]] <- exchange
  invisible(exchange)
}

#' @rdname es_exchange_profile
#' @param strict If `TRUE`, raise an error listing the failed checks.
#' @export
es_check_exchange <- function(exchange, strict = FALSE) {
  x <- exchange
  url <- function(k) is.character(x$sources[k]) && !is.na(x$sources[k]) && grepl("^https?://", x$sources[k])
  hhmm <- function(t) is.na(t) || grepl("^([01][0-9]|2[0-3]):[0-5][0-9]$", t)
  dated <- function(r, cols) {
    is.null(r) || (all(cols %in% names(r)) && !anyDuplicated(r[intersect(c("from", "board"), names(r))]))
  }
  flat_ok <- function(r) {
    !is.null(r) && nrow(r) > 0 && dated(r, c("from", "limit")) && all(r$limit > 0 & r$limit < 1)
  }
  checks <- list(
    "is an es_exchange" = inherits(x, "es_exchange"),
    "MIC is four letters or digits (ISO 10383)" = grepl("^[A-Z0-9]{4}$", x$mic),
    "country is ISO 3166-1 alpha-2" = grepl("^[A-Z]{2}$", x$country),
    "currency is ISO 4217" = grepl("^[A-Z]{3}$", x$currency),
    "time zone is an IANA name" = x$tz %in% OlsonNames(),
    "open and close are HH:MM" = hhmm(x$open) && hhmm(x$close),
    "settlement is dated, T+n with n >= 0" = dated(x$settlement, c("from", "days")) &&
      (is.null(x$settlement) || all(x$settlement$days >= 0 & x$settlement$days == round(x$settlement$days))),
    "limit type is none, flat, tiered or NA" = is.na(x$limit_type) || x$limit_type %in% c("none", "flat", "tiered"),
    "flat limits are dated and between 0 and 1" = !identical(x$limit_type, "flat") || flat_ok(x$limits),
    "identity cites a source" = url("identity"),
    "hours cite a source" = (is.na(x$open) && is.na(x$close)) || url("hours"),
    "settlement cites a source" = is.null(x$settlement) || url("settlement"),
    "limits cite a source" = is.na(x$limit_type) || url("limits"),
    "index cites a source" = is.na(x$index) || url("index"),
    "index symbols cite a source" = !length(x$index_symbols) || url("index_symbols"),
    "Yahoo tickers cite a source" = (is.na(x$yahoo_index) && is.na(x$yahoo_suffix)) || url("yahoo")
  )
  ok <- vapply(checks, isTRUE, TRUE)
  out <- tibble::tibble(check = names(checks), status = ifelse(ok, "pass", "fail"), message = "")
  class(out) <- c("es_exchange_check", "es_source_check", class(out))
  if (strict) {
    es_check(all(ok), sprintf("Exchange profile fails: %s.", paste(names(checks)[!ok], collapse = "; ")),
      type = "exchange", fix = "See ?es_exchange_profile."
    )
    return(invisible(out))
  }
  out
}

# ---------------------------------------------------------------------------
# Built-in profiles come from data-raw/exchanges/*.csv (see data-raw/exchanges.R).

builtin_exchanges <- function() {
  tab <- exchange_data$exchanges
  stats::setNames(lapply(seq_len(nrow(tab)), function(i) function() exchange_from_row(tab[i, ])), tab$mic)
}

exchange_from_row <- function(r) {
  na <- function(x) if (is.na(x) || !nzchar(x)) NA_character_ else x
  split <- function(x) if (is.na(na(x))) character() else trimws(strsplit(x, ";", fixed = TRUE)[[1]])
  lim <- exchange_data$limits[exchange_data$limits$mic == r$mic, c("from", "limit", "board"), drop = FALSE]
  src <- c(
    identity = r$src_identity, hours = r$src_hours, settlement = r$src_settlement,
    limits = r$src_limits, index = r$src_index, index_symbols = r$src_index_symbols, yahoo = r$src_yahoo
  )
  src <- src[!is.na(src) & nzchar(src)]
  es_exchange_profile(
    mic = r$mic, name = r$name, country = r$country, currency = r$currency, tz = r$tz,
    open = na(r$open), close = na(r$close), acronym = split(r$acronym),
    settlement = if (!is.na(r$settlement)) data.frame(from = r$settlement_from, days = r$settlement),
    limit_type = na(r$limit_type), limits = if (nrow(lim)) lim, index = na(r$index),
    index_symbols = split(r$index_symbols), yahoo_index = na(r$yahoo_index), yahoo_suffix = r$yahoo_suffix,
    sources = src, notes = if (is.na(r$notes)) "" else r$notes
  )
}

exchange_aliases_by_mic <- function() {
  b <- exchange_data$exchanges
  al <- stats::setNames(strsplit(ifelse(is.na(b$acronym), "", b$acronym), ";", fixed = TRUE), b$mic)
  reg <- .es_registry$exchanges
  al[names(reg)] <- lapply(reg, `[[`, "acronym")
  al
}

# Upper-case MIC or acronym -> MIC.
exchange_aliases <- function() {
  al <- exchange_aliases_by_mic()
  keys <- c(names(al), unlist(al, use.names = FALSE))
  mics <- c(names(al), rep(names(al), lengths(al)))
  keys <- toupper(trimws(keys))
  stats::setNames(mics, keys)[nzchar(keys) & !duplicated(keys)]
}

# Value of a dated rule table in force on each date (NA before the first).
rule_at <- function(rules, col, dates) {
  if (is.null(rules) || !nrow(rules)) {
    return(rep(NA, length(dates)))
  }
  # a rule whose start date is unknown is taken to apply to all earlier dates
  from <- as.numeric(rules$from)
  from[is.na(from)] <- -Inf
  i <- findInterval(as.numeric(as.Date(dates)), from)
  out <- rules[[col]][pmax(i, 1L)]
  out[i == 0] <- NA
  out
}

# Main-board flat limit in force on each date, NA if none applies.
exchange_limit <- function(ex, dates, board = "main") {
  if (!identical(ex$limit_type, "flat") || is.null(ex$limits)) {
    return(rep(NA_real_, length(dates)))
  }
  as.numeric(rule_at(ex$limits[ex$limits$board == board, , drop = FALSE], "limit", dates))
}
