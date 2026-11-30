#' Prepare data for an event study
#'
#' `es_data()` is step one of the pipeline `es_data()` -> [es_fit()] ->
#' [es_test()]. It validates long-format return data, places every event on a
#' trading calendar, builds the estimation and event windows, applies the
#' minimum-observation and missing-data rules, and flags overlapping events.
#' Nothing is estimated here.
#'
#' @section Two input layouts:
#' **Calendar layout (recommended).** `returns` has one row per firm and
#' trading date; `events` has one row per event with the firm id and the event
#' (announcement) date. Event time is counted in *trading days* on the trading
#' calendar, so weekends and holidays are skipped automatically.
#'
#' **Event-time layout.** If your data are already aligned (one row per event
#' and relative day), pass the relative-day column via `event_time` and leave
#' `events = NULL`. Each value of `event_id` (or of `firm` when `event_id` is
#' `NULL`) is one event.
#'
#' @section Factor and market columns:
#' Market and factor returns may live in `returns` (repeated on every firm
#' row) or in a separate date-level table passed as `market_data`. They are
#' mapped to *roles* that models refer to:
#' `market` (total market return), `rf` (risk-free rate), and the names of
#' `factors`, e.g. `factors = c(mktrf = "Mkt-RF", smb = "SMB", hml = "HML")`.
#' Built-in models use the roles `market`, `rf`, `mktrf`, `smb`, `hml`, `rmw`,
#' `cma` and `umd`. If `market` and `rf` are supplied and no `mktrf` factor
#' is, `mktrf` is derived as `market - rf`. All returns must be **simple
#' returns in decimal units** (0.01 = 1%).
#'
#' @section Trading calendar:
#' Event time is measured on the trading calendar. By default it is the set
#' of dates with a non-missing market return (from `market_data` if given,
#' otherwise from `returns`); if no market column is given it is every date
#' that appears in `returns`. Supply `calendar` to override, e.g. an
#' exchange calendar. Firm returns missing on a calendar date are treated as
#' missing (thin trading), not skipped, so a stock that did not trade does not
#' shift its own event clock.
#'
#' @section Defaults and their sources:
#' * `estimation_window = c(-250, -11)`: 240 trading days ending ten days
#'   before the event, so pre-event leakage does not contaminate the
#'   benchmark. MacKinlay (1997) uses a 250-day estimation window that ends
#'   before the event window; Brown and Warner (1985) use days -244 to -6.
#' * `event_window = c(-10, 10)`: the span over which abnormal returns are
#'   computed and plotted; test windows (e.g. `c(-1, 1)`) must lie inside it.
#'   MacKinlay (1997) uses -20 to +20 for earnings announcements; shorter
#'   windows give more powerful tests when the event date is known
#'   (Brown and Warner 1985).
#' * `min_estimation = 100`: a conservative rule so that each event's
#'   variance estimate is based on enough data for standardised tests to
#'   behave (Patell's variance factor df/(df - 2) needs more than two
#'   residual degrees of freedom; with too few the factor and the t
#'   approximation are unstable). Lower it for thinly traded samples and say so in your paper.
#' * `max_missing_event = 0`: drop an event if any event-window return is
#'   missing, so every CAR covers the same number of days.
#' * `nontrading_event = "next"`: an event dated on a non-trading day is
#'   first priced on the next trading day. Announcements after the close are
#'   moved to the next day only if you supply date-times and `after_close`.
#' * `overlap = "flag"`: overlapping events of the same firm are kept but
#'   flagged in `$events$overlap`, so the decision stays visible.
#'
#' @param returns Data frame of returns in long format.
#' @param events Data frame of events (calendar layout) with columns `firm`
#'   and `event_date`; extra columns (e.g. firm characteristics) are kept and
#'   carried into [es_car()] output. `NULL` for the event-time layout.
#' @param firm,date,ret Column names of the firm identifier, the trading date
#'   and the firm's simple return. `firm` must have the same name in `returns`
#'   and `events`.
#' @param market Column name of the market return (role `market`), or `NULL`.
#' @param rf Column name of the risk-free rate (role `rf`), or `NULL`.
#' @param factors Named character vector mapping factor roles to column names,
#'   e.g. `c(smb = "SMB", hml = "HML")`. Unnamed entries use the column name
#'   as role.
#' @param market_data Optional date-level data frame holding the `date`,
#'   `market`, `rf` and `factors` columns. Use it when market/factor data come
#'   from a separate file.
#' @param event_date Column name of the event date in `events`.
#' @param event_id Optional column name of a unique event identifier (in
#'   `events` for the calendar layout, in `returns` for the event-time
#'   layout). Defaults to `"<firm>_<event_date>"` (calendar) or the firm id
#'   (event time).
#' @param event_time Column name of relative trading day (0 = event day) for
#'   the event-time layout; `NULL` for the calendar layout.
#' @param estimation_window,event_window Integer vectors `c(start, end)` in
#'   trading days relative to the event. The two windows must not overlap.
#'   The estimation window normally precedes the event window; a post-event
#'   estimation window (e.g. `c(11, 250)`) is allowed for samples where the
#'   pre-event period is unrepresentative, such as IPOs.
#' @param min_estimation Minimum number of non-missing estimation-window
#'   returns required to keep an event.
#' @param max_missing_event Maximum number of missing returns allowed in the
#'   event window.
#' @param calendar Optional vector of trading dates (calendar layout only).
#' @param nontrading_event What to do when an event date is not a trading
#'   day: `"next"` trading day, `"previous"` trading day, or `"drop"` the
#'   event.
#' @param overlap How to treat events of the same firm whose event windows
#'   overlap, or whose estimation window contains another event's event
#'   window: `"flag"` (keep, mark in `$events$overlap` as
#'   `"overlapping_event_window"`, `"contaminated_estimation"` or `"both"`),
#'   `"drop"` (drop every event whose estimation window is contaminated, and
#'   every event whose event window overlaps an earlier event of the same
#'   firm), or `"error"`. The two conditions are checked independently.
#' @param after_close Optional exchange closing time `"HH:MM"`. When
#'   `event_date` holds date-times (POSIXct), events at or after this local
#'   time are moved to the next calendar day before rolling to a trading day.
#'   Date-times are converted to dates in their own time zone (`tzone`
#'   attribute), never in UTC.
#' @param quiet If `TRUE`, suppress the message that summarises dropped
#'   events.
#' @param source Optional data-source adapter: an [es_source()] object or
#'   the name of a registered source. The source supplies `returns`,
#'   `events` and `market_data` in the canonical shape of [es_contract()], so
#'   `returns`, `market_data`, `event_time` and the column-name arguments
#'   (`firm`, `date`, `ret`, `market`, `rf`, `factors`, `event_date`,
#'   `event_id`) are not used; roles are taken from the canonical column
#'   names. `events`, if given, is passed to the source's `fetch()`.
#' @param source_args Named list of further arguments for the source's
#'   `fetch()` (e.g. date ranges, a connection object).
#'
#' @return An object of class `es_data`: a list with
#' \describe{
#'   \item{panel}{tibble, one row per usable event and relative day in the
#'     estimation and event windows: `event_id`, `firm`, `event_time`,
#'     `date`, `window` (`"estimation"` or `"event"`), `ret`, and one column
#'     per available role.}
#'   \item{events}{tibble, one row per input event with `event_id`, `firm`,
#'     `event_date`, `trading_date`, `n_estimation`, `n_event_missing`,
#'     `overlap`, `status` (`"ok"` or `"dropped"`), `reason`, plus any extra
#'     event columns.}
#'   \item{spec}{list of the settings used.}
#'   \item{calendar}{the trading calendar (calendar layout), else `NULL`.}
#'   \item{returns, market}{calendar layout only: the full validated firm
#'     return history (`firm`, `date`, `ret`) and the date-level
#'     market/factor table, before any event filters. Used by
#'     [es_calendar_time()], which must not inherit the estimation-window
#'     requirements. `NULL` for the event-time layout.}
#' }
#'
#' @references
#' Brown, S. J., & Warner, J. B. (1985). Using daily stock returns: The case
#' of event studies. *Journal of Financial Economics*, 14(1), 3-31.
#'
#' MacKinlay, A. C. (1997). Event studies in economics and finance.
#' *Journal of Economic Literature*, 35(1), 13-39.
#'
#' @seealso [es_fit()], [event_study()], [es_simulate()].
#' @family pipeline
#' @export
#' @examples
#' d <- es_data(sim_returns, sim_events, market = "mkt")
#' d
#'
#' # Factor data in a separate table, Fama-French roles
#' d_ff <- es_data(
#'   sim_returns[, c("firm", "date", "ret")], sim_events,
#'   market_data = sim_factors, market = "mkt", rf = "rf",
#'   factors = c(smb = "smb", hml = "hml", rmw = "rmw", cma = "cma",
#'               umd = "umd")
#' )
#'
#' # Data already in event time
#' et <- es_data(sim_event_time, event_time = "event_time", market = "mkt")
es_data <- function(returns = NULL, events = NULL,
                    firm = "firm", date = "date", ret = "ret",
                    market = NULL, rf = NULL, factors = NULL,
                    market_data = NULL,
                    event_date = "event_date", event_id = NULL,
                    event_time = NULL,
                    estimation_window = c(-250L, -11L),
                    event_window = c(-10L, 10L),
                    min_estimation = 100L, max_missing_event = 0L,
                    calendar = NULL,
                    nontrading_event = c("next", "previous", "drop"),
                    overlap = c("flag", "drop", "error"),
                    after_close = NULL,
                    quiet = FALSE, source = NULL, source_args = list()) {
  if (!is.null(source)) {
    return(es_data_from_source(
      source, source_args, events, returns, market_data, event_time,
      estimation_window = estimation_window, event_window = event_window,
      min_estimation = min_estimation, max_missing_event = max_missing_event,
      calendar = calendar, nontrading_event = nontrading_event,
      overlap = overlap, after_close = after_close, quiet = quiet
    ))
  }

  # 1. Arguments -------------------------------------------------------------
  es_check(!is.null(returns), "`returns` is required (or supply a data `source`).",
           fix = "Pass a long-format data frame of returns, or `source =` an es_source adapter.")
  check_data_frame(returns, "returns")
  for (a in c("firm", "ret")) check_string(get(a), a)
  for (a in c("market", "rf", "event_id", "event_time")) check_string(get(a), a, null_ok = TRUE)
  nontrading_event <- match_choice(nontrading_event, c("next", "previous", "drop"),
                                   "nontrading_event")
  overlap <- match_choice(overlap, c("flag", "drop", "error"), "overlap")
  estimation_window <- check_window(estimation_window, "estimation_window")
  event_window <- check_window(event_window, "event_window")
  min_estimation <- check_count(min_estimation, "min_estimation", min = 1)
  max_missing_event <- check_count(max_missing_event, "max_missing_event", min = 0)
  es_check(is.null(after_close) ||
             (is.character(after_close) && length(after_close) == 1 &&
                grepl("^([01][0-9]|2[0-3]):[0-5][0-9]$", after_close)),
           "`after_close` must be a time string \"HH:MM\" (24-hour), e.g. \"16:00\".",
           fix = "Use the exchange closing time in the event time zone.")
  # Overlapping windows would let the event itself shape its own benchmark.
  es_check(estimation_window[2] < event_window[1] || estimation_window[1] > event_window[2],
           sprintf("The estimation window %s overlaps the event window %s.",
                   window_label(estimation_window), window_label(event_window)),
           type = "window",
           fix = sprintf("Make the windows disjoint, e.g. `estimation_window = c(%d, %d)`.",
                         estimation_window[1], event_window[1] - 1L))
  es_check(diff(estimation_window) + 1L >= min_estimation,
           sprintf("The estimation window %s is shorter than `min_estimation = %d`, so no event could qualify.",
                   window_label(estimation_window), min_estimation),
           type = "window", fix = "Lengthen `estimation_window` or lower `min_estimation`.")

  roles <- resolve_roles(market, rf, factors)
  spec <- list(
    estimation_window = estimation_window, event_window = event_window,
    min_estimation = min_estimation, max_missing_event = max_missing_event,
    nontrading_event = nontrading_event, overlap = overlap, after_close = after_close,
    columns = list(firm = firm, date = date, ret = ret, event_date = event_date,
                   event_id = event_id, event_time = event_time),
    roles = roles
  )

  # 2. Panel: one row per event x relative day in both windows ---------------
  if (is.null(event_time)) {
    built <- build_calendar_layout(returns, events, firm, date, ret, roles,
                                   market_data, event_date, event_id, calendar, spec)
    spec$layout <- "calendar"
  } else {
    es_check(is.null(events), "`events` must be NULL when `event_time` is supplied.",
             fix = "Drop `events =`; event covariates can be joined to es_car() output by `event_id`.")
    es_check(is.null(market_data), "`market_data` is only supported for calendar dates.",
             fix = "Join market/factor columns onto `returns` by relative day.")
    built <- build_event_time_layout(returns, firm, ret, roles, event_id, event_time, date, spec)
    spec$layout <- "event_time"
  }

  # 3. Event rules: overlap, then minimum-data rules -------------------------
  ev <- flag_overlaps(built$events, spec)
  flagged <- ev$overlap != "none" & ev$status == "ok"
  es_check(overlap != "error" || !any(flagged),
           sprintf("%d events overlap another event of the same firm: %s.",
                   sum(flagged), fmt_vec(ev$event_id[flagged])),
           type = "overlap",
           fix = "Use `overlap = \"flag\"` to keep and mark them, or `overlap = \"drop\"`.")
  if (overlap == "drop") {
    drop <- flagged & ev$overlap_drop
    ev$status[drop] <- "dropped"
    ev$reason[drop] <- paste0("overlap: ", ev$overlap[drop])
  }
  ev$overlap_drop <- ev$event_day <- NULL
  ev <- apply_count_rules(ev, built$panel, spec)
  es_check(any(ev$status == "ok"),
           sprintf("No usable events: all %d were dropped (%s).", nrow(ev), summarise_reasons(ev)),
           type = "no_events",
           fix = "Common fixes: longer return histories, a lower `min_estimation`, or matching firm ids and date formats between `returns` and `events`.")
  report_drops(ev, quiet)

  panel <- built$panel[built$panel$event_id %in% ev$event_id[ev$status == "ok"], , drop = FALSE]
  structure(list(panel = tibble::as_tibble(panel), events = tibble::as_tibble(ev),
                 spec = spec, calendar = built$calendar,
                 returns = built$returns, market = built$market),
            class = "es_data")
}

# es_data(source = ): fetch canonical tables, then map canonical names to roles.
es_data_from_source <- function(source, source_args, events, returns, market_data,
                                event_time, ...) {
  es_check(is.null(returns) && is.null(market_data) && is.null(event_time),
           "Use either `source` or `returns`/`market_data`/`event_time`, not both.",
           fix = "Drop `returns =` (the source supplies it), or drop `source =`.")
  es_check(is.list(source_args), "`source_args` must be a named list.",
           fix = "Use e.g. `source_args = list(start = \"2020-01-01\")`.")
  res <- fetch_source(source, events, source_args)
  md <- res$market_data
  roles <- contract_roles(if (is.null(md)) res$returns else md, returns = is.null(md))
  fac <- setdiff(roles, c("market", "rf"))
  out <- es_data(
    res$returns, res$events, market_data = md,
    market = if ("market" %in% roles) "market",
    rf = if ("rf" %in% roles) "rf",
    factors = if (length(fac)) stats::setNames(fac, fac),
    event_id = if ("event_id" %in% names(res$events)) "event_id", ...
  )
  out$spec$source <- res$source[c("name", "version", "contract")]
  out
}

# ---------------------------------------------------------------------------
# Roles: models refer to roles ("market", "smb", ...), never to column names.

builtin_roles <- c("market", "rf", "mktrf", "smb", "hml", "rmw", "cma", "umd")

resolve_roles <- function(market, rf, factors) {
  roles <- c(market = market, rf = rf)
  if (is.null(factors)) return(roles)
  es_check(is.character(factors) && !anyNA(factors),
           "`factors` must be a character vector of column names.",
           fix = "Use e.g. `factors = c(smb = \"SMB\", hml = \"HML\")`.")
  nm <- names(factors) %||% factors
  nm[!nzchar(nm)] <- factors[!nzchar(nm)]
  reserved <- intersect(nm, c("market", "rf", "ret", "firm", "date", "event_id",
                              "event_time", "window"))
  es_check(!length(reserved),
           sprintf("Factor role name%s %s reserved.", plural(length(reserved)), fmt_vec(reserved)),
           fix = "Pass the market return via `market =` and the risk-free rate via `rf =`; rename other factors.")
  es_check(!anyDuplicated(nm), "`factors` role names must be unique.")
  c(roles, stats::setNames(factors, nm))
}

# Relative days covered by the panel and the window each belongs to.
panel_offsets <- function(spec) {
  est <- seq(spec$estimation_window[1], spec$estimation_window[2])
  evt <- seq(spec$event_window[1], spec$event_window[2])
  list(t = c(est, evt), window = rep(c("estimation", "event"), c(length(est), length(evt))))
}

# ---------------------------------------------------------------------------
# Calendar layout: firm-date returns plus an events table.

build_calendar_layout <- function(returns, events, firm, date, ret, roles,
                                  market_data, event_date, event_id,
                                  calendar, spec) {
  check_string(date, "date")
  check_string(event_date, "event_date")
  es_check(!is.null(events), "`events` is required for calendar-date data.",
           fix = "Pass a data frame with columns `firm` and `event_date`, or set `event_time =` if `returns` is already in event time.")
  check_data_frame(events, "events")
  check_columns(returns, c(firm = firm, date = date, ret = ret), "returns")
  src_name <- if (is.null(market_data)) "returns" else "market_data"
  src <- market_data %||% returns
  if (!is.null(market_data)) {
    check_data_frame(market_data, "market_data")
    check_columns(market_data, c(date = date), "market_data")
  }
  if (length(roles)) check_columns(src, roles, src_name, args = role_args(roles))

  # Firm returns
  es_check(!anyNA(returns[[firm]]), sprintf("Column `%s` (`firm`) in `returns` has missing ids.", firm),
           type = "missing_value", fix = "Remove or fill rows with missing firm ids.")
  r <- data.frame(firm = as.character(returns[[firm]]),
                  date = as_date_strict(returns[[date]], date, "date"),
                  ret = returns[[ret]], stringsAsFactors = FALSE)
  check_numeric_col(r$ret, ret, "ret")
  check_return_scale(r$ret, ret, "ret")
  es_check(!anyNA(r$date), sprintf("Column `%s` (`date`) in `returns` has missing dates.", date),
           type = "missing_value", fix = "Remove rows with missing dates.")
  # numeric firm-date key: far faster than duplicated() on a data frame
  dup <- duplicated(match(r$firm, unique(r$firm)) * 1e6 + as.numeric(r$date))
  es_check(!any(dup),
           sprintf("`returns` has %d duplicated firm-date rows, e.g. firm `%s` on %s.",
                   sum(dup), r$firm[dup][1], format(r$date[dup][1])),
           type = "duplicate",
           fix = "Keep one return per firm and date (check duplicated share classes or merge artefacts).")

  dtab <- build_date_table(src, src_name, date, roles)

  # Trading calendar: event time counts trading days, so it must come from
  # the market (dates with a market return), not from each firm's own rows;
  # otherwise a stock that did not trade would shift its own event clock.
  cal <- if (!is.null(calendar)) as_date_strict(calendar, "calendar", "calendar") else
    if ("market" %in% names(roles)) dtab$date[!is.na(dtab$market)] else
      if (length(roles)) dtab$date else r$date
  cal <- sort(unique(cal[!is.na(cal)]))
  es_check(length(cal) >= 2, "The trading calendar has fewer than two dates.", type = "calendar",
           fix = "Check the `date` column and the market return column for missing values.")

  # Events
  check_columns(events, c(firm = firm, event_date = event_date), "events")
  es_check(!anyNA(events[[firm]]), sprintf("Column `%s` (`firm`) in `events` has missing ids.", firm),
           type = "missing_value", fix = "Remove events with missing firm ids.")
  raw <- events[[event_date]]
  ed <- as_date_strict(raw, event_date, "event_date")
  if (!is.null(spec$after_close)) {
    es_check(inherits(raw, "POSIXt"),
             "`after_close` needs event date-times (POSIXct), but `event_date` holds dates.",
             type = "column_type",
             fix = "Store announcement times as POSIXct in the exchange time zone, or drop `after_close`.")
    late <- !is.na(raw) & posix_hhmm(raw) >= spec$after_close
    ed[late] <- ed[late] + 1L
  }
  es_check(!anyNA(ed), sprintf("Column `%s` (`event_date`) in `events` has missing dates.", event_date),
           type = "missing_value", fix = "Remove events without a date.")
  if (is.null(event_id)) {
    eid <- paste(events[[firm]], format(ed), sep = "_")
    es_check(!anyDuplicated(eid),
             sprintf("`events` has duplicated firm-date events, e.g. `%s`.", eid[duplicated(eid)][1]),
             type = "duplicate",
             fix = "Remove duplicates, or supply a unique `event_id` column if they are genuinely distinct.")
  } else {
    check_columns(events, c(event_id = event_id), "events")
    eid <- as.character(events[[event_id]])
    es_check(!anyNA(eid) && !anyDuplicated(eid),
             sprintf("Column `%s` (`event_id`) must be unique and non-missing.", event_id),
             type = "duplicate", fix = "Make the event id unique, e.g. paste firm and date.")
  }
  ev <- data.frame(event_id = eid, firm = as.character(events[[firm]]), event_date = ed,
                   stringsAsFactors = FALSE)

  # Roll each event onto the calendar (index of its trading day 0)
  idx <- switch(spec$nontrading_event,
                `next` = findInterval(as.numeric(ed) - 0.5, as.numeric(cal)) + 1L,
                previous = findInterval(as.numeric(ed), as.numeric(cal)),
                drop = match(ed, cal))
  outside <- (ed < cal[1] | ed > cal[length(cal)]) & is.na(match(ed, cal))
  idx[outside | idx < 1L | idx > length(cal)] <- NA_integer_
  ev$trading_date <- cal[idx]
  ev$status <- "ok"
  ev$reason <- NA_character_
  ev <- set_drop(ev, !ev$firm %in% r$firm, "firm not found in returns")
  ev <- set_drop(ev, outside, "event date outside the trading calendar")
  ev <- set_drop(ev, is.na(idx), "event date is not a trading day (nontrading_event = \"drop\")")
  ev$event_day <- idx
  extra <- setdiff(names(events), c(firm, event_date, event_id, reserved_event_cols))
  if (length(extra)) ev <- cbind(ev, as.data.frame(events[extra], stringsAsFactors = FALSE))

  # Panel: look up each event's relative days by an integer firm-day key
  ok <- which(ev$status == "ok")
  off <- panel_offsets(spec)
  r_day <- match(r$date, cal)
  r <- r[!is.na(r_day), , drop = FALSE]
  r_day <- r_day[!is.na(r_day)]
  firms <- unique(r$firm)
  key <- function(f, d) (match(f, firms) - 1) * (length(cal) + 1) + d
  p_day <- rep(idx[ok], each = length(off$t)) + off$t
  p_day[p_day < 1L | p_day > length(cal)] <- NA
  p_firm <- rep(ev$firm[ok], each = length(off$t))
  panel <- data.frame(event_id = rep(ev$event_id[ok], each = length(off$t)), firm = p_firm,
                      event_time = rep(off$t, length(ok)), date = cal[p_day],
                      window = rep(off$window, length(ok)),
                      ret = r$ret[match(key(p_firm, p_day), key(r$firm, r_day))],
                      stringsAsFactors = FALSE)
  dpos <- match(panel$date, dtab$date)
  for (rl in setdiff(names(dtab), "date")) panel[[rl]] <- dtab[[rl]][dpos]

  list(panel = panel, events = ev, calendar = cal,
       returns = tibble::as_tibble(r), market = tibble::as_tibble(dtab))
}

# Drop still-usable events where `cond` holds; `why` is one reason or one per event.
set_drop <- function(ev, cond, why) {
  cond <- cond & ev$status == "ok"
  ev$status[cond] <- "dropped"
  ev$reason[cond] <- if (length(why) > 1) why[cond] else why
  ev
}

reserved_event_cols <- c("event_id", "firm", "event_date", "trading_date", "event_day",
                         "status", "reason", "overlap", "n_estimation", "n_event_missing")

role_args <- function(roles) {
  ifelse(names(roles) %in% c("market", "rf"), names(roles),
         paste0("factors[\"", names(roles), "\"]"))
}

# One row per date. Market/factor values repeated on firm rows must agree
# within a date; disagreement means a bad merge, so it is an error.
build_date_table <- function(src, src_name, date, roles) {
  tab <- data.frame(date = as_date_strict(src[[date]], date, "date"))
  for (rl in names(roles)) {
    v <- src[[roles[[rl]]]]
    check_numeric_col(v, roles[[rl]], rl)
    check_return_scale(v, roles[[rl]], rl)
    tab[[rl]] <- v
  }
  tab <- tab[!is.na(tab$date), , drop = FALSE]
  if (ncol(tab) > 1) {
    vals <- as.matrix(tab[-1])
    complete <- stats::complete.cases(vals)
    # representative row per date: its first complete row, else its first row
    o <- order(tab$date, !complete)
    first <- o[!duplicated(tab$date[o])]
    rep_row <- first[match(tab$date, tab$date[first])]
    conflict <- complete &
      rowSums(abs(vals - vals[rep_row, , drop = FALSE]) > 1e-12 * pmax(1, abs(vals)), na.rm = TRUE) > 0
    es_check(!any(conflict),
             sprintf("Market/factor values in `%s` differ across rows of the same date, e.g. %s.",
                     src_name, format(tab$date[conflict][1])),
             type = "duplicate",
             fix = "They must be identical on every row of a date; check the merge, or pass them via `market_data`.")
    tab <- tab[sort(first), , drop = FALSE]
  } else {
    tab <- tab[!duplicated(tab$date), , drop = FALSE]
  }
  tab <- tab[order(tab$date), , drop = FALSE]
  rownames(tab) <- NULL
  if (all(c("market", "rf") %in% names(tab)) && !"mktrf" %in% names(roles)) {
    tab$mktrf <- tab$market - tab$rf
  }
  tab
}

# ---------------------------------------------------------------------------
# Event-time layout: rows already indexed by relative day.

build_event_time_layout <- function(returns, firm, ret, roles, event_id,
                                    event_time, date, spec) {
  check_columns(returns, c(firm = firm, ret = ret, event_time = event_time,
                           event_id = event_id), "returns")
  if (length(roles)) check_columns(returns, roles, "returns", args = role_args(roles))
  et <- returns[[event_time]]
  es_check(is.numeric(et) && !anyNA(et) && all(abs(et - round(et)) < 1e-8),
           sprintf("Column `%s` (`event_time`) must be whole numbers without missing values.", event_time),
           type = "column_type", fix = "Use integer relative trading days, 0 = event day.")
  es_check(!anyNA(returns[[firm]]), sprintf("Column `%s` (`firm`) has missing ids.", firm),
           type = "missing_value", fix = "Remove rows with missing firm ids.")
  id <- as.character(returns[[event_id %||% firm]])
  es_check(!anyNA(id), sprintf("Column `%s` (`event_id`) has missing ids.", event_id),
           type = "missing_value", fix = "Remove rows with missing event ids.")
  check_numeric_col(returns[[ret]], ret, "ret")
  check_return_scale(returns[[ret]], ret, "ret")

  has_date <- !is.null(date) && date %in% names(returns)
  r <- data.frame(event_id = id, firm = as.character(returns[[firm]]),
                  event_time = as.integer(round(et)), ret = returns[[ret]],
                  date = if (has_date) as_date_strict(returns[[date]], date, "date") else as.Date(NA),
                  stringsAsFactors = FALSE)
  for (rl in names(roles)) {
    v <- returns[[roles[[rl]]]]
    check_numeric_col(v, roles[[rl]], rl)
    check_return_scale(v, roles[[rl]], rl)
    r[[rl]] <- v
  }
  if (all(c("market", "rf") %in% names(roles)) && !"mktrf" %in% names(roles)) {
    r$mktrf <- r$market - r$rf
  }
  key <- paste(r$event_id, r$event_time, sep = "\r")
  dup <- duplicated(key)
  es_check(!any(dup),
           sprintf("`returns` has duplicated event/relative-day rows, e.g. event `%s` day %d.",
                   r$event_id[dup][1], r$event_time[dup][1]),
           type = "duplicate",
           fix = if (is.null(event_id)) "Each firm is one event; if a firm has several events, supply `event_id =`." else
             "Keep one row per event and relative day.")
  es_check(all(tapply(r$firm, r$event_id, function(z) length(unique(z))) == 1),
           "Some event ids map to more than one firm.", type = "duplicate",
           fix = "Make `event_id` unique per event (one firm per event).")

  ids <- unique(r$event_id)
  d0 <- r$date[r$event_time == 0L][match(ids, r$event_id[r$event_time == 0L])]
  ev <- data.frame(event_id = ids, firm = r$firm[match(ids, r$event_id)],
                   event_date = d0, trading_date = d0, status = "ok",
                   reason = NA_character_, event_day = NA_integer_, stringsAsFactors = FALSE)

  off <- panel_offsets(spec)
  p_id <- rep(ids, each = length(off$t))
  p_t <- rep(off$t, length(ids))
  pos <- match(paste(p_id, p_t, sep = "\r"), key)
  panel <- data.frame(event_id = p_id, firm = ev$firm[match(p_id, ev$event_id)],
                      event_time = p_t, date = r$date[pos],
                      window = rep(off$window, length(ids)), ret = r$ret[pos],
                      stringsAsFactors = FALSE)
  for (rl in setdiff(names(r), names(panel))) panel[[rl]] <- r[[rl]][pos]
  list(panel = panel, events = ev, calendar = NULL)
}

# ---------------------------------------------------------------------------
# Rules applied after the panel is built

# Two independent conditions per event (same firm only):
# * its event window overlaps another event's event window, and
# * another event's event window falls inside its estimation window.
# `overlap_drop` marks events to drop under overlap = "drop": every
# contaminated event, and every overlapping event except the earliest.
flag_overlaps <- function(ev, spec) {
  ev$overlap <- "none"
  ev$overlap_drop <- FALSE
  ok <- which(ev$status == "ok" & !is.na(ev$event_day))
  ew <- spec$event_window
  esw <- spec$estimation_window
  for (ix in split(ok, ev$firm[ok])) {
    if (length(ix) < 2) next
    ix <- ix[order(ev$event_day[ix])]
    d <- ev$event_day[ix]
    for (j in seq_along(ix)) {
      o <- seq_along(ix)[-j]
      ov <- o[abs(d[o] - d[j]) <= diff(ew)]
      cont <- o[d[o] + ew[2] >= d[j] + esw[1] & d[o] + ew[1] <= d[j] + esw[2]]
      ev$overlap[ix[j]] <- c("none", "overlapping_event_window", "contaminated_estimation",
                             "both")[1 + (length(ov) > 0) + 2 * (length(cont) > 0)]
      ev$overlap_drop[ix[j]] <- length(cont) > 0 || any(ov < j)
    }
  }
  ev
}

apply_count_rules <- function(ev, panel, spec) {
  is_est <- panel$window == "estimation"
  n_est <- tapply(!is.na(panel$ret[is_est]), panel$event_id[is_est], sum)
  n_miss <- tapply(is.na(panel$ret[!is_est]), panel$event_id[!is_est], sum)
  ev$n_estimation <- as.integer(n_est[ev$event_id])
  ev$n_event_missing <- as.integer(n_miss[ev$event_id])
  low <- !is.na(ev$n_estimation) & ev$n_estimation < spec$min_estimation
  ev <- set_drop(ev, low, sprintf("insufficient estimation data (%d < min_estimation = %d)",
                                  ev$n_estimation, spec$min_estimation))
  miss <- !is.na(ev$n_event_missing) & ev$n_event_missing > spec$max_missing_event
  set_drop(ev, miss, sprintf("missing event-window returns (%d > max_missing_event = %d)",
                             ev$n_event_missing, spec$max_missing_event))
}

# "reason: count; ..." with the detail in parentheses stripped.
summarise_reasons <- function(ev) {
  d <- ev$reason[ev$status == "dropped"]
  if (!length(d)) return("none")
  tab <- sort(table(sub(" \\(.*$", "", d)), decreasing = TRUE)
  paste(sprintf("%s: %d", names(tab), as.integer(tab)), collapse = "; ")
}

report_drops <- function(ev, quiet) {
  nd <- sum(ev$status == "dropped")
  nf <- sum(ev$status == "ok" & ev$overlap != "none")
  if (nd) es_inform(sprintf("Dropped %d of %d events (%s). See `$events` for details.",
                            nd, nrow(ev), summarise_reasons(ev)), quiet)
  if (nf) es_inform(sprintf("%d kept events overlap another event of the same firm (see `$events$overlap`).",
                            nf), quiet)
}

#' @export
print.es_data <- function(x, ...) {
  ev <- x$events
  sp <- x$spec
  ok <- ev$status == "ok"
  roles <- available_roles(x)
  cat("<es_data> finance event study data\n")
  cat(sprintf("  Layout:            %s\n", sp$layout))
  cat(sprintf("  Events:            %d usable of %d (%d firms)\n", sum(ok), nrow(ev),
              length(unique(ev$firm[ok]))))
  cat(sprintf("  Estimation window: %s, min %d obs\n", window_label(sp$estimation_window),
              sp$min_estimation))
  cat(sprintf("  Event window:      %s\n", window_label(sp$event_window)))
  cat(sprintf("  Roles available:   %s\n",
              if (length(roles)) paste(roles, collapse = ", ") else "(none: only constant-mean model)"))
  if (!is.null(x$calendar)) {
    cat(sprintf("  Trading calendar:  %d days, %s to %s\n", length(x$calendar),
                format(min(x$calendar)), format(max(x$calendar))))
  }
  if (!all(ok)) cat(sprintf("  Dropped:           %s\n", summarise_reasons(ev)))
  nf <- sum(ok & ev$overlap != "none")
  if (nf) cat(sprintf("  Overlap flags:     %d events\n", nf))
  invisible(x)
}

#' @export
summary.es_data <- function(object, ...) {
  print(object, ...)
  invisible(object$events)
}

available_roles <- function(x) {
  intersect(names(x$panel), c(builtin_roles, names(x$spec$roles)))
}
