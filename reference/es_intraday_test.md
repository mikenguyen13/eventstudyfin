# Intraday event study: percentile test with a data-driven event window

Tests whether an intraday event moved the price, and for how long, with
the nonparametric procedure of Rinaudo and Saha (2014), the percentile
test that eventstudytools.com describes for intraday event studies.
Intraday returns are far from normal and their volatility follows a
strong intraday pattern (Andersen and Bollerslev 1997), so the event-day
cumulative abnormal return (CAR) is compared with CARs over the *same
clock times* on control days rather than with a parametric distribution.

## Usage

``` r
es_intraday_test(
  data,
  events,
  firm = "firm",
  time = "time",
  value = "ret",
  event_time = "event_time",
  event_id = NULL,
  control_days = NULL,
  market = NULL,
  model = NULL,
  init_window = 5L,
  p = 0.05,
  alternative = c("two.sided", "less", "greater")
)
```

## Arguments

- data:

  Data frame of intraday returns (for example from
  [`es_intraday_returns()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_intraday_returns.md))
  with one row per firm and bar.

- events:

  Data frame with one row per event: `firm` and `event_time` (POSIXct)
  columns, and optionally `event_id`. A firm may have several events,
  also on the same day.

- firm, time, value:

  Column names in `data` of the firm id, the bar time stamp (POSIXct)
  and the (abnormal) return. `firm` also names the firm column of
  `events`.

- event_time:

  Column of `events` with the event time stamps. Clock times are read in
  the time zone of `data[[time]]`.

- event_id:

  Column of `events` with event ids, or `NULL` to build
  `"<firm>_<event time>"`.

- control_days:

  `NULL` (default: all days without an event of the firm), a vector of
  dates used for every firm, or a data frame with the `firm` column and
  a `date` column.

- market:

  Optional column of `data` with the market (index) return of the same
  bar.

- model:

  Benchmark: `"none"` (use `value` as is; default without `market`),
  `"market_adjusted"` or `"market"` (market model estimated on control
  days; default with `market`).

- init_window:

  Number of bars in the initial window, \\m\\.

- p:

  Significance level of the test.

- alternative:

  `"two.sided"` (default), `"less"` (negative effect) or `"greater"`
  (positive effect).

## Value

An object of class `es_intraday_test`, a list with

- `events`: tibble with one row per event: `event_id`, `firm`,
  `event_time`, `status` (`"ok"` if tested, otherwise why not:
  `"no_data"`, `"after_close"`, `"short_window"`, `"no_controls"`),
  `significant`, `car` (over the significant window, or over the initial
  window if not significant), `duration` (bars in the significant
  window, 0 if not significant), `duration_minutes`, `p_value`, `lower`
  and `upper` thresholds and `n_control` (control days) for that window,
  `n_bars` (bars in that window), `start` and `end` (clock times of its
  first and last bar) and `stop` (why the window stopped growing:
  `"not_significant"`, `"next_event"` or `"day_end"`);

- `path`: tibble with one row per tested event and bar until the day's
  end or the next event: `event_id`, `firm`, `bar` (bars since the
  event; the window covers bars 0 to `bar`), `time`, `car`, `lower`,
  `upper`, `p_value`, `n_control`, `significant` (at that window) and
  `in_window` (inside the data-driven event window);

- `models`: per-firm market-model coefficients (`model = "market"`);

- `control_days`: tibble of the control days of each firm;

- the settings `p`, `alternative`, `init_window` and `model`.

[`tidy()`](https://generics.r-lib.org/reference/tidy.html) returns the
event table,
[`glance()`](https://generics.r-lib.org/reference/glance.html) a one-row
summary and
[`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
the CAR path against the control-day band, one panel per event.

## Details

For each event:

1.  Bar 0 is the first bar at or after the event time on the event day,
    as in
    [`es_event_time()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_event_time.md).
    An event before the open is tested from the first bar of the day;
    build returns with `es_intraday_returns(overnight = TRUE)` so that
    bar carries the opening gap (the control days' opening gaps are then
    its reference).

2.  The event-day CAR over the first `init_window` bars is compared with
    the CARs over the same clock minutes on every control day.

3.  It is significant if it lies beyond the control-day percentiles
    (`alternative`).

4.  If it is significant, the window grows one bar at a time while the
    CAR stays significant. It stops at the first bar whose window is not
    significant, at the bar before the firm's next event that day, or at
    the last bar of the trading day. The length of the significant
    window, which is also the index of the stopping bar, is the
    estimated duration of the effect.

Keep `init_window` no longer than the shortest effect you want to
detect: a price impact that reverses within the initial window cancels
out of its CAR.

**Clock time.** Bars are matched across days by their clock minute
(HH:MM in the time zone of `time`), never by position, so a missing bar
on one day does not shift the others; give `data` one bar per minute (or
per 5 minutes, ...). Within a day's trading span (first to last bar) a
missing bar or an `NA` value counts as a zero return: no recorded price
change, as with previous-tick prices. A control day that does not trade
over the whole window (late open, early close) is left out of the
reference distribution for that window. No window crosses a day
boundary, on the event day or on control days.

**Percentiles and p-values.** With \\N\\ control-day CARs and tail
probability \\a\\ (\\p/2\\ two-sided, \\p\\ one-sided), the lower
threshold is the \\j\\-th smallest control CAR and the upper threshold
the \\j\\-th largest, \\j = \lfloor a(N+1) \rfloor\\. The p-value is the
percentile rank of the event CAR, \\(1 + \\\\C_d \le CAR\\)/(N+1)\\ for
the lower tail, its mirror image for the upper tail, and twice the
smaller of the two (at most 1) for a two-sided test; the CAR is
significant exactly when this p-value is at most `p`. If the event day
is exchangeable with the control days under the null, the test rejects
with probability at most `p`, and exactly `p` when \\a(N+1)\\ is a whole
number (Davison and Hinkley 1997, ch. 4). Interpolated sample quantiles
would over-reject with the 20 to 60 control days typical of intraday
studies. Rejection needs at least \\\lceil 1/a \rceil - 1\\ control days
(39 for a two-sided 5% test).

**Abnormal returns.** `value` may hold abnormal returns already, or raw
returns tested as they are (`model = "none"`). With a `market` column,
`model = "market_adjusted"` subtracts the market return and
`model = "market"` (the default when `market` is given) subtracts
\\\hat\alpha_i + \hat\beta_i R\_{mt}\\, estimated by OLS per firm on
control-day bars only, so the event cannot contaminate its own
benchmark. Marshall, Nguyen and Visaltanachoti (2019) find mean-,
market- and matched-firm-adjusted intraday returns well specified over
intervals up to an hour.

**Volatility and volume.** `value` may be any per-bar quantity, not only
returns: squared or absolute returns test for abnormal volatility, and
share turnover or log volume for abnormal trading activity. Both follow
a U-shaped intraday pattern (Andersen and Bollerslev 1997), which the
same-clock-time control days absorb, so no seasonal adjustment is
needed. Use `model = "none"` and, for a rise, `alternative = "greater"`.

**Control days.** By default every day of the firm in `data` on which it
has no event. `control_days` restricts them, for example to the 60
trading days before the event. The firm's event days are always removed.
For a parametric intraday study that counts bars across days, use
[`es_event_time()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_event_time.md)
and
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md).

## References

Rinaudo, A., & Saha, A. (2014). An intraday event study methodology for
determining loss causation. *Journal of Financial Perspectives*, 2(2),
July 2014. EY Global Financial Services Institute.

Andersen, T. G., & Bollerslev, T. (1997). Intraday periodicity and
volatility persistence in financial markets. *Journal of Empirical
Finance*, 4(2-3), 115-158.

Davison, A. C., & Hinkley, D. V. (1997). *Bootstrap Methods and their
Application*, chapter 4. Cambridge University Press.

Marshall, B. R., Nguyen, N. H., & Visaltanachoti, N. (2019). A note on
intraday event studies. *European Accounting Review*, 28(3), 605-619.
[doi:10.1080/09638180.2018.1530606](https://doi.org/10.1080/09638180.2018.1530606)

## See also

Other analyses:
[`es_adjustment()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_adjustment.md),
[`es_cross_section()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cross_section.md),
[`es_cross_section_days()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cross_section_days.md),
[`es_intraday_returns()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_intraday_returns.md),
[`es_market_event()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_market_event.md),
[`es_market_response()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_market_response.md),
[`es_model_check()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_model_check.md),
[`es_operating()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_operating.md),
[`es_outcome()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_outcome.md),
[`es_portfolio()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_portfolio.md),
[`es_spillover()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_spillover.md),
[`es_split()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_split.md),
[`es_value()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_value.md),
[`es_volatility()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_volatility.md),
[`es_volume()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_volume.md)

## Examples

``` r
set.seed(1)
g <- expand.grid(minute = 0:59, day = as.Date("2024-03-01") + 0:39)
bars <- data.frame(
  firm = "A",
  time = as.POSIXct(paste(g$day, "10:00"), tz = "UTC") + 60 * g$minute,
  ret = rnorm(nrow(g), 0, 0.001)
)
ev <- data.frame(firm = "A", event_time = as.POSIXct("2024-03-20 10:15", tz = "UTC"))
# the price jumps 1% at the event and gives it back 8 bars later
at <- match(ev$event_time + 60 * c(0, 8), bars$time)
bars$ret[at] <- bars$ret[at] + c(0.01, -0.01)
it <- es_intraday_test(bars, ev, init_window = 3)
it
#> <es_intraday_test> Rinaudo-Saha percentile test, two.sided, p = 0.05, initial window 3 bars, returns as given
#>   1 event, 1 tested, 1 significant; median 39 control days
#>  firm event_time       car    duration minutes p     sig stop           
#>  A    2024-03-20 10:15 0.0084 8        8       0.050 *   not_significant
tidy(it)
#> # A tibble: 1 × 16
#>   event_id        firm  event_time          status significant estimate duration
#>   <chr>           <chr> <dttm>              <chr>  <lgl>          <dbl>    <int>
#> 1 A_2024-03-20 1… A     2024-03-20 10:15:00 ok     TRUE         0.00837        8
#> # ℹ 9 more variables: duration_minutes <dbl>, p.value <dbl>, lower <dbl>,
#> #   upper <dbl>, n_control <int>, n_bars <int>, start <dttm>, end <dttm>,
#> #   stop <chr>
autoplot(it, bars = 30)
```
