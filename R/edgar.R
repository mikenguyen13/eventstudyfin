#' Filings of U.S. firms from SEC EDGAR, as event dates
#'
#' Downloads the filing history of U.S. listed firms from the SEC's free
#' EDGAR submissions API and returns one row per Form 8-K item, with the
#' date the market could first react. Form 8-K items are a free, official
#' record of corporate events: results of operations (2.02), departures and
#' appointments of officers (5.02), material agreements (1.01),
#' acquisitions and disposals (2.01), and others. Most must be filed within
#' four business days of the event.
#'
#' `event_date` is the trading day the news could first move the price:
#' the date of acceptance in New York, or the next day for filings accepted
#' at or after 4 p.m., when the exchanges have closed. [es_data()] moves
#' weekends and holidays to the next trading day. `report_date` is the date
#' of the earliest event the filing reports, from its cover page, which can
#' be up to four business days earlier.
#'
#' @section Access:
#' EDGAR is free and needs no key, but the SEC asks every program to
#' declare who is calling, in the form `"Name email"`, and to send at most
#' ten requests a second (<https://www.sec.gov/os/accessing-edgar-data>).
#' Set `EDGAR_USER_AGENT` once, for example in `~/.Renviron`. Each firm
#' takes one request, plus one per older page of its history that reaches
#' `from`.
#'
#' @param firms Tickers (`"AAPL"`) or SEC CIK numbers (`"320193"`). The SEC
#'   maps today's tickers only: when a ticker has passed to a new
#'   registrant, as `XOM` did to Exxon Mobil's new holding company in 2026,
#'   the older filings are under the old CIK, so pass that number.
#' @param forms Form types to keep. Amendments have their own type, such as
#'   `"8-K/A"`.
#' @param items Form 8-K item codes to keep, such as `"2.02"`. Default: all.
#' @param from,to Optional first and last filing dates.
#' @param user_agent Name and email that identify you to the SEC.
#' @param cache,refresh As in [es_source_prices()].
#' @param get Function `(url)` returning the parsed JSON, as
#'   [jsonlite::fromJSON()] does. Default: a download with `user_agent`.
#'   Replace it in tests.
#' @return A tibble with one row per item of each filing (one row with
#'   `item = NA` for filings without items): `firm` as given, `cik`, `name`,
#'   `form`, `filing` (accession number), `file_date`, `report_date`,
#'   `accepted` (date-time in New York), `event_date`, `item` and `url`.
#' @family data sources
#' @export
#' @examples
#' \dontrun{
#' Sys.setenv(EDGAR_USER_AGENT = "Jane Doe jane.doe@university.edu")
#' # Earnings releases (Item 2.02) of three firms since 2022
#' ev <- es_edgar_filings(c("AAPL", "MSFT", "NVDA"), items = "2.02", from = as.Date("2022-01-01"))
#' d <- es_data(events = ev, source = es_source_yahoo())
#' es_test(es_fit(d))
#' }
es_edgar_filings <- function(firms, forms = "8-K", items = NULL, from = NULL, to = NULL,
                             user_agent = Sys.getenv("EDGAR_USER_AGENT"), cache = NULL, refresh = FALSE,
                             get = NULL) {
  es_check(is.character(firms) || is.numeric(firms), "`firms` must be tickers or CIK numbers.")
  es_check(is.character(forms) && length(forms) > 0, "`forms` must name form types, such as \"8-K\".")
  if (is.null(get)) {
    es_check(is.character(user_agent) && length(user_agent) == 1 && nzchar(user_agent),
      "The SEC asks every program that reads EDGAR to say who is calling.",
      type = "source",
      fix = paste(
        "Set your name and email: Sys.setenv(EDGAR_USER_AGENT = \"Jane Doe jane@uni.edu\"),",
        "or put it in ~/.Renviron."
      )
    )
    es_check(has_pkg("jsonlite"), "es_edgar_filings() needs the jsonlite package.",
      type = "dependency", fix = "install.packages(\"jsonlite\")"
    )
    get <- function(url) {
      tmp <- tempfile(fileext = ".json")
      old <- options(HTTPUserAgent = user_agent)
      on.exit({
        options(old)
        unlink(tmp)
      })
      Sys.sleep(0.12) # the SEC allows ten requests a second
      utils::download.file(url, tmp, method = "libcurl", quiet = TRUE, mode = "wb")
      jsonlite::fromJSON(tmp)
    }
  }
  fetch <- function(url) cached(cache, paste0("edgar_", basename(url)), refresh, function() get(url))
  firms <- trimws(as.character(firms))
  cik <- suppressWarnings(as.integer(ifelse(grepl("^[0-9]+$", firms), firms, NA)))
  if (anyNA(cik)) {
    map <- fetch("https://www.sec.gov/files/company_tickers.json")
    known <- stats::setNames(
      vapply(map, function(x) as.integer(x$cik_str), 1L),
      toupper(vapply(map, function(x) x$ticker, ""))
    )
    look <- is.na(cik)
    cik[look] <- known[toupper(firms[look])]
    es_check(!anyNA(cik),
      sprintf("EDGAR knows no ticker %s.", paste(firms[is.na(cik)], collapse = ", ")),
      type = "source", fix = "Pass the firm's CIK number instead (search at https://www.sec.gov/edgar/search)."
    )
  }
  out <- do.call(rbind, lapply(seq_along(firms), function(i) {
    s <- fetch(sprintf("https://data.sec.gov/submissions/CIK%010d.json", cik[i]))
    pages <- s$filings$files
    if (length(pages) && !is.null(from)) pages <- pages[as.Date(pages$filingTo) >= from, , drop = FALSE]
    tabs <- c(list(s$filings$recent), lapply(pages$name, function(p) {
      fetch(paste0("https://data.sec.gov/submissions/", p))
    }))
    f <- do.call(rbind, lapply(tabs, edgar_table))
    keep <- f$form %in% forms
    if (!is.null(from)) keep <- keep & f$file_date >= from
    if (!is.null(to)) keep <- keep & f$file_date <= to
    f <- f[keep, , drop = FALSE]
    if (!nrow(f)) {
      return(NULL)
    }
    data.frame(firm = firms[i], cik = cik[i], name = s$name %||% NA_character_, f)
  }))
  if (is.null(out)) out <- data.frame(firm = character(), cik = integer(), name = character(), edgar_table(list()))
  # one row per item, as filings list several (2.02 with its exhibits in 9.01)
  it <- lapply(strsplit(out$items, ",", fixed = TRUE), function(x) if (length(x)) trimws(x) else NA_character_)
  out <- out[rep(seq_len(nrow(out)), lengths(it)), , drop = FALSE]
  out$item <- as.character(unlist(it, use.names = FALSE))
  if (!is.null(items)) out <- out[out$item %in% items, , drop = FALSE]
  attr(out$accepted, "tzone") <- "America/New_York"
  ny <- as.POSIXlt(out$accepted)
  out$event_date <- as.Date(format(ny, "%Y-%m-%d")) + (ny$hour >= 16)
  out$event_date[is.na(out$event_date)] <- out$file_date[is.na(out$event_date)]
  out$url <- sprintf(
    "https://www.sec.gov/Archives/edgar/data/%d/%s/%s", out$cik, gsub("-", "", out$filing, fixed = TRUE), out$doc
  )
  cols <- c("firm", "cik", "name", "form", "filing", "file_date", "report_date", "accepted", "event_date", "item")
  out <- out[order(out$firm, out$accepted), c(cols, "url"), drop = FALSE]
  rownames(out) <- NULL
  tibble::as_tibble(out)
}

# The columns of one page of an EDGAR submissions file
edgar_table <- function(r) {
  col <- function(n) as.character(r[[n]] %||% rep(NA_character_, length(r$form)))
  day <- function(x) as.Date(replace(x, !nzchar(x), NA))
  data.frame(
    form = col("form"), filing = col("accessionNumber"), file_date = day(col("filingDate")),
    report_date = day(col("reportDate")),
    accepted = as.POSIXct(col("acceptanceDateTime"), format = "%Y-%m-%dT%H:%M:%OS", tz = "UTC"),
    items = col("items"), doc = col("primaryDocument")
  )
}
