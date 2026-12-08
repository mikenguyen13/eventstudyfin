# Prepare data for an event study

`es_data()` is step one of the pipeline `es_data()` -\>
[`es_fit()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_fit.md)
-\>
[`es_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test.md).
It validates long-format return data, places every event on a trading
calendar, builds the estimation and event windows, applies the
minimum-observation and missing-data rules, and handles overlapping
events. Nothing is estimated here.

## Usage

``` r
es_data(
  returns = NULL,
  events = NULL,
  firm = "firm",
  date = "date",
  ret = "ret",
  market = NULL,
  rf = NULL,
  factors = NULL,
  market_data = NULL,
  event_date = "event_date",
  event_id = NULL,
  event_time = NULL,
  estimation_window = c(-250L, -11L),
  event_window = c(-10L, 10L),
  min_estimation = 100L,
  max_missing_event = 0L,
  calendar = NULL,
  nontrading_event = c("next", "previous", "drop"),
  overlap = c("mask", "flag", "drop", "error"),
  after_close = NULL,
  exchange = NULL,
  return_type = c("simple", "log"),
  excess = FALSE,
  price = NULL,
  dividend = NULL,
  adjust = NULL,
  volume = NULL,
  zero_volume = c("keep", "missing"),
  trade_to_trade = FALSE,
  market_by = NULL,
  winsorize = NULL,
  trim = NULL,
  max_zero_returns = 1,
  quiet = FALSE,
  source = NULL,
  source_args = list()
)
```

## Arguments

- returns:

  Data frame of returns in long format.

- events:

  Data frame of events (calendar layout) with columns `firm` and
  `event_date`; extra columns (e.g. firm characteristics) are kept and
  carried into
  [`es_car()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aggregate.md)
  output. `NULL` for the event-time layout.

- firm, date, ret:

  Column names of the firm identifier, the trading date and the firm's
  simple return. `firm` must have the same name in `returns` and
  `events`.

- market:

  Column name of the market return (role `market`), or `NULL`.

- rf:

  Column name of the risk-free rate (role `rf`), or `NULL`.

- factors:

  Named character vector mapping factor roles to column names, e.g.
  `c(smb = "SMB", hml = "HML")`. Unnamed entries use the column name as
  role.

- market_data:

  Optional date-level data frame holding the `date`, `market`, `rf` and
  `factors` columns. Use it when market/factor data come from a separate
  file.

- event_date:

  Column name of the event date in `events`.

- event_id:

  Optional column name of a unique event identifier (in `events` for the
  calendar layout, in `returns` for the event-time layout). Defaults to
  an `event_id` column of `events` if there is one, else
  `"<firm>_<event_date>"` (calendar), or to the firm id (event time).

- event_time:

  Column name of relative trading day (0 = event day) for the event-time
  layout; `NULL` for the calendar layout.

- estimation_window, event_window:

  Integer vectors `c(start, end)` in trading days relative to the event.
  The two windows must not overlap. The estimation window normally
  precedes the event window; a post-event estimation window (e.g.
  `c(11, 250)`) is allowed for samples where the pre-event period is
  unrepresentative, such as IPOs.

  **Per-event windows** (calendar layout): give the names of a start and
  an end column of `events` instead, e.g.
  `event_window = c("ew_start", "ew_end")`, for either window or both.
  Each event is then fitted on its own estimation window and its
  abnormal returns cover its own event window, as in eventstudytools.com
  request files
  ([`es_read_arc()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_read_arc.md)).
  The columns are kept in `$events` as `estimation_start`,
  `estimation_end`, `event_start` and `event_end`; `$spec` holds the
  span of all windows. A test window keeps, for each event, the days
  inside that event's own window (`n_days` in
  [`es_car()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aggregate.md)),
  so `window = d$spec$event_window` tests every event over its full
  window.
  [`es_att()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_att.md)
  needs one window pair.

- min_estimation:

  Minimum number of non-missing estimation-window returns required to
  keep an event.

- max_missing_event:

  Maximum number of missing returns allowed in the event window.

- calendar:

  Optional vector of trading dates (calendar layout only), or with
  `market_by` a list of them named by its values, one per exchange.

- nontrading_event:

  What to do when an event date is not a trading day: `"next"` trading
  day, `"previous"` trading day, or `"drop"` the event.

- overlap:

  How to treat events of the same firm whose event windows overlap, or
  whose estimation window contains another event's event window. The two
  conditions are checked independently and marked in `$events$overlap`
  as `"overlapping_event_window"`, `"contaminated_estimation"` or
  `"both"`. `"mask"` keeps every event and sets to missing the
  estimation-window returns (and `volume`) that fall in another event
  window of the same firm; `"flag"` keeps and marks only; `"drop"` drops
  every event whose estimation window is contaminated, and every event
  whose event window overlaps an earlier event of the same firm;
  `"error"` stops. Masked days count as missing for `min_estimation`.
  Overlapping event windows are kept under `"mask"` and `"flag"`: their
  abnormal returns mix both events.

- after_close:

  Optional exchange closing time `"HH:MM"`, or a column of `events`
  holding each event's close (`NA` falls back to the exchange's close).
  When `event_date` holds date-times (POSIXct), events at or after this
  local time are moved to the next trading day, whatever
  `nontrading_event` says. Date-times are converted to dates in the
  exchange's time zone if `exchange` is given, else in their own
  (`tzone` attribute), never in UTC. See the section "Announcement
  times".

- exchange:

  Optional exchange of the events: a MIC or acronym from
  [`es_exchanges()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_exchange.md),
  an
  [`es_exchange_profile()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_exchange_profile.md),
  or a column of `events` naming each event's exchange. Announcement
  date-times are read in its time zone, and its closing time is the
  default `after_close`.

- return_type:

  `"simple"` (default) or `"log"` returns for the analysis. See the
  section "Return definitions".

- excess:

  If `TRUE`, analyse returns in excess of the `rf` role.

- price:

  Optional column of closing prices (calendar layout). If given, firm
  returns are built with
  [`es_returns_from_prices()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_returns_from_prices.md)
  and the `ret` column is not used.

- dividend, adjust:

  Optional columns of cash dividends (on the ex-date) and of the
  cumulative price adjustment factor (CRSP `cfacpr` convention), used
  with `price`.

- volume:

  Optional column of trading volume, preferably share turnover (shares
  traded / shares outstanding), carried into the panel for
  [`es_volume()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_volume.md).

- zero_volume:

  What a day with zero `volume` means: `"keep"` its return (default), or
  treat it as a day without a trade and set its return (or its price,
  with `price`) to missing, so the thin-trading rules and
  `trade_to_trade` see it.

- trade_to_trade:

  If `TRUE`, a missing firm return marks a day without a trade: the next
  return spans the gap, the market and factor returns on that day are
  compounded over the same days, and a `gap` column records the number
  of days spanned (Maynes and Rumsey 1993). Use with
  `model = "trade_to_trade"`, `price =` (returns are then measured from
  the last traded price), and a `max_missing_event` that allows the
  expected number of non-trading days. See
  [es_models_extra](https://mikenguyen13.github.io/eventstudyfin/reference/es_models_extra.md).

- market_by:

  Optional column of `events` naming, per event, the role to use as its
  market return, e.g. the home index in a multi-country sample:
  `factors = c(uk = "ftse", jp = "nikkei"), market_by = "index"`, with
  `index` taking values `"market"`, `"uk"` or `"jp"`. Each event's time
  then counts the trading days of its own index (the dates it has a
  return), so a local holiday is not an event day; pass `calendar` as a
  list named by these values to use exchange calendars instead.

- winsorize, trim:

  Optional tail proportion(s) for firm returns: one number for both
  tails (e.g. `0.01`: 1st and 99th percentiles) or `c(lower, upper)`.
  Use at most one of them.

- max_zero_returns:

  Maximum share of zero returns among non-missing estimation-window
  returns (thin-trading screen). Default 1, no screen.

- quiet:

  If `TRUE`, suppress the message that summarises dropped events.

- source:

  Optional data-source adapter: an
  [`es_source()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source.md)
  object or the name of a registered source. The source supplies
  `returns`, `events` and `market_data` in the canonical shape of
  [`es_contract()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_contract.md),
  so `returns`, `market_data`, `event_time` and the column-name
  arguments (`firm`, `date`, `ret`, `market`, `rf`, `factors`,
  `event_date`, `event_id`) are not used; roles are taken from the
  canonical column names. `events`, if given, is passed to the source's
  `fetch()`.

- source_args:

  Named list of further arguments for the source's `fetch()` (e.g. date
  ranges, a connection object).

## Value

An object of class `es_data`: a list with

- panel:

  tibble, one row per usable event and relative day in the estimation
  and event windows: `event_id`, `firm`, `event_time`, `date`, `window`
  (`"estimation"` or `"event"`), `ret`, and one column per available
  role.

- events:

  tibble, one row per input event with `event_id`, `firm`, `event_date`,
  `trading_date`, `n_estimation`, `n_event_missing`, `overlap`, `status`
  (`"ok"` or `"dropped"`), `reason`, plus any extra event columns.

- spec:

  list of the settings used.

- calendar:

  the trading calendar (calendar layout), else `NULL`.

- returns, market:

  calendar layout only: the full validated firm return history (`firm`,
  `date`, `ret`) and the date-level market/factor table, before any
  event filters. Used by
  [`es_calendar_time()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_calendar_time.md),
  which must not inherit the estimation-window requirements. `NULL` for
  the event-time layout.

## Two input layouts

**Calendar layout (recommended).** `returns` has one row per firm and
trading date; `events` has one row per event with the firm id and the
event (announcement) date. Event time is counted in *trading days* on
the trading calendar, so weekends and holidays are skipped
automatically.

**Event-time layout.** If your data are already aligned (one row per
event and relative day), pass the relative-day column via `event_time`
and leave `events = NULL`. Each value of `event_id` (or of `firm` when
`event_id` is `NULL`) is one event.

## Factor and market columns

Market and factor returns may live in `returns` (repeated on every firm
row) or in a separate date-level table passed as `market_data`. They are
mapped to *roles* that models refer to: `market` (total market return),
`rf` (risk-free rate), and the names of `factors`, e.g.
`factors = c(mktrf = "Mkt-RF", smb = "SMB", hml = "HML")`. Built-in
models use the roles `market`, `rf`, `mktrf`, `smb`, `hml`, `rmw`, `cma`
and `umd`, and the further roles that
[`es_factor_roles()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_factor_roles.md)
lists for each model. If `market` and `rf` are supplied and no `mktrf`
factor is, `mktrf` is derived as `market - rf`. All returns must be
**simple returns in decimal units** (0.01 = 1%); see "Return
definitions" for log and excess returns and for building returns from
prices.

## Return definitions

Inputs are simple decimal returns (or prices, see `price`). Three
choices then define the returns every later step works with, applied in
this order to firm, market and risk-free returns alike:

1.  **Scale** (`return_type`). `"simple"` (default) or `"log"`
    (\\\log(1+R)\\). Log returns add up over time, so a log CAR is an
    exact multi-day return and is less skewed; simple returns aggregate
    across firms, so portfolio and calendar-time results need them
    (Campbell, Lo and MacKinlay 1997, ch. 1 and 4). Long-short factors
    (`smb`, `hml`, ...) are left as supplied; `mktrf` is derived from
    the rescaled `market` and `rf` unless you supply it.

2.  **Excess returns** (`excess = TRUE`). Subtract `rf` from firm and
    market returns. The `rf` role is then zero, so models that already
    work in excess returns (`"capm"`, `"ff3"`, ...) are unchanged, while
    `"mean"` and `"market"` become their excess-return versions (Jensen
    1968).

3.  **Outliers** (`winsorize` or `trim`). Pooled over all firm-day
    returns in `returns`. Winsorizing clips returns to the tail
    percentiles; trimming sets them to missing, so the missing-data
    rules apply. To winsorize CARs across events instead, use the
    arguments of the same name in
    [`es_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test.md).

[`es_car()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aggregate.md)
sums abnormal returns on either scale;
[`es_bhar()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aggregate.md)
always compounds on the simple scale.

**Thin trading.** `min_estimation` drops events with too few non-missing
estimation returns; `max_zero_returns` also drops events whose share of
zero returns in the estimation window is too high, the usual sign of a
stock that rarely trades (Lesmond, Ogden and Trzcinka 1999). The share
is reported in `$events$zero_share`. Where vendors carry the last close
forward on days without a trade, as in many emerging markets,
`zero_volume = "missing"` with `volume` turns those days into missing
returns, and `trade_to_trade = TRUE` then spans them.

## Trading calendar

Event time is measured on the trading calendar. By default it is the set
of dates with a non-missing market return (from `market_data` if given,
otherwise from `returns`); if no market column is given it is every date
that appears in `returns`. Supply `calendar` to override, e.g. an
exchange calendar. Firm returns missing on a calendar date are treated
as missing (thin trading), not skipped, so a stock that did not trade
does not shift its own event clock. In multi-country samples with
`market_by`, each event uses the calendar of its own index.

Taking the calendar from the market index works in every country: it
holds the days that market actually traded, whatever its weekend (Sunday
to Thursday in Egypt and Bangladesh), its holidays (Lunar New Year, Eid,
Diwali) or its unscheduled closures. Event and estimation windows of the
same firm are compared in calendar dates, so overlap rules hold when a
firm's events are counted on different calendars.

Data problems shift this clock without any error, so `es_data()` warns
when

- a firm return falls on a date its calendar lacks, inside the
  calendar's span. That return is dropped, and if the market data simply
  miss a day the market was open, every later day moves one step in
  event time.

- a calendar it infers fails
  [`es_check_calendar()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_check_calendar.md):
  trading on all seven days of the week (weekends filled in), many
  exactly zero market returns (holidays filled with the last close), or
  a gap of more than 20 calendar days. A calendar you pass as `calendar`
  is taken as given.

Drop reasons in `$events$reason` count the days a window reaches outside
the trading calendar, where more data, not a looser rule, is the fix.

## Announcement times

Give `event_date` as date-times (POSIXct) to place announcements made
after the close on the next trading day. Day 0 then depends on the local
clock of the exchange, which `exchange` supplies: each announcement is
read in the exchange's time zone (so times stored in UTC, as most news
feeds store them, land on the right local day, daylight saving
included), and its closing time from
[`es_exchange()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_exchange.md)
is the default for `after_close`. A date-time without a time zone is
read as the exchange's local clock. In multi-country samples, name a
column of `events` that holds each event's exchange.

The profiles hold today's hours. Where your sample had others, give
`after_close` as a column of `events` with each event's close: half-day
sessions before holidays (the NYSE closes at 13:00 the day after
Thanksgiving), shorter sessions during Ramadan in Pakistan and
Bangladesh, a late close on Korea's college entrance exam day, or a
changed close (Tokyo moved from 15:00 to 15:30 on 5 November 2024).

## Defaults and their sources

- `estimation_window = c(-250, -11)`: 240 trading days ending ten days
  before the event, so pre-event leakage does not contaminate the
  benchmark. MacKinlay (1997) uses a 250-day estimation window that ends
  before the event window; Brown and Warner (1985) use days -244 to -6.

- `event_window = c(-10, 10)`: the span over which abnormal returns are
  computed and plotted; test windows (e.g. `c(-1, 1)`) must lie inside
  it. MacKinlay (1997) uses -20 to +20 for earnings announcements;
  shorter windows give more powerful tests when the event date is known
  (Brown and Warner 1985).

- `min_estimation = 100`: a conservative rule so that each event's
  variance estimate is based on enough data for standardised tests to
  behave (Patell's variance factor df/(df - 2) needs more than two
  residual degrees of freedom; with too few the factor and the t
  approximation are unstable). Lower it for thinly traded samples and
  say so in your paper.

- `max_missing_event = 0`: drop an event if any event-window return is
  missing, so every CAR covers the same number of days.

- `nontrading_event = "next"`: an event dated on a non-trading day is
  first priced on the next trading day. Announcements after the close
  are moved to the next day only if you supply date-times and
  `after_close` or `exchange`.

- `overlap = "mask"`: a firm's other events stay out of its benchmark
  without losing any event. The estimation-window days that fall in
  another event window of the same firm are set to missing, the effect
  of one dummy per contaminated day (Karafiath 1988). Dropping such
  events instead costs power (Aktas, de Bodt and Cousin 2007) and, with
  periodic events, keeps only each firm's first one
  ([`es_exclusion_sim()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_exclusion_sim.md)).
  Overlaps stay flagged in `$events$overlap`, so the decision stays
  visible.

## References

Aktas, N., de Bodt, E., & Cousin, J.-G. (2007). Event studies with a
contaminated estimation period. *Journal of Corporate Finance*, 13(1),
129-145.

Brown, S. J., & Warner, J. B. (1985). Using daily stock returns: The
case of event studies. *Journal of Financial Economics*, 14(1), 3-31.

Campbell, J. Y., Lo, A. W., & MacKinlay, A. C. (1997). *The Econometrics
of Financial Markets*. Princeton University Press.

Jensen, M. C. (1968). The performance of mutual funds in the period
1945-1964. *Journal of Finance*, 23(2), 389-416.

Karafiath, I. (1988). Using dummy variables in the event methodology.
*Financial Review*, 23(3), 351-357.

Lesmond, D. A., Ogden, J. P., & Trzcinka, C. A. (1999). A new estimate
of transaction costs. *Review of Financial Studies*, 12(5), 1113-1141.

MacKinlay, A. C. (1997). Event studies in economics and finance.
*Journal of Economic Literature*, 35(1), 13-39.

## See also

[`es_fit()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_fit.md),
[`event_study()`](https://mikenguyen13.github.io/eventstudyfin/reference/event_study.md),
[`es_simulate()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_simulate.md),
[`es_returns_from_prices()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_returns_from_prices.md).

Other pipeline:
[`es_check_calendar()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_check_calendar.md),
[`es_event_time()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_event_time.md),
[`es_fit()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_fit.md),
[`es_read_arc()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_read_arc.md),
[`es_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test.md),
[`es_write_arc()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_write_arc.md),
[`event_study()`](https://mikenguyen13.github.io/eventstudyfin/reference/event_study.md)

## Examples

``` r
d <- es_data(sim_returns, sim_events, market = "mkt")
d
#> <es_data> finance event study data
#>   Layout:            calendar
#>   Events:            40 usable of 40 (40 firms)
#>   Estimation window: (-250,-11), min 100 obs
#>   Event window:      (-10,10)
#>   Returns:           simple
#>   Roles available:   market
#>   Trading calendar:  568 days, 2015-01-02 to 2017-03-07

# Factor data in a separate table, Fama-French roles
d_ff <- es_data(
  sim_returns[, c("firm", "date", "ret")], sim_events,
  market_data = sim_factors, market = "mkt", rf = "rf",
  factors = c(
    smb = "smb", hml = "hml", rmw = "rmw", cma = "cma",
    umd = "umd"
  )
)

# Data already in event time
et <- es_data(sim_event_time, event_time = "event_time", market = "mkt")
```
