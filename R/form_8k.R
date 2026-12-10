#' Count event-driven and disclosure-driven Form 8-K items
#'
#' `es_event_count()` turns a Form 8-K filing index into the trailing counts of
#' Bochkay, Chychyla, Joffre and Krupa (2026): for each firm and quarter, the
#' number of event-driven items and of disclosure-driven items the firm filed
#' over the last four quarters. A rule ties each event-driven item to an
#' event, such as a material agreement, an impairment or the departure of an
#' officer, so the count measures how much the firm's economics changed.
#' Bochkay et al. call it Event8K and use it to separate disclosure choices
#' from the changes in the firm that drive them. Disclosure-driven items
#' (2.02, 7.01, 8.01) are largely filed at the firm's discretion. Item 9.01
#' only carries exhibits and is not counted.
#'
#' @section Timing:
#' The count for a period ending on date \eqn{e} covers items dated after
#' \eqn{e} minus \eqn{3(q + l)} months and up to \eqn{e} minus \eqn{3l}
#' months, where \eqn{q} is `quarters` and \eqn{l} is `lag`. With the
#' defaults it is the twelve months that end with the quarter, the quarter's
#' own filings included. Set `lag = 1` when the count must be known before
#' the quarter begins, for example as a control for an outcome measured
#' during the quarter. Fiscal quarters work the same way: pass them as
#' `panel`.
#'
#' Counts are `NA` when the window reaches outside the span the index covers
#' (`start` to `end`), so a short index does not pass for a quiet firm.
#'
#' @section Preparing the index:
#' One row per item of each filing, as in the item list of the EDGAR filing
#' header. Item codes may be strings (`"2.02"`, `"Item 2.02"`) or numbers
#' (`2.02`). Codes not in `items`, such as the numbered items of filings
#' before 23 August 2004, are ignored with a warning. Decide before counting
#' whether amendments (8-K/A) should count, and drop them if not. With
#' `filing`, an item listed twice in one filing counts once.
#'
#' @param filings Data frame with one row per item of a Form 8-K filing.
#' @param firm,date,item Column names in `filings` of the firm identifier,
#'   the date that places an item in a quarter (the filing date, as in
#'   Bochkay et al.) and the item code.
#' @param quarters Number of quarters in the window.
#' @param lag Number of quarters between the end of the window and the end
#'   of the period.
#' @param panel Optional data frame of the firm-periods to count for, such
#'   as a Compustat firm-quarter panel, with the `firm` column and a period
#'   end date. Its columns are kept. By default, every calendar quarter from
#'   each firm's first item to its last.
#' @param period Column of `panel` with the period end date.
#' @param filing Optional column of `filings` with a filing identifier, such
#'   as the accession number.
#' @param start,end First and last date the index covers. Default: the first
#'   day of the month of the earliest date and the last day of the month of
#'   the latest date in `filings`.
#' @param items Item classification: a data frame with columns `item` and
#'   `driver`, where `"Event-driven"` and `"Disclosure-driven"` rows are
#'   counted. Defaults to [es_8k_items]. Edit a copy to change the coding,
#'   for example to move Item 8.01 into the event-driven group.
#'
#' @return A tibble with the firm column, `period_end` (or the columns of
#'   `panel`), `event_items` (Event8K) and `disclosure_items`.
#'
#' @references
#' Bochkay, K., Chychyla, R., Joffre, A., & Krupa, J. (2026). Capturing firm
#' economic events. *Management Science*. \doi{10.1287/mnsc.2024.06088}
#' @family form 8-K
#' @export
#' @examples
#' filings <- data.frame(
#'   firm = c("A", "A", "A", "A", "B", "B"),
#'   file_date = as.Date(c(
#'     "2019-02-04", "2019-05-02", "2019-05-02", "2019-11-20", "2019-08-01", "2020-03-02"
#'   )),
#'   item = c("5.02", "2.02", "9.01", "1.01", "8.01", "2.05")
#' )
#' # The index starts in 2019, so windows that begin earlier are NA
#' es_event_count(filings)
#' # An index that covers 2018 onwards
#' es_event_count(filings, start = as.Date("2018-01-01"))
#'
#' # Known before each quarter begins, for a Compustat-style panel
#' panel <- data.frame(firm = c("A", "B"), period_end = as.Date(c("2020-03-31", "2020-06-30")))
#' es_event_count(filings, panel = panel, lag = 1, start = as.Date("2018-01-01"))
es_event_count <- function(filings, firm = "firm", date = "file_date", item = "item",
                           quarters = 4L, lag = 0L, panel = NULL, period = "period_end",
                           filing = NULL, start = NULL, end = NULL,
                           items = eventstudyfin::es_8k_items) {
  quote_columns(c("firm", "date", "item", "filing"), list(filings))
  if (!is.null(panel)) quote_columns("period", list(panel))
  check_data_frame(filings, "filings")
  for (a in c("firm", "date", "item", "period")) check_string(get(a), a)
  check_string(filing, "filing", null_ok = TRUE)
  check_columns(filings, c(firm = firm, date = date, item = item, filing = filing), "filings")
  quarters <- check_count(quarters, "quarters", min = 1)
  lag <- check_count(lag, "lag", min = 0)

  f <- read_8k_index(filings, firm, item, c(date = date), filing, items)
  miss <- is.na(f$date)
  if (any(miss)) {
    es_warn(sprintf("Ignored %d item row%s without a `%s`.", sum(miss), plural(sum(miss)), date))
    f <- f[!miss, , drop = FALSE]
  }
  es_check(nrow(f) > 0, "No item of `filings` has a known code and a date.",
    type = "no_events", fix = "Check the `item` and `date` columns, and the codes in `items`."
  )
  start <- if (is.null(start)) month_start(min(f$date)) else as_date_strict(start, "start", "start")
  end <- if (is.null(end)) month_end_of(max(f$date)) else as_date_strict(end, "end", "end")

  firms <- unique(f$firm)
  fid <- match(f$firm, firms)
  if (is.null(panel)) {
    span <- lapply(split(f$date, fid), range)
    n_q <- vapply(span, function(r) quarter_index(r[2]) - quarter_index(r[1]) + 1L, 1L)
    pid <- rep(as.integer(names(span)), n_q)
    first <- rep(vapply(span, function(r) quarter_index(r[1]), 1L), n_q)
    pe <- quarter_end(first + sequence(n_q) - 1L)
    out <- tibble::tibble(firm = firms[pid], period_end = pe)
    names(out)[1] <- firm
  } else {
    check_data_frame(panel, "panel")
    check_columns(panel, c(firm = firm, period = period), "panel")
    pe <- as_date_strict(panel[[period]], period, "period")
    pid <- match(panel[[firm]], firms)
    out <- tibble::as_tibble(panel)
  }

  hi <- shift_months(pe, -3L * lag)
  lo <- shift_months(pe, -3L * (quarters + lag))
  complete <- lo + 1 >= start & hi <= end
  for (d in c("Event-driven", "Disclosure-driven")) {
    k <- f$driver == d
    n <- count_between(fid[k], f$date[k], pid, lo, hi)
    n[!complete] <- NA_integer_
    out[[if (d == "Event-driven") "event_items" else "disclosure_items"]] <- n
  }
  out
}

#' Screen events for other Form 8-K events of the same firm
#'
#' For each focal event, `es_confound_screen()` counts the event-driven Form
#' 8-K items of the same firm whose underlying event falls within `window`
#' of the event date. A firm that announces a merger in the same week as a
#' restatement or the departure of its chief executive has a confounded
#' event window. Since August 2004 most items must be filed within four
#' business days of the event, so the screen is a free, rule-based record
#' of what else happened to U.S. firms.
#'
#' @section Dating:
#' The cover page of each Form 8-K reports the date of the earliest event
#' reported, and the filing can follow up to four business days later.
#' `dating = "event"` (default) places each item at that event date, which
#' is when the news could first move the price. `dating = "filing"` uses the
#' filing date and misses items whose filing arrived after the window
#' closed. Items without an event date fall back to the filing date when
#' `file_date` is a column of `filings`.
#'
#' Windows count calendar days, or trading days when `calendar` is given.
#' Dates that are not trading days then move to the next trading day, as in
#' [es_data()].
#'
#' @section Which items count:
#' Items whose `driver` in `items` is one of `drivers`. When the focal events
#' are themselves 8-K items, give `filing` so that the items of the focal
#' event's own filing are not counted as confounds.
#'
#' @param events Data frame of focal events, with the firm and event date.
#' @param filings Data frame with one row per item of a Form 8-K filing.
#' @param window Two whole numbers: the days before and after the event
#'   date to screen, e.g. `c(-1, 1)`.
#' @param dating `"event"` or `"filing"`: the date that places an item.
#' @param firm,event_date Column names of the firm identifier (in both
#'   tables) and the event date in `events`.
#' @param item,report_date,file_date Column names in `filings` of the item
#'   code, the date of the earliest event reported on the cover page and
#'   the filing date.
#' @param filing Optional column, in both tables, with a filing identifier
#'   such as the accession number.
#' @param drivers Values of `items$driver` that count as confounds.
#' @param calendar Optional vector of trading dates, to count `window` in
#'   trading days.
#' @param items Item classification, by default [es_8k_items].
#' @param quiet If `TRUE`, no message about items dated by filing date.
#'
#' @return `events` as a tibble with two columns added: `confound_n`, the
#'   number of items in the window, and `confound_items`, their distinct
#'   codes (`NA` when there are none).
#'
#' @references
#' Bochkay, K., Chychyla, R., Joffre, A., & Krupa, J. (2026). Capturing firm
#' economic events. *Management Science*. \doi{10.1287/mnsc.2024.06088}
#' @family form 8-K
#' @export
#' @examples
#' filings <- data.frame(
#'   firm = c("A", "A", "B"),
#'   report_date = as.Date(c("2021-03-01", "2021-03-01", "2021-03-02")),
#'   file_date = as.Date(c("2021-03-04", "2021-03-04", "2021-03-02")),
#'   item = c("5.02", "9.01", "1.01")
#' )
#' events <- data.frame(firm = c("A", "B", "C"), event_date = as.Date("2021-03-02"))
#' es_confound_screen(events, filings)
#' es_confound_screen(events, filings, dating = "filing")
es_confound_screen <- function(events, filings, window = c(-1L, 1L), dating = c("event", "filing"),
                               firm = "firm", event_date = "event_date", item = "item",
                               report_date = "report_date", file_date = "file_date",
                               filing = NULL, drivers = "Event-driven", calendar = NULL,
                               items = eventstudyfin::es_8k_items, quiet = FALSE) {
  quote_columns(c("firm", "filing"), list(events, filings))
  quote_columns("event_date", list(events))
  quote_columns(c("item", "report_date", "file_date"), list(filings))
  check_data_frame(events, "events")
  check_data_frame(filings, "filings")
  for (a in c("firm", "event_date", "item", "report_date", "file_date")) check_string(get(a), a)
  check_string(filing, "filing", null_ok = TRUE)
  window <- check_window(window, "window")
  dating <- match_choice(dating, c("event", "filing"), "dating")
  es_check(is.character(drivers) && length(drivers) > 0 && !anyNA(drivers),
    "`drivers` must be a character vector of values of `items$driver`.",
    fix = "Use e.g. `drivers = c(\"Event-driven\", \"Disclosure-driven\")`."
  )
  check_columns(events, c(firm = firm, event_date = event_date, filing = filing), "events")
  need <- if (dating == "event") c(report_date = report_date) else c(file_date = file_date)
  check_columns(filings, c(firm = firm, item = item, need, filing = filing), "filings")

  dates <- need
  if (dating == "event" && file_date %in% names(filings)) dates <- c(dates, file_date = file_date)
  f <- read_8k_index(filings, firm, item, dates, filing, items)
  f$date <- f[[names(need)]]
  if ("file_date" %in% names(f)) {
    fb <- is.na(f$date) & !is.na(f$file_date)
    if (any(fb)) {
      f$date[fb] <- f$file_date[fb]
      es_inform(sprintf(
        "Dated %d item%s without a `%s` by `%s`.", sum(fb), plural(sum(fb)), report_date, file_date
      ), quiet)
    }
  }
  f <- f[f$driver %in% drivers & !is.na(f$date), , drop = FALSE]

  ev_date <- as_date_strict(events[[event_date]], event_date, "event_date")
  cal <- if (is.null(calendar)) NULL else sort(unique(as_date_strict(calendar, "calendar", "calendar")))
  day_pos <- function(d) {
    if (is.null(cal)) as.numeric(d) else findInterval(as.numeric(d) - 0.5, as.numeric(cal)) + 1
  }

  firms <- unique(f$firm)
  qid <- match(events[[firm]], firms)
  qid[is.na(qid)] <- 0L
  off <- 1e7
  key <- match(f$firm, firms) * off + day_pos(f$date)
  o <- order(key)
  key <- key[o]
  centre <- qid * off + day_pos(ev_date)
  first <- findInterval(centre + window[1] - 0.5, key) + 1L
  n_in <- findInterval(centre + window[2], key) - first + 1L
  n_in[is.na(n_in)] <- 0L
  first[is.na(first)] <- 1L
  hit <- o[sequence(n_in, from = first)]
  ev <- rep(seq_along(n_in), n_in)
  if (!is.null(filing)) {
    own <- as.character(events[[filing]])[ev]
    keep <- is.na(own) | as.character(f$filing[hit]) != own
    hit <- hit[keep]
    ev <- ev[keep]
  }

  out <- tibble::as_tibble(events)
  out$confound_n <- tabulate(ev, nbins = nrow(out))
  out$confound_n[is.na(ev_date)] <- NA_integer_
  codes <- vapply(split(f$item[hit], factor(ev, levels = seq_len(nrow(out)))), function(x) {
    if (length(x)) paste(sort(unique(x)), collapse = ", ") else NA_character_
  }, "")
  out$confound_items <- unname(codes)
  out
}

# ---------------------------------------------------------------------------
# Helpers

# "Item 2.02", " 2.02 " and 2.02 all become "2.02".
norm_8k_item <- function(x) {
  if (is.numeric(x)) {
    return(ifelse(is.na(x), NA_character_, sprintf("%.2f", x)))
  }
  trimws(sub("^\\s*item\\s*", "", as.character(x), ignore.case = TRUE))
}

# A filing index with item codes checked against `items`, dates parsed, and
# repeated items of one filing removed. `dates` maps output names to columns.
read_8k_index <- function(filings, firm, item, dates, filing, items) {
  check_data_frame(items, "items")
  check_columns(items, c(item = "item", driver = "driver"), "items")
  codes <- norm_8k_item(items$item)
  es_check(!anyDuplicated(codes), sprintf("`items` lists %s more than once.", fmt_vec(codes[duplicated(codes)])),
    type = "duplicate", fix = "Keep one row per item code in `items`."
  )
  f <- data.frame(firm = filings[[firm]])
  f$item <- norm_8k_item(filings[[item]])
  for (nm in names(dates)) f[[nm]] <- as_date_strict(filings[[dates[[nm]]]], dates[[nm]], nm)
  if (!is.null(filing)) f$filing <- filings[[filing]]
  f$driver <- as.character(items$driver)[match(f$item, codes)]
  bad <- is.na(f$driver)
  if (any(bad)) {
    es_warn(sprintf(
      "Ignored %d item row%s with codes not in `items`: %s.", sum(bad), plural(sum(bad)),
      fmt_vec(unique(f$item[bad]))
    ), type = "unknown_item")
    f <- f[!bad, , drop = FALSE]
  }
  if (!is.null(filing)) f <- f[!duplicated(f[c("firm", "filing", "item")]), , drop = FALSE]
  f
}

# Number of dates in (lo, hi] for each query firm, from sorted firm-date keys.
count_between <- function(fid, d, qid, lo, hi) {
  qid[is.na(qid)] <- 0L
  if (!length(fid)) {
    return(ifelse(is.na(lo) | is.na(hi), NA_integer_, 0L))
  }
  off <- 1e7
  key <- sort(fid * off + as.numeric(d))
  as.integer(findInterval(qid * off + as.numeric(hi), key) - findInterval(qid * off + as.numeric(lo), key))
}

# Calendar quarters as integers (year * 4 + quarter - 1) and their end dates.
quarter_index <- function(d) {
  lt <- as.POSIXlt(d)
  as.integer((lt$year + 1900L) * 4L + lt$mon %/% 3L)
}
quarter_end <- function(q) last_day(q %/% 4L, (q %% 4L) * 3L + 3L)

last_day <- function(y, m) {
  out <- rep(as.Date(NA), length(y))
  ok <- !is.na(y) & !is.na(m)
  out[ok] <- as.Date(sprintf("%04d-%02d-01", y[ok] + m[ok] %/% 12L, m[ok] %% 12L + 1L)) - 1
  out
}
month_start <- function(d) as.Date(format(d, "%Y-%m-01"))
month_end_of <- function(d) {
  lt <- as.POSIXlt(d)
  last_day(lt$year + 1900L, lt$mon + 1L)
}

# `d` moved by `k` months. Month ends stay month ends (31 March - 3 months =
# 31 December, 30 June - 3 months = 31 March). Other days are capped at the
# length of the target month.
shift_months <- function(d, k) {
  lt <- as.POSIXlt(d)
  tot <- (lt$year + 1900L) * 12L + lt$mon + k
  y <- tot %/% 12L
  m <- tot %% 12L + 1L
  last <- last_day(y, m)
  is_end <- !is.na(d) & d == month_end_of(d)
  day <- pmin(lt$mday, as.POSIXlt(last)$mday)
  out <- as.Date(ifelse(is.na(d), NA_character_, sprintf("%04d-%02d-%02d", y, m, day)))
  out[is_end] <- last[is_end]
  out
}
