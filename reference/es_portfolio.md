# Event portfolios: one return series per group of events

Collapses the events of an
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md)
object into portfolios and returns a new `es_data` whose events are the
portfolios, so any model, test or plot runs on them unchanged. A
portfolio's return on relative day \\\tau\\ is the weighted mean of its
members' returns that day, and its market and factor returns are the
same mean of the members' own, so the portfolio's benchmark follows its
members even when their dates differ.

## Usage

``` r
es_portfolio(x, by = "event_date", weights = NULL)
```

## Arguments

- x:

  An `es_data` object.

- by:

  Columns of `x$events` whose values define the portfolios, or `NULL`
  for one portfolio of all events.

- weights:

  `NULL` (default) for equal weights, or a column of `x$events` holding
  non-negative weights, such as market capitalisation before the event.
  Weights stay fixed over the window.

## Value

An `es_data` object with one event per portfolio. `events` gains
`n_members`; the element `members` lists each member's portfolio,
`event_id`, `firm` and normalised `weight`.

## Details

**Why.** Events that share a date, such as a regulation that hits a
whole industry, have cross-correlated abnormal returns, and tests that
treat them as independent overstate significance. A portfolio's
estimation-window variance includes that covariance (Jaffe 1974; Brown
and Warner 1980, 1985; MacKinlay 1997). Choose the groups with `by`:

- `"event_date"` (default): one portfolio per calendar date, for
  clustered events.

- Any other column of the events table: an industry, a country or the id
  of a regulatory event that touched several firms on different days.

- `"firm"`: one portfolio per firm, for repeated events of the same
  firm, so serial announcers count once.

- `NULL`: every event in one portfolio, the crude dependence adjustment
  of Brown and Warner (1980).

The cost is power: a test on G portfolios has G observations, not N
events. Members missing a return on a day drop out of that day's mean,
and the benchmark is averaged over the same members.

The result has the event-time layout, since a portfolio has no single
firm or calendar to look up: calendar-time portfolios, BHARs from
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md),
control-firm models and matching need the firm-level object.

## References

Brown, S. J., & Warner, J. B. (1980). Measuring security price
performance. *Journal of Financial Economics*, 8(3), 205-258.

Brown, S. J., & Warner, J. B. (1985). Using daily stock returns: The
case of event studies. *Journal of Financial Economics*, 14(1), 3-31.

Jaffe, J. F. (1974). Special information and insider trading. *Journal
of Business*, 47(3), 410-428.

MacKinlay, A. C. (1997). Event studies in economics and finance.
*Journal of Economic Literature*, 35(1), 13-39.

## See also

Other analyses:
[`es_cross_section()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cross_section.md),
[`es_cross_section_days()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cross_section_days.md),
[`es_intraday_returns()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_intraday_returns.md),
[`es_intraday_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_intraday_test.md),
[`es_market_event()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_market_event.md),
[`es_market_response()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_market_response.md),
[`es_model_check()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_model_check.md),
[`es_operating()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_operating.md),
[`es_outcome()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_outcome.md),
[`es_spillover()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_spillover.md),
[`es_split()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_split.md),
[`es_value()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_value.md),
[`es_volatility()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_volatility.md),
[`es_volume()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_volume.md)

## Examples

``` r
d <- es_data(sim_returns, sim_events, market = "mkt")
# two size groups, equal weights
d$events$big <- d$events$size > stats::median(d$events$size)
p <- es_portfolio(d, by = "big")
p$members
#> # A tibble: 40 × 4
#>    portfolio event_id        firm  weight
#>    <chr>     <chr>           <chr>  <dbl>
#>  1 FALSE     F001_2016-11-25 F001    0.05
#>  2 FALSE     F002_2016-02-05 F002    0.05
#>  3 FALSE     F005_2016-08-18 F005    0.05
#>  4 FALSE     F006_2016-06-13 F006    0.05
#>  5 FALSE     F007_2016-05-24 F007    0.05
#>  6 FALSE     F012_2016-10-26 F012    0.05
#>  7 FALSE     F013_2016-03-31 F013    0.05
#>  8 FALSE     F015_2016-08-16 F015    0.05
#>  9 FALSE     F016_2016-01-14 F016    0.05
#> 10 FALSE     F018_2016-09-12 F018    0.05
#> # ℹ 30 more rows
es_test(es_fit(p), test = "t", window = c(-1, 1))
#> # A tibble: 1 × 16
#>   test  window     n estimate statistic p_value stars label measure window_start
#>   <chr> <chr>  <int>    <dbl>     <dbl>   <dbl> <chr> <chr> <chr>          <int>
#> 1 t     (-1,1)     2   0.0180      4.82   0.130 ""    Cros… car               -1
#> # ℹ 6 more variables: window_end <int>, df <dbl>, distribution <chr>,
#> #   alternative <chr>, median <dbl>, pct_positive <dbl>
```
