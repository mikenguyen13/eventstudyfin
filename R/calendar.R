#' Check a trading calendar
#'
#' Event time counts trading days, so a calendar that holds days the market
#' was closed, or lacks days it was open, shifts every window. [es_data()]
#' runs these checks on each calendar it builds from the market data and
#' warns when one fails. It takes a calendar you pass as `calendar =` as
#' given, so check that one yourself with `es_check_calendar()`.
#'
#' The checks look for patterns no exchange produces, so they hold in every
#' country and never assume which days are the weekend: the trading week
#' runs Sunday to Thursday in Egypt and Bangladesh, and it changed in Saudi
#' Arabia (2013), the United Arab Emirates (2022) and Israel (2026).
#' * **Seven trading days.** A year with at least 10 dates on each of the
#'   seven days of the week. Exchanges close one or two days a week, and
#'   occasional weekend sessions (India's Diwali session, makeup trading
#'   days) stay far below this bound, so a failure usually means the data
#'   vendor filled in the weekends.
#' * **Zero market returns.** The market return is exactly zero on more than
#'   1% of the dates (and on more than two). A broad index almost never
#'   closes unchanged, so these are usually holidays filled with the last
#'   close.
#' * **Long gaps.** More than `max_gap` calendar days between two trading
#'   dates of daily data (weekly and monthly calendars skip this check). The
#'   longest regular closures (Lunar New Year, Golden Week, Eid) stay within
#'   about two weeks, so a longer gap means missing data unless the market
#'   was shut, as Athens was in 2015.
#'
#' @param dates Trading dates: a Date vector or ISO date strings.
#' @param market Optional market returns, one per date, for the zero-return
#'   check.
#' @param max_gap Longest gap in calendar days between two consecutive
#'   trading dates that passes.
#' @return An `es_source_check` tibble with columns `check`, `status`
#'   (`"pass"`, `"fail"` or `"skip"`) and `message`.
#' @seealso [es_data()], whose section "Trading calendar" says how event time
#'   is counted.
#' @family pipeline
#' @export
#' @examples
#' days <- seq(as.Date("2024-01-01"), as.Date("2024-12-31"), by = "day")
#' es_check_calendar(days) # weekends filled in
#'
#' wk <- days[as.POSIXlt(days)$wday %in% 1:5]
#' set.seed(1)
#' mkt <- rnorm(length(wk), 0, 0.01)
#' mkt[c(1, 30, 60, 90, 120)] <- 0 # holidays carried at the last close
#' es_check_calendar(wk, market = mkt)
es_check_calendar <- function(dates, market = NULL, max_gap = 20) {
  d <- as_date_strict(dates, "dates", "dates")
  es_check(!anyNA(d) && !anyDuplicated(d), "`dates` must be distinct dates without missing values.",
    type = "calendar", fix = "Drop missing and repeated dates, e.g. `sort(unique(stats::na.omit(dates)))`."
  )
  es_check(is.null(market) || is.numeric(market) && length(market) == length(d),
    "`market` must be numeric with one return per date.",
    type = "calendar", fix = "Pass the market return of each date in `dates`, in the same order."
  )
  max_gap <- check_count(max_gap, "max_gap", min = 1)
  o <- order(d)
  fail <- calendar_checks(d[o], market[o], max_gap, "The calendar")
  chk <- c(
    seven_days = "trades on at most six days of the week",
    zero_market = "market return not filled with zeros",
    long_gap = sprintf("no gap longer than %d days", max_gap)
  )
  out <- tibble::tibble(
    check = unname(chk),
    status = ifelse(names(chk) %in% names(fail), "fail", "pass"),
    message = ifelse(names(chk) %in% names(fail), unname(fail[names(chk)]), "")
  )
  out$status[c(FALSE, is.null(market), !is_daily(d[o]))] <- "skip"
  class(out) <- c("es_source_check", class(out))
  out
}

# Patterns no exchange produces, named by check, one message per failure.
# Weekdays come from POSIXlt$wday, so the result does not depend on locale.
calendar_checks <- function(cal, market = NULL, max_gap = 20, what = "The trading calendar") {
  out <- character()
  lt <- as.POSIXlt(cal)
  full <- colSums(table(factor(lt$wday, 0:6), lt$year + 1900L) >= 10) == 7
  if (any(full)) {
    out["seven_days"] <- sprintf(
      "%s has dates on all seven days of the week in %s, %s.", what, fmt_vec(names(full)[full], 3),
      "so weekends were probably filled in and count as trading days"
    )
  }
  z <- which(market %in% 0)
  if (length(z) > max(2, 0.01 * length(cal))) {
    out["zero_market"] <- sprintf(
      "%s has a market return of exactly 0 on %d of %d dates (e.g. %s), %s.", what, length(z), length(cal),
      fmt_vec(format(cal[z]), 3), "the usual sign of holidays filled with the last close"
    )
  }
  gap <- if (is_daily(cal)) which(diff(as.numeric(cal)) > max_gap) else integer()
  if (length(gap)) {
    out["long_gap"] <- sprintf(
      "%s skips more than %d calendar days after %s, so market data are probably missing.",
      what, max_gap, fmt_vec(format(cal[gap]), 3)
    )
  }
  out
}

# The gap rule is for daily data: weekly or monthly calendars are spaced wider.
is_daily <- function(cal) length(cal) < 2 || stats::median(diff(as.numeric(cal))) <= 4

# es_data() warns once per failed check of each calendar it infers.
warn_calendar <- function(cal, market, what) {
  fail <- calendar_checks(cal, market, what = what)
  fix <- c(
    seven_days = "Drop the filled-in rows from the market data, or pass `calendar =` with the exchange's trading days.",
    zero_market = "Drop the filled-in rows from the market data, or pass a checked `calendar =`.",
    long_gap = "Fill the gap in the market data. If the market was closed, pass `calendar =` to keep these dates."
  )
  for (k in names(fail)) es_warn(paste0(fail[[k]], "\ni Fix: ", fix[[k]]), type = "calendar")
}

# ---------------------------------------------------------------------------
# Announcement timing: date-times -> event dates, country by country.

# Each event's exchange: one for all events, or a column of `events` naming
# one per event (NA: none). NULL without `exchange`.
event_exchange <- function(exchange, events) {
  if (is.null(exchange)) {
    return(NULL)
  }
  one <- is.character(exchange) && length(exchange) == 1
  col <- one && exchange %in% names(events)
  es_check(col || inherits(exchange, "es_exchange") || one && toupper(exchange) %in% names(exchange_aliases()),
    "`exchange` must be an exchange (MIC or acronym) or a column of `events` naming one per event.",
    type = "exchange", fix = "Use e.g. `exchange = \"HOSE\"` (see es_exchanges()) or `exchange = \"listing\"`."
  )
  code <- if (col) as.character(events[[exchange]]) else rep("", nrow(events))
  keys <- unique(code[!is.na(code)])
  prof <- lapply(keys, function(k) es_exchange(if (col) k else exchange))
  i <- match(code, keys)
  field <- function(f) vapply(prof, function(p) p[[f]] %||% NA_character_, "")[i]
  list(mic = field("mic"), tz = field("tz"), close = field("close"))
}

# Each event's own closing time "HH:MM" from `after_close`: one time for all
# events, or a column of `events`. NA: none given.
event_close <- function(after_close, events) {
  if (is.null(after_close)) {
    return(rep(NA_character_, nrow(events)))
  }
  if (is_hhmm(after_close)) {
    return(rep(after_close, nrow(events)))
  }
  v <- as.character(events[[after_close]])
  bad <- !is.na(v) & !is_hhmm(v)
  es_check(!any(bad),
    sprintf(
      "Column `%s` (`after_close`) must hold closing times \"HH:MM\", e.g. not %s.",
      after_close, fmt_vec(unique(v[bad]), 3)
    ),
    type = "column_type", fix = "Use 24-hour local times such as \"13:00\", and NA for events without one."
  )
  v
}

is_hhmm <- function(x) is.character(x) & grepl("^([01][0-9]|2[0-3]):[0-5][0-9]$", x)

# Calendar date and clock time of each announcement in its exchange's time
# zone (else its own). A date-time without a zone already holds the local
# clock reading, so it is read as is.
announce_time <- function(raw, tz = NULL) {
  x <- as.POSIXct(raw)
  own <- posix_tz(x)
  z <- if (is.null(tz) || !nzchar(own)) rep(own, length(x)) else ifelse(is.na(tz), own, tz)
  d <- h <- rep(NA_character_, length(x))
  for (k in unique(z)) {
    i <- z == k
    d[i] <- format(x[i], "%Y-%m-%d", tz = k)
    h[i] <- format(x[i], "%H:%M", tz = k)
  }
  list(date = as.Date(d), hhmm = h)
}

# Event dates from announcement date-times: read in each exchange's zone, and
# moved to the next calendar day at or after its close (attribute `late`).
announcement_dates <- function(raw, events, spec, quiet) {
  ex <- event_exchange(spec$exchange, events)
  own <- event_close(spec$after_close, events)
  close <- if (is.null(ex)) own else ifelse(is.na(own), ex$close, own)
  utc <- posix_tz(raw) %in% c("UTC", "GMT", "Etc/UTC", "Etc/GMT", "Etc/Universal", "Zulu")
  if (utc && is.null(ex) && !is.null(spec$after_close)) {
    es_warn(paste0(
      "Event date-times are in UTC, but `after_close` is a local closing time, ",
      "so announcements near the close may land on the wrong day.",
      "\ni Fix: Pass `exchange =` (e.g. \"NYSE\") to read them in the exchange's time zone."
    ), type = "timezone")
  }
  # Profile hours stand in for missing closing times: say which, as they are today's.
  from_ex <- !is.null(ex) & is.na(own) & !is.na(ex$mic)
  none <- unique(ex$mic[from_ex & is.na(ex$close)])
  if (length(none)) {
    es_warn(paste0(
      sprintf("No closing time is recorded for %s, so ", fmt_vec(none)),
      "their announcements are not moved after the close.",
      "\ni Fix: Pass `after_close = \"HH:MM\"`, or a column of `events` with each event's close."
    ), type = "exchange")
  }
  used <- unique(sprintf("%s %s %s", ex$mic, ex$close, ex$tz)[from_ex & !is.na(ex$close)])
  if (length(used)) {
    es_inform(sprintf(
      paste(
        "Announcements at or after the close (%s) move to the next trading day. These are today's hours,",
        "so pass `after_close` where your sample had others (half-day sessions, Ramadan hours, a changed close)."
      ), paste(used, collapse = ", ")
    ), quiet)
  }
  tm <- announce_time(raw, ex$tz)
  late <- !is.na(close) & !is.na(tm$hhmm) & tm$hhmm >= close
  tm$date[late] <- tm$date[late] + 1L
  structure(tm$date, late = late)
}
