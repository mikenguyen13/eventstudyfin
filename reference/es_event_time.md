# Align returns of any frequency to event time

Turns timestamped returns (intraday bars, daily, weekly or monthly) and
event timestamps into the event-time layout of
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md),
counting *bars* relative to the event: bar 0 is the first bar of the
firm's series at or after the event time. This is how intraday
(minute-level) event studies run in the package: align, then
`es_data(aligned, event_time = "event_time", event_id = "event_id", ...)`.

## Usage

``` r
es_event_time(
  returns,
  events,
  window,
  firm = "firm",
  time = "time",
  event_time = "event_time",
  event_id = NULL
)
```

## Arguments

- returns:

  Data frame with `firm`, `time` (POSIXct, Date or numeric) and return
  columns (plus any market or factor columns).

- events:

  Data frame with `firm` and `event_time` (same type as `time`), and
  optionally `event_id`.

- window:

  Bars to keep, `c(start, end)` relative to the event (cover your
  estimation and event windows).

- firm, time, event_time:

  Column names.

- event_id:

  Column of `events` with event ids, or `NULL` to build
  `"<firm>_<time>"`.

## Value

A tibble with `event_id`, `firm`, `event_time` (integer bars), `time`
and the other columns of `returns`.

## Details

Bars are counted on each firm's own timestamps, so use a regular grid
(fill bars without trades with a zero or `NA` return) when trading is
sparse; overnight gaps count as one bar.

## See also

Other pipeline:
[`es_check_calendar()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_check_calendar.md),
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md),
[`es_fit()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_fit.md),
[`es_read_arc()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_read_arc.md),
[`es_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test.md),
[`es_write_arc()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_write_arc.md),
[`event_study()`](https://mikenguyen13.github.io/eventstudyfin/reference/event_study.md)

## Examples

``` r
set.seed(1)
t0 <- as.POSIXct("2024-03-01 09:30", tz = "UTC")
bars <- data.frame(
  firm = "A", time = t0 + 60 * (0:599),
  ret = rnorm(600, 0, 0.001), mkt = rnorm(600, 0, 0.0008)
)
ev <- data.frame(firm = "A", event_time = t0 + 60 * 450 + 20)
al <- es_event_time(bars, ev, window = c(-400, 60))
d <- es_data(al,
  event_time = "event_time", event_id = "event_id", market = "mkt",
  estimation_window = c(-400, -31), event_window = c(-30, 60)
)
es_test(es_fit(d), window = c(0, 5))
#> # A tibble: 7 × 16
#>   test  window     n estimate statistic p_value stars label measure window_start
#>   <chr> <chr>  <int>    <dbl>     <dbl>   <dbl> <chr> <chr> <chr>          <int>
#> 1 t     (0,5)      1 -0.00427    NA     NA      ""    Cros… car                0
#> 2 pate… (0,5)      1 -0.00427    -1.74   0.0810 "*"   Pate… car                0
#> 3 bmp   (0,5)      1 -0.00427    NA     NA      ""    Boeh… car                0
#> 4 kp    (0,5)      1 -0.00427    NA     NA      ""    Kola… car                0
#> 5 corr… (0,5)      1 -0.00427    -1.65   0.0995 "*"   Corr… car                0
#> 6 gen_… (0,5)      1 -0.00427    -0.952  0.341  ""    Gene… car                0
#> 7 grank (0,5)      1 -0.00427     1.73   0.0841 "*"   Kola… car                0
#> # ℹ 6 more variables: window_end <int>, df <dbl>, distribution <chr>,
#> #   alternative <chr>, median <dbl>, pct_positive <dbl>
```
