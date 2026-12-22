#' Prepare data for an event study
#'
#' `es_data()` is step one of the pipeline `es_data()` -> [es_fit()] ->
#' [es_test()]. It validates long-format return data, places every event on a
#' trading calendar, builds the estimation and event windows, applies the
#' minimum-observation and missing-data rules, and handles overlapping events.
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
#' `cma` and `umd`, and the further roles that [es_factor_roles()] lists
#' for each model. If `market` and `rf` are supplied and no `mktrf` factor
#' is, `mktrf` is derived as `market - rf`. All returns must be **simple
#' returns in decimal units** (0.01 = 1%); see "Return definitions" for log
#' and excess returns and for building returns from prices.
#'
#' @section Return definitions:
#' Inputs are simple decimal returns (or prices, see `price`). Three
#' choices then define the returns every later step works with, applied in
#' this order to firm, market and risk-free returns alike:
#' 1. **Scale** (`return_type`). `"simple"` (default) or `"log"`
#'    (\eqn{\log(1+R)}). Log returns add up over time, so a log CAR is an
#'    exact multi-day return and is less skewed; simple returns aggregate
#'    across firms, so portfolio and calendar-time results need them
#'    (Campbell, Lo and MacKinlay 1997, ch. 1 and 4). Long-short factors
#'    (`smb`, `hml`, ...) are left as supplied; `mktrf` is derived from the
#'    rescaled `market` and `rf` unless you supply it.
#' 2. **Excess returns** (`excess = TRUE`). Subtract `rf` from firm and
#'    market returns. The `rf` role is then zero, so models that already
#'    work in excess returns (`"capm"`, `"ff3"`, ...) are unchanged, while
#'    `"mean"` and `"market"` become their excess-return versions (Jensen
#'    1968).
#' 3. **Outliers** (`winsorize` or `trim`). Pooled over all firm-day
#'    returns in `returns`. Winsorizing clips returns to the tail
#'    percentiles; trimming sets them to missing, so the missing-data rules
#'    apply. To winsorize CARs across events instead, use the arguments of
#'    the same name in [es_test()].
#'
#' [es_car()] sums abnormal returns on either scale; [es_bhar()] always
#' compounds on the simple scale.
#'
#' **Thin trading.** `min_estimation` drops events with too few
#' non-missing estimation returns; `max_zero_returns` also drops events
#' whose share of zero returns in the estimation window is too high, the
#' usual sign of a stock that rarely trades (Lesmond, Ogden and Trzcinka
#' 1999). The share is reported in `$events$zero_share`. Where vendors carry
#' the last close forward on days without a trade, as in many emerging
#' markets, `zero_volume = "missing"` with `volume` turns those days into
#' missing returns, and `trade_to_trade = TRUE` then spans them.
#'
#' @section Trading calendar:
#' Event time is measured on the trading calendar. By default it is the set
#' of dates with a non-missing market return (from `market_data` if given,
#' otherwise from `returns`); if no market column is given it is every date
#' that appears in `returns`. Supply `calendar` to override, e.g. an
#' exchange calendar. Firm returns missing on a calendar date are treated as
#' missing (thin trading), not skipped, so a stock that did not trade does not
#' shift its own event clock. In multi-country samples with `market_by`, each
#' event uses the calendar of its own index.
#'
#' Taking the calendar from the market index works in every country: it holds
#' the days that market actually traded, whatever its weekend (Sunday to
#' Thursday in Egypt and Bangladesh), its holidays (Lunar New Year, Eid,
#' Diwali) or its unscheduled closures. Event and estimation windows of the
#' same firm are compared in calendar dates, so overlap rules hold when a
#' firm's events are counted on different calendars.
#'
#' Data problems shift this clock without any error, so `es_data()` warns
#' when
#' * a firm return falls on a date its calendar lacks, inside the
#'   calendar's span. That return is dropped, and if the market data simply
#'   miss a day the market was open, every later day moves one step in
#'   event time.
#' * a calendar it infers fails [es_check_calendar()]: trading on all seven
#'   days of the week (weekends filled in), many exactly zero market returns
#'   (holidays filled with the last close), or a gap of more than 20
#'   calendar days. A calendar you pass as `calendar` is taken as given.
#'
#' Drop reasons in `$events$reason` count the days a window reaches outside
#' the trading calendar, where more data, not a looser rule, is the fix.
#'
#' @section Announcement times:
#' Give `event_date` as date-times (POSIXct) to place announcements made
#' after the close on the next trading day. Day 0 then depends on the local
#' clock of the exchange, which `exchange` supplies: each announcement is
#' read in the exchange's time zone (so times stored in UTC, as most news
#' feeds store them, land on the right local day, daylight saving
#' included), and its closing time from [es_exchange()] is the default for
#' `after_close`. A date-time without a time zone is read as the exchange's
#' local clock. In multi-country samples, name a column of `events` that
#' holds each event's exchange.
#'
#' The profiles hold today's hours. Where your sample had others, give
#' `after_close` as a column of `events` with each event's close: half-day
#' sessions before holidays (the NYSE closes at 13:00 the day after
#' Thanksgiving), shorter sessions during Ramadan in Pakistan and
#' Bangladesh, a late close on Korea's college entrance exam day, or a
#' changed close (Tokyo moved from 15:00 to 15:30 on 5 November 2024).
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
#'   moved to the next day only if you supply date-times and `after_close`
#'   or `exchange`.
#' * `overlap = "mask"`: a firm's other events stay out of its benchmark
#'   without losing any event. The estimation-window days that fall in
#'   another event window of the same firm are set to missing, the effect of
#'   one dummy per contaminated day (Karafiath 1988). Dropping such events
#'   instead costs power (Aktas, de Bodt and Cousin 2007) and, with periodic
#'   events, keeps only each firm's first one ([es_exclusion_sim()]).
#'   Overlaps stay flagged in `$events$overlap`, so the decision stays visible.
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
#'   layout). Defaults to an `event_id` column of `events` if there is one,
#'   else `"<firm>_<event_date>"` (calendar), or to the firm id
#'   (event time).
#' @param event_time Column name of relative trading day (0 = event day) for
#'   the event-time layout; `NULL` for the calendar layout.
#' @param estimation_window,event_window Integer vectors `c(start, end)` in
#'   trading days relative to the event. The two windows must not overlap.
#'   The estimation window normally precedes the event window; a post-event
#'   estimation window (e.g. `c(11, 250)`) is allowed for samples where the
#'   pre-event period is unrepresentative, such as IPOs.
#'
#'   **Per-event windows** (calendar layout): give the names of a start and
#'   an end column of `events` instead, e.g.
#'   `event_window = c("ew_start", "ew_end")`, for either window or both.
#'   Each event is then fitted on its own estimation window and its abnormal
#'   returns cover its own event window, as in eventstudytools.com request
#'   files ([es_read_arc()]). The columns are kept in `$events` as
#'   `estimation_start`, `estimation_end`, `event_start` and `event_end`;
#'   `$spec` holds the span of all windows. A test window keeps, for each
#'   event, the days inside that event's own window (`n_days` in [es_car()]),
#'   so `window = d$spec$event_window` tests every event over its full
#'   window. [es_att()] needs one window pair.
#' @param min_estimation Minimum number of non-missing estimation-window
#'   returns required to keep an event.
#' @param max_missing_event Maximum number of missing returns allowed in the
#'   event window.
#' @param calendar Optional vector of trading dates (calendar layout only), or
#'   with `market_by` a list of them named by its values, one per exchange.
#' @param nontrading_event What to do when an event date is not a trading
#'   day: `"next"` trading day, `"previous"` trading day, or `"drop"` the
#'   event.
#' @param overlap How to treat events of the same firm whose event windows
#'   overlap, or whose estimation window contains another event's event
#'   window. The two conditions are checked independently and marked in
#'   `$events$overlap` as `"overlapping_event_window"`,
#'   `"contaminated_estimation"` or `"both"`. `"mask"` keeps every event and
#'   sets to missing the estimation-window returns (and `volume`) that fall in
#'   another event window of the same firm; `"flag"` keeps and marks only;
#'   `"drop"` drops every event whose estimation window is contaminated, and
#'   every event whose event window overlaps an earlier event of the same
#'   firm; `"error"` stops. Masked days count as missing for
#'   `min_estimation`. Overlapping event windows are kept under `"mask"` and
#'   `"flag"`: their abnormal returns mix both events.
#' @param after_close Optional exchange closing time `"HH:MM"`, or a column
#'   of `events` holding each event's close (`NA` falls back to the
#'   exchange's close). When `event_date` holds date-times (POSIXct), events
#'   at or after this local time are moved to the next trading day, whatever
#'   `nontrading_event` says. Date-times are converted to dates in the
#'   exchange's time zone if `exchange` is given, else in their own (`tzone`
#'   attribute), never in UTC. See the section "Announcement times".
#' @param exchange Optional exchange of the events: a MIC or acronym from
#'   [es_exchanges()], an [es_exchange_profile()], or a column of `events`
#'   naming each event's exchange. Announcement date-times are read in its
#'   time zone, and its closing time is the default `after_close`.
#' @param return_type `"simple"` (default) or `"log"` returns for the
#'   analysis. See the section "Return definitions".
#' @param excess If `TRUE`, analyse returns in excess of the `rf` role.
#' @param price Optional column of closing prices (calendar layout). If
#'   given, firm returns are built with [es_returns_from_prices()] and the
#'   `ret` column is not used.
#' @param dividend,adjust Optional columns of cash dividends (on the ex-date)
#'   and of the cumulative price adjustment factor (CRSP `cfacpr`
#'   convention), used with `price`.
#' @param volume Optional column of trading volume, preferably share
#'   turnover (shares traded / shares outstanding), carried into the panel
#'   for [es_volume()].
#' @param zero_volume What a day with zero `volume` means: `"keep"` its
#'   return (default), or treat it as a day without a trade and set its
#'   return (or its price, with `price`) to missing, so the thin-trading
#'   rules and `trade_to_trade` see it.
#' @param trade_to_trade If `TRUE`, a missing firm return marks a day without a
#'   trade: the next return spans the gap, the market and factor returns on
#'   that day are compounded over the same days, and a `gap` column records
#'   the number of days spanned (Maynes and Rumsey 1993). Use with
#'   `model = "trade_to_trade"`, `price =` (returns are then measured from the
#'   last traded price), and a `max_missing_event` that allows the expected
#'   number of non-trading days. See [es_models_extra].
#' @param market_by Optional column of `events` naming, per event, the role
#'   to use as its market return, e.g. the home index in a multi-country
#'   sample: `factors = c(uk = "ftse", jp = "nikkei"), market_by = "index"`,
#'   with `index` taking values `"market"`, `"uk"` or `"jp"`. Each event's
#'   time then counts the trading days of its own index (the dates it has a
#'   return), so a local holiday is not an event day; pass `calendar` as a
#'   list named by these values to use exchange calendars instead.
#' @param winsorize,trim Optional tail proportion(s) for firm returns: one
#'   number for both tails (e.g. `0.01`: 1st and 99th percentiles) or
#'   `c(lower, upper)`. Use at most one of them.
#' @param max_zero_returns Maximum share of zero returns among non-missing
#'   estimation-window returns (thin-trading screen). Default 1, no screen.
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
#' Aktas, N., de Bodt, E., & Cousin, J.-G. (2007). Event studies with a
#' contaminated estimation period. *Journal of Corporate Finance*, 13(1),
#' 129-145.
#'
#' Brown, S. J., & Warner, J. B. (1985). Using daily stock returns: The case
#' of event studies. *Journal of Financial Economics*, 14(1), 3-31.
#'
#' Campbell, J. Y., Lo, A. W., & MacKinlay, A. C. (1997). *The Econometrics
#' of Financial Markets*. Princeton University Press.
#'
#' Jensen, M. C. (1968). The performance of mutual funds in the period
#' 1945-1964. *Journal of Finance*, 23(2), 389-416.
#'
#' Karafiath, I. (1988). Using dummy variables in the event methodology.
#' *Financial Review*, 23(3), 351-357.
#'
#' Lesmond, D. A., Ogden, J. P., & Trzcinka, C. A. (1999). A new estimate of
#' transaction costs. *Review of Financial Studies*, 12(5), 1113-1141.
#'
#' MacKinlay, A. C. (1997). Event studies in economics and finance.
#' *Journal of Economic Literature*, 35(1), 13-39.
#'
#' @seealso [es_fit()], [event_study()], [es_simulate()],
#'   [es_returns_from_prices()].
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
#'   factors = c(
#'     smb = "smb", hml = "hml", rmw = "rmw", cma = "cma",
#'     umd = "umd"
#'   )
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
                    overlap = c("mask", "flag", "drop", "error"),
                    after_close = NULL, exchange = NULL,
                    return_type = c("simple", "log"), excess = FALSE,
                    price = NULL, dividend = NULL, adjust = NULL, volume = NULL,
                    zero_volume = c("keep", "missing"),
                    trade_to_trade = FALSE, market_by = NULL,
                    winsorize = NULL, trim = NULL, max_zero_returns = 1,
                    quiet = FALSE, source = NULL, source_args = list()) {
  quote_columns(
    c(
      "firm", "date", "ret", "market", "rf", "factors", "event_date", "event_id",
      "event_time", "price", "dividend", "adjust", "volume", "market_by",
      "after_close", "exchange"
    ),
    list(returns, events, market_data)
  )
  if (!is.null(source)) {
    return(es_data_from_source(
      source, source_args, events, returns, market_data, event_time,
      estimation_window = estimation_window, event_window = event_window,
      min_estimation = min_estimation, max_missing_event = max_missing_event,
      calendar = calendar, nontrading_event = nontrading_event,
      overlap = overlap, after_close = after_close, exchange = exchange, return_type = return_type,
      excess = excess, winsorize = winsorize, trim = trim,
      max_zero_returns = max_zero_returns, quiet = quiet
    ))
  }

  # 1. Arguments -------------------------------------------------------------
  es_check(!is.null(returns), "`returns` is required (or supply a data `source`).",
    fix = "Pass a long-format data frame of returns, or `source =` an es_source adapter."
  )
  check_data_frame(returns, "returns")
  for (a in c("firm", "ret")) check_string(get(a), a)
  for (a in c("market", "rf", "event_id", "event_time")) check_string(get(a), a, null_ok = TRUE)
  nontrading_event <- match_choice(
    nontrading_event, c("next", "previous", "drop"),
    "nontrading_event"
  )
  overlap <- match_choice(overlap, c("mask", "flag", "drop", "error"), "overlap")
  per_event <- is.character(estimation_window) || is.character(event_window)
  if (per_event) {
    es_check(is.null(event_time) && is.data.frame(events),
      "Per-event windows (column names in `estimation_window`/`event_window`) need the calendar layout.",
      type = "window", fix = "Pass `events` with the window columns, or give both windows as c(start, end)."
    )
    events <- as.data.frame(events)
    esw <- window_columns(events, estimation_window, "estimation_window")
    evw <- window_columns(events, event_window, "event_window")
    clash <- which(!(esw[, 2] < evw[, 1] | esw[, 1] > evw[, 2]))
    es_check(!length(clash),
      sprintf(
        "The estimation and event windows overlap for %d event%s (rows %s).", length(clash),
        plural(length(clash)), fmt_vec(utils::head(clash, 5))
      ),
      type = "window", fix = "Make each event's estimation window end before its event window starts."
    )
    # Normalised columns travel with the events, so refits and rebuilds see them.
    events[per_event_cols] <-
      list(esw[, 1], esw[, 2], evw[, 1], evw[, 2])
    estimation_window <- c(min(esw[, 1]), max(esw[, 2]))
    event_window <- c(min(evw[, 1]), max(evw[, 2]))
  }
  estimation_window <- check_window(estimation_window, "estimation_window")
  event_window <- check_window(event_window, "event_window")
  min_estimation <- check_count(min_estimation, "min_estimation", min = 1)
  max_missing_event <- check_count(max_missing_event, "max_missing_event", min = 0)
  es_check(
    is.null(after_close) || is.character(after_close) && length(after_close) == 1 &&
      (is_hhmm(after_close) || is.data.frame(events) && after_close %in% names(events)),
    "`after_close` must be a time string \"HH:MM\" (24-hour), e.g. \"16:00\", or a column of `events`.",
    fix = "Use the exchange's local closing time, or name a column holding each event's close."
  )
  es_check(is.null(exchange) || is.null(event_time), "`exchange` needs event dates (the calendar layout).",
    type = "exchange", fix = "Drop `exchange =`: data in event time are already aligned."
  )
  zero_volume <- match_choice(zero_volume, c("keep", "missing"), "zero_volume")
  es_check(zero_volume == "keep" || !is.null(volume), "`zero_volume = \"missing\"` needs trading volume.",
    type = "missing_role", fix = "Supply `volume = \"<volume column>\"`."
  )
  # Overlapping windows would let the event itself shape its own benchmark.
  es_check(per_event || estimation_window[2] < event_window[1] || estimation_window[1] > event_window[2],
    sprintf(
      "The estimation window %s overlaps the event window %s.",
      window_label(estimation_window), window_label(event_window)
    ),
    type = "window",
    fix = sprintf(
      "Make the windows disjoint, e.g. `estimation_window = c(%d, %d)`.",
      estimation_window[1], event_window[1] - 1L
    )
  )
  es_check(diff(estimation_window) + 1L >= min_estimation,
    sprintf(
      "The estimation window %s is shorter than `min_estimation = %d`, so no event could qualify.",
      window_label(estimation_window), min_estimation
    ),
    type = "window", fix = "Lengthen `estimation_window` or lower `min_estimation`."
  )

  return_type <- match_choice(return_type, c("simple", "log"), "return_type")
  es_check(isTRUE(excess) || isFALSE(excess), "`excess` must be TRUE or FALSE.")
  es_check(!excess || !is.null(rf), "`excess = TRUE` needs the risk-free rate.",
    type = "missing_role", fix = "Supply `rf = \"<risk-free column>\"`."
  )
  for (a in c("price", "dividend", "adjust", "volume")) check_string(get(a), a, null_ok = TRUE)
  es_check(is.null(dividend) && is.null(adjust) || !is.null(price),
    "`dividend` and `adjust` are only used with `price`.",
    fix = "Supply `price = \"<price column>\"` to build returns from prices."
  )
  es_check(is.null(winsorize) || is.null(trim), "Use `winsorize` or `trim`, not both.")
  winsorize <- check_tails(winsorize, "winsorize")
  trim <- check_tails(trim, "trim")
  es_check(
    is.numeric(max_zero_returns) && length(max_zero_returns) == 1 &&
      max_zero_returns >= 0 && max_zero_returns <= 1,
    "`max_zero_returns` must be a share between 0 and 1.",
    fix = "Use e.g. `max_zero_returns = 0.5` (1 switches the screen off)."
  )

  roles <- resolve_roles(market, rf, factors)
  spec <- list(
    estimation_window = estimation_window, event_window = event_window,
    min_estimation = min_estimation, max_missing_event = max_missing_event,
    nontrading_event = nontrading_event, overlap = overlap, after_close = after_close,
    exchange = exchange, zero_volume = zero_volume,
    return_type = return_type, excess = excess, winsorize = winsorize, trim = trim,
    max_zero_returns = max_zero_returns, per_event = per_event,
    trade_to_trade = isTRUE(trade_to_trade), market_by = market_by,
    columns = list(
      firm = firm, date = date, ret = ret, event_date = event_date,
      event_id = event_id, event_time = event_time, price = price,
      dividend = dividend, adjust = adjust, volume = volume
    ),
    roles = roles
  )

  # 2. Panel: one row per event x relative day in both windows ---------------
  if (is.null(event_time)) {
    built <- build_calendar_layout(
      returns, events, firm, date, ret, roles,
      market_data, event_date, event_id, calendar, spec, quiet
    )
    spec$layout <- "calendar"
  } else {
    es_check(is.null(events), "`events` must be NULL when `event_time` is supplied.",
      fix = "Drop `events =`; event covariates can be joined to es_car() output by `event_id`."
    )
    es_check(is.null(market_data), "`market_data` is only supported for calendar dates.",
      fix = "Join market/factor columns onto `returns` by relative day."
    )
    es_check(is.null(price), "`price` is only supported for calendar dates.",
      fix = "Build returns first with es_returns_from_prices(), or use the calendar layout."
    )
    built <- build_event_time_layout(returns, firm, ret, roles, event_id, event_time, date, spec)
    spec$layout <- "event_time"
  }

  # Per-event market index and trade-to-trade intervals change the inputs of
  # every model, so they are applied to the panel before any fitting.
  if (!is.null(market_by)) built$panel <- apply_market_by(built$panel, built$events, market_by, spec)
  # per-market calendars, so rebuilt samples (placebo, sensitivity) count the same days
  spec$calendars <- built$calendars
  if (spec$trade_to_trade) built$panel <- trade_to_trade_panel(built$panel, spec)

  # 3. Event rules: overlap, then minimum-data rules -------------------------
  ev <- flag_overlaps(built$events, spec)
  flagged <- ev$overlap != "none" & ev$status == "ok"
  es_check(overlap != "error" || !any(flagged),
    sprintf(
      "%d events overlap another event of the same firm: %s.",
      sum(flagged), fmt_vec(ev$event_id[flagged])
    ),
    type = "overlap",
    fix = "Use `overlap = \"mask\"` or `\"flag\"` to keep and mark them, or `overlap = \"drop\"`."
  )
  if (overlap == "drop") {
    drop <- flagged & ev$overlap_drop
    ev$status[drop] <- "dropped"
    ev$reason[drop] <- paste0("overlap: ", ev$overlap[drop])
  }
  if (overlap == "mask") built$panel <- mask_overlaps(built$panel, ev, spec)
  ev$overlap_drop <- ev$event_day <- NULL
  ev[intersect(window_bound_cols, names(ev))] <- NULL
  ev <- apply_count_rules(ev, built$panel, spec)
  es_check(any(ev$status == "ok"),
    sprintf("No usable events: all %d were dropped (%s).", nrow(ev), summarise_reasons(ev)),
    type = "no_events",
    fix = paste(
      "Common fixes: longer return histories, a lower `min_estimation`, or matching",
      "firm ids and date formats between `returns` and `events`."
    )
  )
  report_drops(ev, quiet, attr(built$panel, "n_masked"))

  panel <- built$panel[built$panel$event_id %in% ev$event_id[ev$status == "ok"], , drop = FALSE]
  structure(
    list(
      panel = tibble::as_tibble(panel), events = tibble::as_tibble(ev),
      spec = spec, calendar = built$calendar,
      returns = built$returns, market = built$market
    ),
    class = "es_data"
  )
}

# es_data(source = ): fetch canonical tables, then map canonical names to roles.
es_data_from_source <- function(source, source_args, events, returns, market_data,
                                event_time, ...) {
  es_check(is.null(returns) && is.null(market_data) && is.null(event_time),
    "Use either `source` or `returns`/`market_data`/`event_time`, not both.",
    fix = "Drop `returns =` (the source supplies it), or drop `source =`."
  )
  es_check(is.list(source_args), "`source_args` must be a named list.",
    fix = "Use e.g. `source_args = list(start = \"2020-01-01\")`."
  )
  res <- fetch_source(source, events, source_args)
  md <- res$market_data
  roles <- contract_roles(if (is.null(md)) res$returns else md, returns = is.null(md))
  fac <- setdiff(roles, c("market", "rf"))
  out <- es_data(
    res$returns, res$events,
    market_data = md,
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
  if (is.null(factors)) {
    return(roles)
  }
  es_check(is.character(factors) && !anyNA(factors),
    "`factors` must be a character vector of column names.",
    fix = "Use e.g. `factors = c(smb = \"SMB\", hml = \"HML\")`."
  )
  nm <- names(factors) %||% factors
  nm[!nzchar(nm)] <- factors[!nzchar(nm)]
  reserved <- intersect(nm, c(
    "market", "rf", "ret", "firm", "date", "event_id", "volume",
    "event_time", "window"
  ))
  es_check(!length(reserved),
    sprintf("Factor role name%s %s reserved.", plural(length(reserved)), fmt_vec(reserved)),
    fix = "Pass the market return via `market =` and the risk-free rate via `rf =`; rename other factors."
  )
  es_check(!anyDuplicated(nm), "`factors` role names must be unique.")
  c(roles, stats::setNames(factors, nm))
}

# Relative days covered by the panel and the window each belongs to.
panel_offsets <- function(spec) window_offsets(spec$estimation_window, spec$event_window)

window_offsets <- function(est, evt) {
  est <- seq(est[1], est[2])
  evt <- seq(evt[1], evt[2])
  list(t = c(est, evt), window = rep(c("estimation", "event"), c(length(est), length(evt))))
}

# A window for every event: one c(start, end) pair, or the start and end
# columns of `events` named by `w`. Returns an n x 2 integer matrix.
window_columns <- function(events, w, arg) {
  if (!is.character(w)) {
    return(matrix(check_window(w, arg), nrow(events), 2, byrow = TRUE))
  }
  es_check(length(w) == 2,
    sprintf("`%s` must be c(start, end): two integers, or two column names of `events`.", arg),
    type = "window", fix = sprintf("Use e.g. `%s = c(\"start\", \"end\")`.", arg)
  )
  check_columns(events, w, "events", rep(arg, 2))
  m <- cbind(events[[w[1]]], events[[w[2]]])
  es_check(is.numeric(m) && !anyNA(m) && all(m == round(m)) && all(m[, 1] <= m[, 2]),
    sprintf(
      "Columns %s of `events` must hold whole numbers of trading days with start <= end.",
      fmt_vec(w)
    ),
    type = "window", fix = "Give each event's window relative to its event day, e.g. -250 and -11."
  )
  storage.mode(m) <- "integer"
  m
}

# ---------------------------------------------------------------------------
# Calendar layout: firm-date returns plus an events table.

build_calendar_layout <- function(returns, events, firm, date, ret, roles,
                                  market_data, event_date, event_id,
                                  calendar, spec, quiet = FALSE) {
  check_string(date, "date")
  check_string(event_date, "event_date")
  es_check(!is.null(events), "`events` is required for calendar-date data.",
    fix = paste(
      "Pass a data frame with columns `firm` and `event_date`, or set `event_time =`",
      "if `returns` is already in event time."
    )
  )
  check_data_frame(events, "events")
  price_cols <- unlist(spec$columns[c("price", "dividend", "adjust")])
  check_columns(returns, c(
    firm = firm, date = date,
    if (is.null(price_cols)) c(ret = ret) else price_cols,
    volume = spec$columns$volume
  ), "returns")
  src_name <- if (is.null(market_data)) "returns" else "market_data"
  src <- market_data %||% returns
  if (!is.null(market_data)) {
    check_data_frame(market_data, "market_data")
    check_columns(market_data, c(date = date), "market_data")
  }
  if (length(roles)) check_columns(src, roles, src_name, args = role_args(roles))

  # Firm returns
  es_check(!anyNA(returns[[firm]]), sprintf("Column `%s` (`firm`) in `returns` has missing ids.", firm),
    type = "missing_value", fix = "Remove or fill rows with missing firm ids."
  )
  r <- data.frame(
    firm = as.character(returns[[firm]]),
    date = as_date_strict(returns[[date]], date, "date"),
    stringsAsFactors = FALSE
  )
  es_check(!anyNA(r$date), sprintf("Column `%s` (`date`) in `returns` has missing dates.", date),
    type = "missing_value", fix = "Remove rows with missing dates."
  )
  if (is.null(price_cols)) {
    r$ret <- returns[[ret]]
    check_numeric_col(r$ret, ret, "ret")
    check_return_scale(r$ret, ret, "ret")
  }
  if (!is.null(spec$columns$volume)) r$volume <- check_volume(returns[[spec$columns$volume]], spec$columns$volume)
  # A zero-volume day has no trade, so its return (or price) is not one.
  no_trade <- spec$zero_volume == "missing" & r$volume %in% 0
  if (any(no_trade)) {
    if (is.null(price_cols)) r$ret[no_trade] <- NA else returns[[spec$columns$price]][no_trade] <- NA
  }
  obs <- !is.na(if (is.null(price_cols)) r$ret else returns[[spec$columns$price]])
  # numeric firm-date key: far faster than duplicated() on a data frame
  dup <- duplicated(match(r$firm, unique(r$firm)) * 1e6 + as.numeric(r$date))
  es_check(!any(dup),
    sprintf(
      "`returns` has %d duplicated firm-date rows, e.g. firm `%s` on %s.",
      sum(dup), r$firm[dup][1], format(r$date[dup][1])
    ),
    type = "duplicate",
    fix = "Keep one return per firm and date (check duplicated share classes or merge artefacts)."
  )

  dtab <- build_date_table(src, src_name, date, roles, spec$return_type)

  # Trading calendar: event time counts trading days, so it must come from
  # the market (dates with a market return), not from each firm's own rows;
  # otherwise a stock that did not trade would shift its own event clock.
  cals <- event_calendars(calendar, events, dtab, spec$market_by)
  cal <- if (!is.null(cals)) {
    sort(unique(do.call(c, unname(cals))))
  } else if (!is.null(calendar)) {
    as_date_strict(calendar, "calendar", "calendar")
  } else if ("market" %in% names(roles)) {
    dtab$date[!is.na(dtab$market)]
  } else if (length(roles)) {
    dtab$date
  } else {
    r$date
  }
  cal <- sort(unique(cal[!is.na(cal)]))
  es_check(length(cal) >= 2, "The trading calendar has fewer than two dates.",
    type = "calendar",
    fix = "Check the `date` column and the market return column for missing values."
  )
  # A calendar you pass is taken as given; one inferred from data is checked.
  if (!is.null(cals) && !is.list(calendar)) {
    for (k in names(cals)) {
      warn_calendar(cals[[k]], dtab[[k]][match_date(cals[[k]], dtab$date)], sprintf("The calendar of `%s`", k))
    }
  } else if (is.null(calendar)) {
    warn_calendar(cal, if ("market" %in% names(roles)) dtab$market[match_date(cal, dtab$date)], "The trading calendar")
  }
  if (!is.null(price_cols)) {
    r$ret <- es_returns_from_prices(returns,
      firm = firm, date = date,
      price = spec$columns$price,
      dividend = spec$columns$dividend,
      adjust = spec$columns$adjust, calendar = cal,
      trade_to_trade = spec$trade_to_trade
    )$ret
  }
  r$ret <- rescale_firm_returns(r$ret, dtab$rf[match_date(r$date, dtab$date)], spec)
  if (spec$excess) dtab <- excess_market(dtab)

  # Events
  check_columns(events, c(firm = firm, event_date = event_date), "events")
  es_check(!anyNA(events[[firm]]), sprintf("Column `%s` (`firm`) in `events` has missing ids.", firm),
    type = "missing_value", fix = "Remove events with missing firm ids."
  )
  raw <- events[[event_date]]
  es_check(is.null(spec$after_close) || inherits(raw, "POSIXt"),
    "`after_close` needs event date-times (POSIXct), but `event_date` holds dates.",
    type = "column_type",
    fix = "Store announcement times as POSIXct in the exchange time zone, or drop `after_close`."
  )
  if (!is.null(spec$exchange)) event_exchange(spec$exchange, events)
  ed <- if (inherits(raw, "POSIXt")) {
    announcement_dates(raw, events, spec, quiet)
  } else {
    as_date_strict(raw, event_date, "event_date")
  }
  late <- attr(ed, "late") %||% logical(length(ed))
  attr(ed, "late") <- NULL
  es_check(!anyNA(ed), sprintf("Column `%s` (`event_date`) in `events` has missing dates.", event_date),
    type = "missing_value", fix = "Remove events without a date."
  )
  if (is.null(event_id) && "event_id" %in% names(events)) event_id <- "event_id"
  if (is.null(event_id)) {
    eid <- paste(events[[firm]], format(ed), sep = "_")
    es_check(!anyDuplicated(eid),
      sprintf("`events` has duplicated firm-date events, e.g. `%s`.", eid[duplicated(eid)][1]),
      type = "duplicate",
      fix = "Remove duplicates, or supply a unique `event_id` column if they are genuinely distinct."
    )
  } else {
    check_columns(events, c(event_id = event_id), "events")
    eid <- as.character(events[[event_id]])
    es_check(!anyNA(eid) && !anyDuplicated(eid),
      sprintf("Column `%s` (`event_id`) must be unique and non-missing.", event_id),
      type = "duplicate", fix = "Make the event id unique, e.g. paste firm and date."
    )
  }
  ev <- data.frame(
    event_id = eid, firm = as.character(events[[firm]]), event_date = ed,
    stringsAsFactors = FALSE
  )

  # Roll each event onto its calendar (index of its trading day 0)
  keys <- if (is.null(cals)) rep(NA_character_, nrow(ev)) else as.character(events[[spec$market_by]])
  cal_of <- function(k) if (is.na(k)) cal else cals[[k]]
  idx <- rep(NA_integer_, nrow(ev))
  outside <- logical(nrow(ev))
  ev$trading_date <- as.Date(NA)
  for (k in unique(keys)) {
    i <- which(keys %in% k)
    cl <- cal_of(k)
    j <- switch(spec$nontrading_event,
      `next` = findInterval(as.numeric(ed[i]) - 0.5, as.numeric(cl)) + 1L,
      previous = findInterval(as.numeric(ed[i]), as.numeric(cl)),
      drop = match(ed[i], cl)
    )
    # news after the close is priced in the next session, whatever the rule
    nx <- late[i]
    j[nx] <- findInterval(as.numeric(ed[i][nx]) - 0.5, as.numeric(cl)) + 1L
    out <- (ed[i] < cl[1] | ed[i] > cl[length(cl)]) & is.na(match(ed[i], cl))
    j[out | j < 1L | j > length(cl)] <- NA_integer_
    idx[i] <- j
    outside[i] <- out
    ev$trading_date[i] <- cl[j]
  }
  ev$status <- "ok"
  ev$reason <- NA_character_
  ev <- set_drop(ev, !ev$firm %in% r$firm, "firm not found in returns")
  ev <- set_drop(ev, outside, "event date outside the trading calendar")
  ev <- set_drop(ev, is.na(idx), "event date is not a trading day (nontrading_event = \"drop\")")
  ev$event_day <- idx
  extra <- setdiff(names(events), c(firm, event_date, event_id, reserved_event_cols))
  if (length(extra)) ev <- cbind(ev, as.data.frame(events[extra], stringsAsFactors = FALSE))
  ev[window_bound_cols] <- window_bounds(ev, keys, cal_of, spec)

  # A firm observation dated on a day its calendar lacks never enters the
  # panel: a day missing from the market data loses that day's return and
  # shifts every later day in event time.
  off <- logical(nrow(r))
  for (k in unique(keys[ev$status == "ok"])) {
    cl <- cal_of(k)
    f <- ev$firm[keys %in% k & ev$status == "ok"]
    off <- off | obs & r$firm %in% f & r$date >= cl[1] & r$date <= cl[length(cl)] & is.na(match_date(r$date, cl))
  }
  if (any(off)) {
    es_warn(paste0(
      sprintf(
        "%d firm return%s fall%s on dates missing from the trading calendar (e.g. firm `%s` on %s) and %s ignored.",
        sum(off), plural(sum(off)), if (sum(off) == 1) "s" else "", r$firm[off][1], format(r$date[off][1]),
        if (sum(off) == 1) "is" else "are"
      ),
      " If the market data lack a day the market was open, that return is lost and later days shift in event time.",
      "\ni Fix: ", if (is.null(cals)) {
        paste(
          "Fill the missing days in the market data, pass `calendar =` with every trading day,",
          "or use `market_by =` for firms on other exchanges."
        )
      } else {
        "Check each index's return column for missing days, or pass `calendar =` as a list of exchange calendars."
      }
    ), type = "calendar")
  }

  # Panel: each event's relative days on its own calendar, then firm returns
  # looked up by an integer firm-date key
  ok <- which(ev$status == "ok")
  offs <- if (isTRUE(spec$per_event)) {
    lapply(ok, function(i) {
      window_offsets(
        c(ev$estimation_start[i], ev$estimation_end[i]),
        c(ev$event_start[i], ev$event_end[i])
      )
    })
  } else {
    rep(list(panel_offsets(spec)), length(ok))
  }
  at <- rep(ok, vapply(offs, function(o) length(o$t), 1L))
  rel <- unlist(lapply(offs, `[[`, "t"), use.names = FALSE)
  p_date <- rep(as.Date(NA), length(at))
  for (k in unique(keys[at])) {
    i <- which(keys[at] %in% k)
    cl <- cal_of(k)
    d <- idx[at][i] + rel[i]
    d[d < 1L | d > length(cl)] <- NA
    p_date[i] <- cl[d]
  }
  r <- r[!is.na(match_date(r$date, cal)), , drop = FALSE]
  firms <- unique(r$firm)
  key <- function(f, d) match(f, firms) * 1e6 + as.numeric(d)
  p_firm <- ev$firm[at]
  pm <- match(key(p_firm, p_date), key(r$firm, r$date))
  panel <- data.frame(
    event_id = ev$event_id[at], firm = p_firm, event_time = rel, date = p_date,
    window = unlist(lapply(offs, `[[`, "window"), use.names = FALSE), ret = r$ret[pm],
    stringsAsFactors = FALSE
  )
  if (!is.null(r$volume)) panel$volume <- r$volume[pm]
  dpos <- match_date(panel$date, dtab$date)
  for (rl in setdiff(names(dtab), "date")) panel[[rl]] <- dtab[[rl]][dpos]

  list(
    panel = panel, events = ev, calendar = cal, calendars = cals,
    returns = tibble::as_tibble(r), market = tibble::as_tibble(dtab)
  )
}

# Per-event trading calendars. With `market_by`, an event counts the trading
# days of its own index (the dates that index has a return, or its entry in a
# named `calendar` list), so a local holiday is not a trading day for that
# market's firms. NULL means one shared calendar.
event_calendars <- function(calendar, events, dtab, market_by) {
  if (is.null(market_by)) {
    es_check(!is.list(calendar), "A list of calendars needs `market_by` to say which one each event uses.",
      type = "calendar", fix = "Set `market_by =`, or pass one vector of trading dates."
    )
    return(NULL)
  }
  if (!is.null(calendar) && !is.list(calendar)) {
    return(NULL)
  }
  check_string(market_by, "market_by")
  check_columns(events, c(market_by = market_by), "events")
  keys <- unique(stats::na.omit(as.character(events[[market_by]])))
  if (!length(keys)) {
    return(NULL)
  }
  if (is.list(calendar)) {
    miss <- setdiff(keys, names(calendar))
    es_check(!length(miss), sprintf("`calendar` has no trading dates for %s.", fmt_vec(miss)),
      type = "calendar", fix = "Name the list of calendars by the values of the `market_by` column."
    )
    out <- lapply(calendar[keys], as_date_strict, col = "calendar", arg = "calendar")
  } else {
    if (!all(keys %in% names(dtab))) {
      return(NULL)
    } # apply_market_by() reports unknown roles
    out <- lapply(keys, function(k) dtab$date[!is.na(dtab[[k]])])
  }
  out <- stats::setNames(lapply(out, function(cl) sort(unique(cl[!is.na(cl)]))), keys)
  short <- keys[lengths(out) < 2]
  es_check(!length(short), sprintf("The trading calendar of %s has fewer than two dates.", fmt_vec(short)),
    type = "calendar", fix = "Check that index's return column for missing values."
  )
  out
}

# Drop still-usable events where `cond` holds; `why` is one reason or one per event.
set_drop <- function(ev, cond, why) {
  cond <- cond & ev$status == "ok"
  ev$status[cond] <- "dropped"
  ev$reason[cond] <- if (length(why) > 1) why[cond] else why
  ev
}

per_event_cols <- c("estimation_start", "estimation_end", "event_start", "event_end")

# First and last date of each event's estimation and event windows on its own
# calendar, clamped to the calendar (NA if the window lies outside it). Overlap
# rules compare these dates, so events of one firm counted on different
# calendars (`market_by`) are compared in calendar time.
window_bound_cols <- c(".es_lo", ".es_hi", ".ew_lo", ".ew_hi")

window_bounds <- function(ev, keys, cal_of, spec) {
  w <- if (isTRUE(spec$per_event)) {
    as.matrix(ev[per_event_cols])
  } else {
    matrix(c(spec$estimation_window, spec$event_window), nrow(ev), 4, byrow = TRUE)
  }
  out <- matrix(NA_real_, nrow(ev), 4)
  for (k in unique(keys)) {
    i <- which(keys %in% k & !is.na(ev$event_day))
    cl <- as.numeric(cal_of(k))
    n <- length(cl)
    for (s in c(1, 3)) {
      lo <- ev$event_day[i] + w[i, s]
      hi <- ev$event_day[i] + w[i, s + 1]
      inside <- hi >= 1 & lo <= n
      out[i, s] <- ifelse(inside, cl[pmin(pmax(lo, 1), n)], NA)
      out[i, s + 1] <- ifelse(inside, cl[pmin(pmax(hi, 1), n)], NA)
    }
  }
  stats::setNames(as.data.frame(out), window_bound_cols)
}

reserved_event_cols <- c(
  "event_id", "firm", "event_date", "trading_date", "event_day",
  "status", "reason", "overlap", "n_estimation", "n_event_missing",
  "zero_share"
)

role_args <- function(roles) {
  ifelse(names(roles) %in% c("market", "rf"), names(roles),
    paste0("factors[\"", names(roles), "\"]")
  )
}

# One row per date. Market/factor values repeated on firm rows must agree
# within a date; disagreement means a bad merge, so it is an error.
build_date_table <- function(src, src_name, date, roles, return_type = "simple") {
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
    rep_row <- first[match_date(tab$date, tab$date[first])]
    conflict <- complete &
      rowSums(abs(vals - vals[rep_row, , drop = FALSE]) > 1e-12 * pmax(1, abs(vals)), na.rm = TRUE) > 0
    es_check(!any(conflict),
      sprintf(
        "Market/factor values in `%s` differ across rows of the same date, e.g. %s.",
        src_name, format(tab$date[conflict][1])
      ),
      type = "duplicate",
      fix = "They must be identical on every row of a date; check the merge, or pass them via `market_data`."
    )
    tab <- tab[sort(first), , drop = FALSE]
  } else {
    tab <- tab[!duplicated(tab$date), , drop = FALSE]
  }
  tab <- tab[order(tab$date), , drop = FALSE]
  rownames(tab) <- NULL
  derive_mktrf(log_roles(tab, return_type), roles)
}

# Log scale applies to total returns (market, rf); long-short factors are
# differences of portfolio returns and stay as supplied.
log_roles <- function(tab, return_type) {
  if (return_type == "log") {
    for (rl in intersect(c("market", "rf"), names(tab))) tab[[rl]] <- log1p(tab[[rl]])
  }
  tab
}

derive_mktrf <- function(tab, roles) {
  if (all(c("market", "rf") %in% names(tab)) && !"mktrf" %in% names(roles)) {
    tab$mktrf <- tab$market - tab$rf
  }
  tab
}

# Excess returns: the market becomes market - rf and rf is set to zero, so
# models that already work in excess returns ("capm", "ff3", ...) do not
# subtract it twice.
excess_market <- function(tab) {
  if ("market" %in% names(tab)) tab$market <- tab$market - tab$rf
  tab$rf <- 0
  tab
}

# Firm returns on the analysis scale: log first, so excess log returns are
# log(1 + r) - log(1 + rf); then winsorize or trim the pooled firm-day returns.
rescale_firm_returns <- function(ret, rf, spec) {
  if (spec$return_type == "log") ret <- log1p(ret)
  if (spec$excess) ret <- ret - rf
  clip_tails(ret, spec$winsorize, spec$trim)
}

# Winsorize (clip to the tail percentiles) or trim (set to NA).
clip_tails <- function(x, winsorize = NULL, trim = NULL) {
  p <- winsorize %||% trim
  if (is.null(p)) {
    return(x)
  }
  q <- stats::quantile(x, c(p[1], 1 - p[2]), na.rm = TRUE, names = FALSE)
  if (is.null(trim)) {
    return(pmin(pmax(x, q[1]), q[2]))
  }
  replace(x, !is.na(x) & (x < q[1] | x > q[2]), NA)
}

check_volume <- function(v, col) {
  check_numeric_col(v, col, "volume")
  es_check(all(v >= 0, na.rm = TRUE), sprintf("Column `%s` (`volume`) has negative values.", col),
    type = "column_type", fix = "Supply share turnover (volume / shares outstanding) or volume."
  )
  v
}

# Tail proportions c(lower, upper); one number means both tails.
check_tails <- function(p, arg) {
  if (is.null(p)) {
    return(NULL)
  }
  es_check(is.numeric(p) && length(p) %in% 1:2 && all(p >= 0 & p < 0.5),
    sprintf("`%s` must be one or two tail proportions in [0, 0.5).", arg),
    fix = sprintf("Use e.g. `%s = 0.01` for the 1st and 99th percentiles.", arg)
  )
  rep_len(p, 2)
}

# ---------------------------------------------------------------------------
# Event-time layout: rows already indexed by relative day.

build_event_time_layout <- function(returns, firm, ret, roles, event_id,
                                    event_time, date, spec) {
  check_columns(returns, c(
    firm = firm, ret = ret, event_time = event_time,
    event_id = event_id
  ), "returns")
  if (length(roles)) check_columns(returns, roles, "returns", args = role_args(roles))
  et <- returns[[event_time]]
  es_check(is.numeric(et) && !anyNA(et) && all(abs(et - round(et)) < 1e-8),
    sprintf("Column `%s` (`event_time`) must be whole numbers without missing values.", event_time),
    type = "column_type", fix = "Use integer relative trading days, 0 = event day."
  )
  es_check(!anyNA(returns[[firm]]), sprintf("Column `%s` (`firm`) has missing ids.", firm),
    type = "missing_value", fix = "Remove rows with missing firm ids."
  )
  id <- as.character(returns[[event_id %||% firm]])
  es_check(!anyNA(id), sprintf("Column `%s` (`event_id`) has missing ids.", event_id),
    type = "missing_value", fix = "Remove rows with missing event ids."
  )
  check_numeric_col(returns[[ret]], ret, "ret")
  check_return_scale(returns[[ret]], ret, "ret")

  has_date <- !is.null(date) && date %in% names(returns)
  r <- data.frame(
    event_id = id, firm = as.character(returns[[firm]]),
    event_time = as.integer(round(et)), ret = returns[[ret]],
    date = if (has_date) as_date_strict(returns[[date]], date, "date") else as.Date(NA),
    stringsAsFactors = FALSE
  )
  if (!is.null(spec$columns$volume)) {
    check_columns(returns, c(volume = spec$columns$volume), "returns")
    r$volume <- check_volume(returns[[spec$columns$volume]], spec$columns$volume)
  }
  for (rl in names(roles)) {
    v <- returns[[roles[[rl]]]]
    check_numeric_col(v, roles[[rl]], rl)
    check_return_scale(v, roles[[rl]], rl)
    r[[rl]] <- v
  }
  r <- derive_mktrf(log_roles(r, spec$return_type), roles)
  r$ret <- rescale_firm_returns(r$ret, r$rf, spec)
  if (spec$excess) r <- excess_market(r)
  key <- paste(r$event_id, r$event_time, sep = "\r")
  dup <- duplicated(key)
  es_check(!any(dup),
    sprintf(
      "`returns` has duplicated event/relative-day rows, e.g. event `%s` day %d.",
      r$event_id[dup][1], r$event_time[dup][1]
    ),
    type = "duplicate",
    fix = if (is.null(event_id)) {
      "Each firm is one event; if a firm has several events, supply `event_id =`."
    } else {
      "Keep one row per event and relative day."
    }
  )
  es_check(all(tapply(r$firm, r$event_id, function(z) length(unique(z))) == 1),
    "Some event ids map to more than one firm.",
    type = "duplicate",
    fix = "Make `event_id` unique per event (one firm per event)."
  )

  ids <- unique(r$event_id)
  d0 <- r$date[r$event_time == 0L][match(ids, r$event_id[r$event_time == 0L])]
  ev <- data.frame(
    event_id = ids, firm = r$firm[match(ids, r$event_id)],
    event_date = d0, trading_date = d0, status = "ok",
    reason = NA_character_, event_day = NA_integer_, stringsAsFactors = FALSE
  )

  off <- panel_offsets(spec)
  p_id <- rep(ids, each = length(off$t))
  p_t <- rep(off$t, length(ids))
  pos <- match(paste(p_id, p_t, sep = "\r"), key)
  panel <- data.frame(
    event_id = p_id, firm = ev$firm[match(p_id, ev$event_id)],
    event_time = p_t, date = r$date[pos],
    window = rep(off$window, length(ids)), ret = r$ret[pos],
    stringsAsFactors = FALSE
  )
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
  for (ix in split(ok, ev$firm[ok])) {
    if (length(ix) < 2) next
    ix <- ix[order(ev$trading_date[ix])]
    a <- ev$.ew_lo[ix]
    b <- ev$.ew_hi[ix]
    for (j in seq_along(ix)) {
      o <- seq_along(ix)[-j]
      ov <- o[which(a[o] <= b[j] & b[o] >= a[j])]
      cont <- o[which(b[o] >= ev$.es_lo[ix[j]] & a[o] <= ev$.es_hi[ix[j]])]
      ev$overlap[ix[j]] <- c(
        "none", "overlapping_event_window", "contaminated_estimation",
        "both"
      )[1 + (length(ov) > 0) + 2 * (length(cont) > 0)]
      ev$overlap_drop[ix[j]] <- length(cont) > 0 || any(ov < j)
    }
  }
  ev
}

# Set to NA the estimation days that fall in another event window of the same
# firm. OLS then fits as with one dummy per such day (Karafiath 1988), and the
# event is kept. `attr(, "n_masked")` counts the returns masked.
mask_overlaps <- function(panel, ev, spec) {
  ok <- ev$status == "ok" & !is.na(ev$event_day)
  rows <- split(seq_len(nrow(panel)), panel$event_id)
  n <- 0L
  for (j in which(ok & ev$overlap %in% c("contaminated_estimation", "both"))) {
    o <- setdiff(which(ok & ev$firm == ev$firm[j]), j)
    i <- rows[[ev$event_id[j]]]
    i <- i[panel$window[i] == "estimation"]
    day <- as.numeric(panel$date[i])
    i <- i[vapply(day, function(t) any(ev$.ew_lo[o] <= t & ev$.ew_hi[o] >= t, na.rm = TRUE), NA)]
    n <- n + sum(!is.na(panel$ret[i]))
    panel$ret[i] <- NA
    if (!is.null(panel$volume)) panel$volume[i] <- NA
  }
  attr(panel, "n_masked") <- n
  panel
}

apply_count_rules <- function(ev, panel, spec) {
  is_est <- panel$window == "estimation"
  n_est <- tapply(!is.na(panel$ret[is_est]), panel$event_id[is_est], sum)
  n_miss <- tapply(is.na(panel$ret[!is_est]), panel$event_id[!is_est], sum)
  # Thin trading: on many exchanges a zero return means the stock did not trade.
  n_zero <- tapply(panel$ret[is_est] %in% 0, panel$event_id[is_est], sum)
  ev$n_estimation <- as.integer(n_est[ev$event_id])
  ev$n_event_missing <- as.integer(n_miss[ev$event_id])
  ev$zero_share <- as.numeric(n_zero[ev$event_id]) / pmax(ev$n_estimation, 1L)
  # Days a window reaches past the calendar (data start or end), named in the
  # reason because more data, not a looser rule, is the fix.
  past <- function(w) {
    if (!identical(spec$layout, "calendar")) {
      return(rep(0L, nrow(ev)))
    }
    i <- panel$window == w
    as.integer(tapply(is.na(panel$date[i]), panel$event_id[i], sum)[ev$event_id])
  }
  outside <- function(n) {
    ifelse(n %in% 0 | is.na(n), "", sprintf(", %d day%s outside the trading calendar", n, ifelse(n == 1, "", "s")))
  }
  low <- !is.na(ev$n_estimation) & ev$n_estimation < spec$min_estimation
  ev <- set_drop(ev, low, sprintf(
    "insufficient estimation data (%d < min_estimation = %d%s)",
    ev$n_estimation, spec$min_estimation, outside(past("estimation"))
  ))
  mz <- spec$max_zero_returns %||% 1
  ev <- set_drop(
    ev, !is.na(ev$zero_share) & ev$zero_share > mz,
    sprintf(
      "thin trading (%.0f%% zero returns > max_zero_returns = %.0f%%)",
      100 * ev$zero_share, 100 * mz
    )
  )
  miss <- !is.na(ev$n_event_missing) & ev$n_event_missing > spec$max_missing_event
  set_drop(ev, miss, sprintf(
    "missing event-window returns (%d > max_missing_event = %d%s)",
    ev$n_event_missing, spec$max_missing_event, outside(past("event"))
  ))
}

# "reason: count; ..." with the detail in parentheses stripped.
summarise_reasons <- function(ev) {
  d <- ev$reason[ev$status == "dropped"]
  if (!length(d)) {
    return("none")
  }
  tab <- sort(table(sub(" \\(.*$", "", d)), decreasing = TRUE)
  paste(sprintf("%s: %d", names(tab), as.integer(tab)), collapse = "; ")
}

report_drops <- function(ev, quiet, n_masked = NULL) {
  nd <- sum(ev$status == "dropped")
  nf <- sum(ev$status == "ok" & ev$overlap != "none")
  if (nd) {
    es_inform(sprintf(
      "Dropped %d of %d events (%s). See `$events` for details.",
      nd, nrow(ev), summarise_reasons(ev)
    ), quiet)
  }
  if (nf) {
    es_inform(sprintf(
      "%d kept events overlap another event of the same firm (see `$events$overlap`)%s.",
      nf, if (isTRUE(n_masked > 0)) {
        sprintf("; %d estimation-window returns in another event window were masked", n_masked)
      } else {
        ""
      }
    ), quiet)
  }
}

#' @export
print.es_data <- function(x, ...) {
  ev <- x$events
  sp <- x$spec
  ok <- ev$status == "ok"
  roles <- available_roles(x)
  cat("<es_data> finance event study data\n")
  cat(sprintf("  Layout:            %s\n", sp$layout))
  cat(sprintf(
    "  Events:            %d usable of %d (%d firms)\n", sum(ok), nrow(ev),
    length(unique(ev$firm[ok]))
  ))
  pe <- if (isTRUE(sp$per_event)) " (span of per-event windows)" else ""
  cat(sprintf(
    "  Estimation window: %s%s, min %d obs\n", window_label(sp$estimation_window), pe,
    sp$min_estimation
  ))
  cat(sprintf("  Event window:      %s%s\n", window_label(sp$event_window), pe))
  cat(sprintf("  Returns:           %s\n", returns_label(sp)))
  cat(sprintf(
    "  Roles available:   %s\n",
    if (length(roles)) paste(roles, collapse = ", ") else "(none: only constant-mean model)"
  ))
  if (!is.null(x$calendar)) {
    cat(sprintf(
      "  Trading calendar:  %d days, %s to %s\n", length(x$calendar),
      format(min(x$calendar)), format(max(x$calendar))
    ))
  }
  if (!all(ok)) cat(sprintf("  Dropped:           %s\n", summarise_reasons(ev)))
  nf <- sum(ok & ev$overlap != "none")
  if (nf) cat(sprintf("  Overlap flags:     %d events (overlap = \"%s\")\n", nf, sp$overlap))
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

# Per-event market index: `market_by` names an event column whose values are
# role names (`factors = c(us = "sp500", uk = "ftse")`); that role becomes the
# event's `market` (and `mktrf`), e.g. the home index in a multi-country study.
apply_market_by <- function(panel, events, market_by, spec) {
  check_string(market_by, "market_by")
  check_columns(events, c(market_by = market_by), "events")
  es_check(!spec$excess, "`market_by` cannot be combined with `excess = TRUE`.",
    fix = "Use excess-return models (`capm`, `ff3`) with `rf` instead."
  )
  idx <- as.character(events[[market_by]][match(panel$event_id, events$event_id)])
  bad <- setdiff(unique(idx[!is.na(idx)]), names(panel))
  es_check(!length(bad), sprintf(
    "`market_by` names %s, which %s not market or factor roles.",
    fmt_vec(bad), if (length(bad) == 1) "is" else "are"
  ),
  type = "missing_role",
  fix = "Supply each index as a factor role, e.g. `factors = c(us = \"sp500\", uk = \"ftse\")`."
  )
  m <- vapply(seq_along(idx), function(i) if (is.na(idx[i])) NA_real_ else panel[[idx[i]]][i], 0)
  # factor roles are kept on their supplied scale; only market and rf are logged
  if (spec$return_type == "log") m <- ifelse(idx %in% c("market", "rf"), m, log1p(m))
  panel$market <- m
  if ("rf" %in% names(panel)) panel$mktrf <- panel$market - panel$rf
  panel
}

# Trade-to-trade intervals (Maynes and Rumsey 1993): a missing firm return
# marks a day without a trade, the next return spans the gap, and the market
# and factors on that day are compounded over the same days. `gap` records the
# number of days spanned, which the "trade_to_trade" model uses for its
# variance (proportional to the interval length).
trade_to_trade_panel <- function(panel, spec) {
  panel <- panel[order(panel$event_id, panel$event_time), , drop = FALSE]
  roles <- intersect(c("market", "rf", "mktrf", names(spec$roles)), names(panel))
  lg <- spec$return_type == "log"
  traded <- !is.na(panel$ret)
  # interval = trades so far, not counting the row itself: no-trade days share
  # an id with the trade that ends them
  g <- stats::ave(as.numeric(traded), panel$event_id, FUN = cumsum) - traded
  key <- paste(panel$event_id, g)
  rows <- stats::ave(rep(1, nrow(panel)), key, FUN = sum)
  span <- stats::ave(panel$event_time, key, FUN = function(t) max(t) - min(t) + 1)
  first_traded <- stats::ave(as.numeric(traded), panel$event_id, FUN = function(t) t[1])
  # unknown span: the interval opens before the panel, or days are missing
  known <- traded & rows == span & !(g == 0 & first_traded == 0)
  panel$gap <- ifelse(known, rows, NA_real_)
  for (rl in roles) {
    acc <- stats::ave(panel[[rl]], key, FUN = function(x) if (lg) sum(x) else prod(1 + x) - 1)
    panel[[rl]] <- ifelse(traded, acc, panel[[rl]])
  }
  # a derived market excess return must match the compounded legs
  if (!"mktrf" %in% names(spec$roles) && all(c("market", "rf") %in% names(panel))) {
    panel$mktrf <- panel$market - panel$rf
  }
  panel$ret[!known] <- NA_real_
  rownames(panel) <- NULL
  panel
}
