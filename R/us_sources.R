#' Fama-French factors from the Kenneth French data library
#'
#' Downloads factor returns with \pkg{frenchdata} and returns them as a
#' date-level table in the package's role names and units: `mktrf`, `smb`,
#' `hml`, `rmw`, `cma`, `umd`, `rf` and `market` (= `mktrf + rf`), all
#' converted from percent to decimals. Pass the result to [es_data()] as
#' `market_data`, or to a source's `factors`.
#'
#' @param dataset One or more of `"ff3_daily"`, `"ff5_daily"`,
#'   `"mom_daily"`, `"ff3_monthly"`, `"ff5_monthly"`, `"mom_monthly"`; several
#'   are merged by date. Monthly dates are month ends.
#' @param download Function taking a library dataset name and returning
#'   what [frenchdata::download_french_data()] returns. Replace it in tests.
#' @return A tibble with `date` and one column per role.
#' @references
#' French, K. R. Data Library.
#' <https://mba.tuck.dartmouth.edu/pages/faculty/ken.french/data_library.html>
#' @family data sources
#' @export
#' @examples
#' \dontrun{
#' ff <- es_french_factors(c("ff5_daily", "mom_daily"))
#' d <- es_data(my_returns, my_events, market_data = ff, market = "market",
#'              rf = "rf", factors = c(smb = "smb", hml = "hml", rmw = "rmw",
#'                                     cma = "cma", umd = "umd"))
#' }
es_french_factors <- function(dataset = "ff3_daily", download = NULL) {
  names_map <- c(ff3_daily = "Fama/French 3 Factors [Daily]",
                 ff5_daily = "Fama/French 5 Factors (2x3) [Daily]",
                 mom_daily = "Momentum Factor (Mom) [Daily]",
                 ff3_monthly = "Fama/French 3 Factors",
                 ff5_monthly = "Fama/French 5 Factors (2x3)",
                 mom_monthly = "Momentum Factor (Mom)")
  for (d in dataset) match_choice(d, names(names_map), "dataset")
  if (is.null(download)) {
    es_check(requireNamespace("frenchdata", quietly = TRUE),
             "es_french_factors() needs the frenchdata package.", type = "source",
             fix = "install.packages(\"frenchdata\")")
    download <- frenchdata::download_french_data
  }
  roles <- c("Mkt-RF" = "mktrf", SMB = "smb", HML = "hml", RMW = "rmw", CMA = "cma",
             Mom = "umd", RF = "rf")
  tabs <- lapply(dataset, function(d) {
    x <- as.data.frame(download(names_map[[d]])$subsets$data[[1]])
    names(x) <- trimws(names(x))
    keep <- intersect(names(roles), names(x))
    out <- data.frame(date = french_date(x$date))
    out[roles[keep]] <- lapply(x[keep], function(v) as.numeric(v) / 100)   # percent -> decimal
    out[!is.na(out$date), , drop = FALSE]
  })
  # several datasets repeat mktrf and rf: keep the first copy
  out <- Reduce(function(a, b) {
    dup <- setdiff(intersect(names(a), names(b)), "date")
    merge(a, b[setdiff(names(b), dup)], by = "date", all = TRUE)
  }, tabs)
  if (all(c("mktrf", "rf") %in% names(out))) out$market <- out$mktrf + out$rf
  tibble::as_tibble(out[order(out$date), , drop = FALSE])
}

# French dates are yyyymmdd (daily) or yyyymm (monthly, mapped to month end).
french_date <- function(x) {
  x <- trimws(as.character(x))
  d <- as.Date(x, format = "%Y%m%d")
  m <- nchar(x) == 6
  d[m] <- seq_month_end(as.Date(paste0(x[m], "01"), format = "%Y%m%d"))
  d
}
seq_month_end <- function(first) {
  nxt <- as.POSIXlt(first)
  nxt$mon <- nxt$mon + 1
  as.Date(nxt) - 1
}

#' CRSP data source via a DBI connection (e.g. WRDS)
#'
#' An [es_source()] adapter that reads daily stock returns, the CRSP
#' value-weighted market return and delisting returns through any \pkg{DBI}
#' connection, such as the WRDS PostgreSQL server. You create and own the
#' connection; the adapter never sees or stores credentials.
#'
#' Delisting returns are merged in as \eqn{(1 + r)(1 + r_{dl}) - 1} on the
#' delisting date (Shumway 1997), so delisted firms do not silently drop out.
#' Table names default to the legacy WRDS CRSP schema (`crsp.dsf`,
#' `crsp.dsi`, `crsp.dsedelist`); point them elsewhere for the CIZ format or
#' a local copy.
#'
#' @param con A DBI connection, e.g. `DBI::dbConnect(RPostgres::Postgres(),
#'   host = "wrds-pgdata.wharton.upenn.edu", port = 9737, dbname = "wrds",
#'   sslmode = "require", user = Sys.getenv("WRDS_USER"))`.
#' @param stock_table,index_table,delist_table Table names.
#' @param market Column of `index_table` used as the market return
#'   (`"vwretd"` value-weighted, `"ewretd"` equal-weighted).
#' @param buffer_days Calendar days fetched before the first and after the
#'   last event.
#' @param factors Optional date-level factor table, e.g. from
#'   [es_french_factors()].
#' @return An `es_source`; `fetch(events)` needs `events` with `firm`
#'   (PERMNO) and `event_date`.
#' @references
#' Shumway, T. (1997). The delisting bias in CRSP data. *Journal of
#' Finance*, 52(1), 327-340.
#' @family data sources
#' @export
#' @examples
#' \dontrun{
#' con <- DBI::dbConnect(RPostgres::Postgres(),
#'                       host = "wrds-pgdata.wharton.upenn.edu",
#'                       port = 9737, dbname = "wrds", sslmode = "require",
#'                       user = Sys.getenv("WRDS_USER"))
#' ev <- data.frame(firm = c(14593, 10107),
#'                  event_date = as.Date(c("2020-09-15", "2020-10-22")))
#' d <- es_data(events = ev, source = es_source_crsp(con))
#' }
es_source_crsp <- function(con, stock_table = "crsp.dsf", index_table = "crsp.dsi",
                           delist_table = "crsp.dsedelist", market = c("vwretd", "ewretd"),
                           buffer_days = 420L, factors = NULL) {
  es_check(requireNamespace("DBI", quietly = TRUE), "es_source_crsp() needs the DBI package.",
           type = "source", fix = "install.packages(\"DBI\")")
  market <- match_choice(market, c("vwretd", "ewretd"), "market")
  es_source("crsp", label = "CRSP via DBI", version = "0.1.0",
            description = "CRSP daily returns, market index and delisting returns from a DBI connection.",
            fetch = function(events = NULL, ...) {
    es_check(!is.null(events), "The CRSP source needs `events` (firm = PERMNO, event_date).",
             type = "source", fix = "Pass `events =` to es_data().")
    es_validate(events, "events")
    permno <- suppressWarnings(as.integer(events$firm))
    es_check(!anyNA(permno), "CRSP event `firm` values must be integer PERMNOs.", type = "source")
    rng <- format(range(as_date_strict(events$event_date, "event_date", "event_date")) +
                    c(-1, 1) * buffer_days)
    # PERMNOs are integers and dates are formatted by R, so the SQL is safe to build
    q <- function(sql) DBI::dbGetQuery(con, sql)
    ids <- paste(unique(permno), collapse = ", ")
    r <- q(sprintf("SELECT permno, date, ret FROM %s WHERE permno IN (%s) AND date BETWEEN '%s' AND '%s'",
                   stock_table, ids, rng[1], rng[2]))
    dl <- q(sprintf("SELECT permno, dlstdt, dlret FROM %s WHERE permno IN (%s) AND dlret IS NOT NULL",
                    delist_table, ids))
    m <- q(sprintf("SELECT date, %s AS market FROM %s WHERE date BETWEEN '%s' AND '%s'",
                   market, index_table, rng[1], rng[2]))
    r$date <- as.Date(r$date)
    k <- match(paste(r$permno, r$date), paste(dl$permno, as.Date(dl$dlstdt)))
    hit <- !is.na(k)
    r$ret[hit] <- (1 + ifelse(is.na(r$ret[hit]), 0, r$ret[hit])) * (1 + dl$dlret[k[hit]]) - 1
    md <- data.frame(date = as.Date(m$date), market = as.numeric(m$market))
    if (!is.null(factors)) md <- merge(md, factors[setdiff(names(factors), "market")], by = "date", all.x = TRUE)
    events$firm <- as.character(permno)
    list(returns = data.frame(firm = as.character(r$permno), date = r$date, ret = as.numeric(r$ret)),
         events = events, market_data = md)
  })
}

#' Yahoo Finance data source (free)
#'
#' An [es_source()] adapter that downloads adjusted daily closes from Yahoo
#' Finance with \pkg{quantmod} and computes simple returns, using an index
#' (default the S&P 500, `"^GSPC"`) as the market. Free and convenient for
#' teaching and quick checks; for research, Yahoo data have survivorship
#' bias (delisted firms are missing) and occasional errors, so prefer CRSP.
#'
#' @param market Ticker of the market index.
#' @param buffer_days Calendar days fetched before the first and after the
#'   last event.
#' @param get Function `(symbol, from, to)` returning a data frame with
#'   `date` and `adjusted`. Default: \pkg{quantmod}. Replace it in tests.
#' @return An `es_source`; `fetch(events)` needs `events` with `firm`
#'   (ticker) and `event_date`.
#' @family data sources
#' @export
#' @examples
#' \dontrun{
#' ev <- data.frame(firm = c("AAPL", "MSFT"),
#'                  event_date = as.Date(c("2023-08-03", "2023-07-25")))
#' d <- es_data(events = ev, source = es_source_yahoo())
#' }
es_source_yahoo <- function(market = "^GSPC", buffer_days = 420L, get = NULL) {
  if (is.null(get)) {
    get <- function(symbol, from, to) {
      es_check(requireNamespace("quantmod", quietly = TRUE), "es_source_yahoo() needs the quantmod package.",
               type = "source", fix = "install.packages(\"quantmod\")")
      x <- quantmod::getSymbols(symbol, src = "yahoo", from = from, to = to, auto.assign = FALSE)
      data.frame(date = as.Date(zoo::index(x)), adjusted = as.numeric(quantmod::Ad(x)))
    }
  }
  es_source("yahoo", label = "Yahoo Finance", version = "0.1.0",
            description = "Adjusted daily closes from Yahoo Finance (free; survivorship-biased).",
            fetch = function(events = NULL, ...) {
    es_check(!is.null(events), "The Yahoo source needs `events` (firm = ticker, event_date).",
             type = "source", fix = "Pass `events =` to es_data().")
    es_validate(events, "events")
    rng <- range(as_date_strict(events$event_date, "event_date", "event_date")) + c(-1, 1) * buffer_days
    px <- lapply(unique(c(as.character(events$firm), market)), function(s) {
      p <- get(s, rng[1], rng[2])
      p <- p[order(p$date), , drop = FALSE]
      data.frame(firm = s, date = as.Date(p$date)[-1],
                 ret = p$adjusted[-1] / p$adjusted[-nrow(p)] - 1)
    })
    r <- do.call(rbind, px)
    list(returns = r[r$firm != market, , drop = FALSE], events = events,
         market_data = data.frame(date = r$date[r$firm == market], market = r$ret[r$firm == market]))
  })
}
