#' Earnings announcement dates from IBES and Compustat
#'
#' Event tables of quarterly (or annual) earnings announcements, keyed by
#' CRSP PERMNO, ready for [es_data()] with [es_source_crsp()]. Both read
#' through a DBI connection you open, such as WRDS, and never see
#' credentials.
#'
#' * `es_events_ibes()` reads announcement dates *and times* from the IBES
#'   actuals file and returns `event_date` as a date-time in US Eastern time.
#'   Pass `after_close = "16:00"` to [es_data()] so announcements after the
#'   close move to the next trading day, the day the market can react.
#'   Announcements without a time are kept at midnight, which leaves them on
#'   their own date; `time_known` marks them.
#' * `es_events_compustat()` reads the report date of quarterly earnings
#'   (`rdq`), which has no time.
#'
#' IBES times are when IBES recorded the release, which can be after it went
#' out, and the two sources disagree on some dates; DellaVigna and Pollet
#' (2009) take the earlier of the two dates. With either source a `c(0, 1)`
#' window guards against an announcement dated a day early.
#'
#' Links are point-in-time: an IBES ticker maps to a PERMNO through
#' `wrdsapps.ibcrsphist` only within the link's start and end dates and
#' with a match score of at most `max_score` (lower is better); a GVKEY maps
#' through the CRSP-Compustat link table only with link types `LU` and `LC`,
#' primary links `P` and `C`, and the report date inside the link's dates.
#'
#' @param con A DBI connection, e.g. to WRDS (see [es_source_crsp()]).
#' @param from,to First and last announcement dates.
#' @param permno Optional PERMNOs to keep; `NULL` for all.
#' @param period `"quarterly"` (default) or `"annual"` earnings (IBES only).
#' @param actuals_table,link_table,fundq_table Table names.
#' @param max_score Worst IBES-CRSP link score kept. The table scores links
#'   from 0 or 1 (CUSIP, ticker and name agree) to 6; the default 1 keeps
#'   only the best.
#' @param tz Time zone of the IBES announcement times.
#' @return A tibble with `firm` (PERMNO), `event_date` (date-time for IBES,
#'   date for Compustat) and source columns: `ticker`, `period_end`, `eps`
#'   and `time_known` (IBES); `gvkey`, `period_end`, `fiscal_year` and
#'   `fiscal_quarter` (Compustat). One row per firm and announcement date.
#' @references
#' DellaVigna, S., & Pollet, J. M. (2009). Investor inattention and Friday
#' earnings announcements. *Journal of Finance*, 64(2), 709-749.
#' @family data sources
#' @name es_events_earnings
#' @examples
#' \dontrun{
#' con <- DBI::dbConnect(RPostgres::Postgres(),
#'                       host = "wrds-pgdata.wharton.upenn.edu", port = 9737,
#'                       dbname = "wrds", sslmode = "require",
#'                       user = Sys.getenv("WRDS_USER"))
#' ev <- es_events_ibes(con, "2023-01-01", "2023-12-31", permno = c(14593, 10107))
#' d <- es_data(events = ev, source = es_source_crsp(con), after_close = "16:00")
#' es_test(es_fit(d), window = list(c(0, 1), c(-1, 1)))
#' }
NULL

#' @rdname es_events_earnings
#' @export
es_events_ibes <- function(con, from, to, permno = NULL, period = c("quarterly", "annual"),
                           actuals_table = "ibes.actu_epsus", link_table = "wrdsapps.ibcrsphist",
                           max_score = 1, tz = "America/New_York") {
  period <- match_choice(period, c("quarterly", "annual"), "period")
  check_count(max_score, "max_score")
  es_check(is.character(tz) && length(tz) == 1 && tz %in% OlsonNames(), "`tz` must be a time zone name.",
           fix = "Use e.g. `tz = \"America/New_York\"`.")
  rng <- earnings_range(from, to)
  # PERMNOs are integers and dates are formatted by R, so the SQL is safe to build
  x <- earnings_query(con, sprintf(paste(
    "SELECT l.permno, a.ticker, a.pends, a.anndats, a.anntims, a.value",
    "FROM %s a JOIN %s l ON a.ticker = l.ticker",
    "WHERE a.measure = 'EPS' AND a.pdicity = '%s' AND a.anndats BETWEEN '%s' AND '%s'",
    "AND a.anndats BETWEEN l.sdate AND l.edate AND l.score <= %d%s"),
    actuals_table, link_table, if (period == "quarterly") "QTR" else "ANN", rng[1], rng[2],
    as.integer(max_score), permno_sql("l.permno", permno)))
  day <- as.Date(x$anndats)
  secs <- seconds_of_day(x$anntims)
  known <- !is.na(secs)
  secs[!known] <- 0
  stamp <- sprintf("%s %02d:%02d:%02d", format(day), secs %/% 3600, secs %% 3600 %/% 60, secs %% 60)
  out <- data.frame(firm = as.character(as.integer(x$permno)), event_date = as.POSIXct(stamp, tz = tz),
                    ticker = as.character(x$ticker), period_end = as.Date(x$pends),
                    eps = as.numeric(x$value), time_known = known, stringsAsFactors = FALSE)
  earnings_tidy(out, day)
}

#' @rdname es_events_earnings
#' @export
es_events_compustat <- function(con, from, to, permno = NULL, fundq_table = "comp.fundq",
                                link_table = "crsp.ccmxpf_linktable") {
  rng <- earnings_range(from, to)
  x <- earnings_query(con, sprintf(paste(
    "SELECT l.lpermno AS permno, f.gvkey, f.datadate, f.fyearq, f.fqtr, f.rdq",
    "FROM %s f JOIN %s l ON f.gvkey = l.gvkey",
    "WHERE f.indfmt = 'INDL' AND f.datafmt = 'STD' AND f.popsrc = 'D' AND f.consol = 'C'",
    "AND f.rdq BETWEEN '%s' AND '%s'",
    "AND l.linktype IN ('LU', 'LC') AND l.linkprim IN ('P', 'C')",
    "AND f.rdq >= l.linkdt AND (l.linkenddt IS NULL OR f.rdq <= l.linkenddt)%s"),
    fundq_table, link_table, rng[1], rng[2], permno_sql("l.lpermno", permno)))
  day <- as.Date(x$rdq)
  out <- data.frame(firm = as.character(as.integer(x$permno)), event_date = day,
                    gvkey = as.character(x$gvkey), period_end = as.Date(x$datadate),
                    fiscal_year = as.integer(x$fyearq), fiscal_quarter = as.integer(x$fqtr),
                    stringsAsFactors = FALSE)
  earnings_tidy(out, day)
}

earnings_range <- function(from, to) {
  rng <- suppressWarnings(as.Date(c(as.character(from)[1], as.character(to)[1]), optional = TRUE))
  es_check(length(from) == 1 && length(to) == 1 && !anyNA(rng) && rng[1] <= rng[2],
           "`from` and `to` must be single dates with `from` on or before `to`.",
           fix = "Use e.g. `from = \"2023-01-01\", to = \"2023-12-31\"`.")
  format(rng)
}

earnings_query <- function(con, sql) {
  es_check(requireNamespace("DBI", quietly = TRUE), "Reading earnings dates needs the DBI package.",
           type = "source", fix = "install.packages(\"DBI\")")
  DBI::dbGetQuery(con, sql)
}

permno_sql <- function(col, permno) {
  if (is.null(permno)) return("")
  ids <- suppressWarnings(as.integer(permno))
  es_check(length(ids) > 0 && !anyNA(ids), "`permno` must be integer PERMNOs.", fix = "Use e.g. `permno = 14593`.")
  sprintf(" AND %s IN (%s)", col, paste(unique(ids), collapse = ", "))
}

# Announcement times arrive as seconds (numeric or hms/difftime) or as
# "HH:MM:SS" text depending on the database driver.
seconds_of_day <- function(x) {
  if (inherits(x, "difftime")) return(as.integer(round(as.numeric(x, units = "secs"))))
  if (is.numeric(x)) return(as.integer(round(x)))
  p <- regmatches(as.character(x), regexec("^\\s*(\\d{1,2}):(\\d{2})(?::(\\d{2}))?", as.character(x)))
  vapply(p, function(m) {
    if (length(m) < 3) return(NA_integer_)
    as.integer(m[2]) * 3600L + as.integer(m[3]) * 60L + if (nzchar(m[4])) as.integer(m[4]) else 0L
  }, integer(1))
}

# One row per firm and announcement day, in date order: a row with a time
# beats one without, then the earliest time wins.
earnings_tidy <- function(out, day) {
  es_check(nrow(out) > 0, "No earnings announcements match the dates and PERMNOs.", type = "no_events",
           fix = "Check `from`, `to`, `permno` and the table names.")
  keep <- !is.na(out$firm) & !is.na(day)
  out <- out[keep, , drop = FALSE]
  day <- day[keep]
  untimed <- if (is.null(out$time_known)) logical(nrow(out)) else !out$time_known
  o <- order(out$firm, day, untimed, out$event_date)
  out <- out[o, , drop = FALSE]
  out <- out[!duplicated(paste(out$firm, day[o])), , drop = FALSE]
  rownames(out) <- NULL
  tibble::as_tibble(out[order(out$event_date, out$firm), , drop = FALSE])
}
