# Read EventStudyTools abnormal return calculator files

Reads the three input files of the Abnormal Return Calculator (ARC) at
[EventStudyTools](https://www.eventstudytools.com) (EST), computes
returns from the closing prices, and returns the arguments of
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md),
so a study prepared for EST runs in R with `do.call(es_data, arc)`.
[`es_write_arc()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_write_arc.md)
writes the files.

## Usage

``` r
es_read_arc(
  request,
  firm_data = NULL,
  market_data = NULL,
  return_type = c("simple", "log")
)
```

## Arguments

- request:

  Path of the request file, a data frame with its nine columns in order
  (names are ignored), or a directory holding the three files under
  EST's names (`01_RequestFile.csv`, `02_FirmData.csv`,
  `03_MarketData.csv`).

- firm_data, market_data:

  Paths of the firm and market price files, or data frames with their
  columns in order. Not needed when `request` is a directory.

- return_type:

  `"simple"` (default) or `"log"`, passed on to
  [`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md).

## Value

A named list of
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md)
arguments:

- returns:

  tibble: `firm`, `date`, `ret` (simple return) and `market`, the return
  of the firm's index on that date (`NA` for a firm paired with more
  than one index). Firms not in the request are dropped.

- events:

  tibble: `event_id`, `firm`, `event_date`, `group`, `market_id`, and
  the event's windows `event_start`, `event_end`, `estimation_start`,
  `estimation_end`. Ids are character.

- market_data:

  tibble: `date`, one column of simple returns per index of the request,
  named by its id, and any factor columns.

- market, rf, factors, market_by:

  the role arguments (see "Market indices"); `NULL` when not used.

- event_id, event_date:

  `"event_id"` and `"event_date"`.

- estimation_window, event_window:

  the windows shared by all events, or the names of the per-event window
  columns of `events`.

- return_type:

  as given.

## File format

Each file has one record per line, fields separated by `;`, no header
row (a header row is detected and skipped) and dates as `DD.MM.YYYY` or
`YYYY-MM-DD`.

- `01_RequestFile.csv`, one line per event: event id; firm id; market
  id; event date; grouping variable; start of the event window; end of
  the event window; end of the estimation window; length of the
  estimation window. Window bounds are trading days relative to the
  event day 0, so `-10;10;-11;120` is the event window (-10, 10) and the
  estimation window (-130, -11).

- `02_FirmData.csv`: firm id; date; closing price.

- `03_MarketData.csv`: market id; date; closing price. For EST's factor
  models it has further columns of daily decimal returns, read as roles
  by their number: `rf` (4 columns); `rf`, `smb`, `hml` (6); plus `umd`
  (7); or plus `rmw`, `cma` (8).

Ids are matched as text. Empty, `NA` and `NULL` prices are missing; a
decimal comma is read as a decimal point. Files may be UTF-8 or Latin-1
(Excel's "CSV" in Western locales); a byte-order mark is ignored.

## Returns

Returns are computed for each id from consecutive price rows sorted by
date, \\R_t = P_t / P\_{t-1} - 1\\; a missing price leaves the returns
of its day and the next day missing rather than spanning the gap. `ret`
and the market columns are simple returns, which
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md)
requires; with `return_type = "log"` the list asks
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md)
for log returns, which are then exactly \\\log(P_t / P\_{t-1})\\.

## Market indices

Each event uses the index named in its request line. With one index in
the request, that index is the `market` role. With several, each index
is a factor role named by its id and `market_by = "market_id"` gives
every event its own index (see
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md));
the trading calendar is then every date on which any of these indices
has a price, so pass `calendar =` when exchanges differ.

## Windows that differ across events

When every request line has the same windows they are returned as
`estimation_window` and `event_window` pairs. Otherwise they name the
window columns of `events`, so
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md)
fits each event on its own windows (see its per-event windows).

## References

EventStudyTools. Instructions for the event study calculators.
<https://www.eventstudytools.com/instructions-axc>

## See also

[`es_write_arc()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_write_arc.md),
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md).

Other pipeline:
[`es_check_calendar()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_check_calendar.md),
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md),
[`es_event_time()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_event_time.md),
[`es_fit()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_fit.md),
[`es_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test.md),
[`es_write_arc()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_write_arc.md),
[`event_study()`](https://mikenguyen13.github.io/eventstudyfin/reference/event_study.md)

## Examples

``` r
# EST files for ten simulated events, with prices built from returns
ev <- sim_events[1:10, ]
r <- sim_returns[sim_returns$firm %in% ev$firm, ]
px <- data.frame(
  firm = r$firm, date = r$date,
  price = 100 * ave(1 + r$ret, r$firm, FUN = cumprod)
)
mk <- unique(sim_returns[c("date", "mkt")])
mk <- mk[order(mk$date), ]
mk <- data.frame(market_id = "SIM", date = mk$date, price = 50 * cumprod(1 + mk$mkt))
dir <- file.path(tempdir(), "est")
es_write_arc(dir, ev, px, mk,
  event_window = c(-5, 5),
  estimation_window = c(-130, -11), overwrite = TRUE
)

arc <- es_read_arc(dir)
arc$events
#> # A tibble: 10 × 9
#>    event_id firm  event_date group market_id event_start event_end
#>    <chr>    <chr> <date>     <chr> <chr>           <int>     <int>
#>  1 1        F001  2016-11-25 all   SIM                -5         5
#>  2 2        F002  2016-02-05 all   SIM                -5         5
#>  3 3        F003  2016-06-21 all   SIM                -5         5
#>  4 4        F004  2016-10-11 all   SIM                -5         5
#>  5 5        F005  2016-08-18 all   SIM                -5         5
#>  6 6        F006  2016-06-13 all   SIM                -5         5
#>  7 7        F007  2016-05-24 all   SIM                -5         5
#>  8 8        F008  2016-02-24 all   SIM                -5         5
#>  9 9        F009  2016-01-01 all   SIM                -5         5
#> 10 10       F010  2016-03-31 all   SIM                -5         5
#> # ℹ 2 more variables: estimation_start <int>, estimation_end <int>
d <- do.call(es_data, arc)
es_test(es_fit(d), test = "t", window = c(-1, 1))
#> # A tibble: 1 × 16
#>   test  window     n estimate statistic p_value stars label measure window_start
#>   <chr> <chr>  <int>    <dbl>     <dbl>   <dbl> <chr> <chr> <chr>          <int>
#> 1 t     (-1,1)    10   0.0276      3.78 0.00436 ***   Cros… car               -1
#> # ℹ 6 more variables: window_end <int>, df <dbl>, distribution <chr>,
#> #   alternative <chr>, median <dbl>, pct_positive <dbl>
```
