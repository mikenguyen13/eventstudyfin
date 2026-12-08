# Check a trading calendar

Event time counts trading days, so a calendar that holds days the market
was closed, or lacks days it was open, shifts every window.
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md)
runs these checks on each calendar it builds from the market data and
warns when one fails. It takes a calendar you pass as `calendar =` as
given, so check that one yourself with `es_check_calendar()`.

## Usage

``` r
es_check_calendar(dates, market = NULL, max_gap = 20)
```

## Arguments

- dates:

  Trading dates: a Date vector or ISO date strings.

- market:

  Optional market returns, one per date, for the zero-return check.

- max_gap:

  Longest gap in calendar days between two consecutive trading dates
  that passes.

## Value

An `es_source_check` tibble with columns `check`, `status` (`"pass"`,
`"fail"` or `"skip"`) and `message`.

## Details

The checks look for patterns no exchange produces, so they hold in every
country and never assume which days are the weekend: the trading week
runs Sunday to Thursday in Egypt and Bangladesh, and it changed in Saudi
Arabia (2013), the United Arab Emirates (2022) and Israel (2026).

- **Seven trading days.** A year with at least 10 dates on each of the
  seven days of the week. Exchanges close one or two days a week, and
  occasional weekend sessions (India's Diwali session, makeup trading
  days) stay far below this bound, so a failure usually means the data
  vendor filled in the weekends.

- **Zero market returns.** The market return is exactly zero on more
  than 1% of the dates (and on more than two). A broad index almost
  never closes unchanged, so these are usually holidays filled with the
  last close.

- **Long gaps.** More than `max_gap` calendar days between two trading
  dates of daily data (weekly and monthly calendars skip this check).
  The longest regular closures (Lunar New Year, Golden Week, Eid) stay
  within about two weeks, so a longer gap means missing data unless the
  market was shut, as Athens was in 2015.

## See also

[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md),
whose section "Trading calendar" says how event time is counted.

Other pipeline:
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md),
[`es_event_time()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_event_time.md),
[`es_fit()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_fit.md),
[`es_read_arc()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_read_arc.md),
[`es_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test.md),
[`es_write_arc()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_write_arc.md),
[`event_study()`](https://mikenguyen13.github.io/eventstudyfin/reference/event_study.md)

## Examples

``` r
days <- seq(as.Date("2024-01-01"), as.Date("2024-12-31"), by = "day")
es_check_calendar(days) # weekends filled in
#> <es_source_check> 1 passed, 1 failed, 1 skipped
#>   [FAIL] trades on at most six days of the week: The calendar has dates on all seven days of the week in `2024`, so weekends were probably filled in and count as trading days.
#>   [skip] market return not filled with zeros
#>   [ok  ] no gap longer than 20 days

wk <- days[as.POSIXlt(days)$wday %in% 1:5]
set.seed(1)
mkt <- rnorm(length(wk), 0, 0.01)
mkt[c(1, 30, 60, 90, 120)] <- 0 # holidays carried at the last close
es_check_calendar(wk, market = mkt)
#> <es_source_check> 2 passed, 1 failed, 0 skipped
#>   [ok  ] trades on at most six days of the week
#>   [FAIL] market return not filled with zeros: The calendar has a market return of exactly 0 on 5 of 262 dates (e.g. `2024-01-01`, `2024-02-09`, `2024-03-22` (+2 more)), the usual sign of holidays filled with the last close.
#>   [ok  ] no gap longer than 20 days
```
