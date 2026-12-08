# Write EventStudyTools abnormal return calculator files

Writes events and closing prices as the three input files of the
Abnormal Return Calculator at
[EventStudyTools](https://www.eventstudytools.com) (EST), ready to
upload: `01_RequestFile.csv`, `02_FirmData.csv` and `03_MarketData.csv`.
The format is described in
[`es_read_arc()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_read_arc.md),
which reads the files back.

## Usage

``` r
es_write_arc(
  dir,
  events,
  prices,
  market_prices,
  firm = "firm",
  date = "date",
  price = "price",
  market_id = "market_id",
  event_date = "event_date",
  event_id = NULL,
  group = NULL,
  event_window = NULL,
  estimation_window = NULL,
  date_format = c("dmy", "iso"),
  overwrite = FALSE
)
```

## Arguments

- dir:

  Directory to write to; created if needed.

- events:

  Data frame of events, one row per event.

- prices:

  Data frame of firm closing prices, one row per firm and date.

- market_prices:

  Data frame of index closing prices. Without a `market_id` column it is
  a single index, named by the one `market_id` of `events` or else
  `"market"`.

- firm, date, price:

  Column names of the firm id (in `events` and `prices`), the date and
  the closing price (in `prices` and `market_prices`).

- market_id:

  Column name of the index id in `events` and `market_prices`. If
  `events` lacks it, every event uses the only index.

- event_date:

  Column name of the event date in `events`.

- event_id:

  Column name of whole-number event ids. `NULL` uses the column
  `event_id` if present, else numbers the events `1..n`.

- group:

  Column name of the grouping variable. `NULL` uses the column `group`
  if present, else `"all"`, one group.

- event_window, estimation_window:

  Windows `c(start, end)` in trading days relative to the event, shared
  by all events. `NULL` takes each event's window from the columns
  `event_start`, `event_end` (or `estimation_start`, `estimation_end`)
  of `events`, as returned by
  [`es_read_arc()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_read_arc.md),
  and otherwise uses the defaults of
  [`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md),
  `c(-10, 10)` and `c(-250, -11)`.

- date_format:

  `"dmy"` (default, `DD.MM.YYYY`) or `"iso"` (`YYYY-MM-DD`).

- overwrite:

  If `FALSE` (default), existing files are an error.

## Value

The three file paths, invisibly, named `request`, `firm_data` and
`market_data`.

## Details

Only price rows of the firms and indices in `events` are written, and
rows with a missing price are left out because EST rejects them. Lines
end in CRLF; files are Latin-1 when every id can be written in it (EST
expects "standard", non-UTF-8 CSV) and UTF-8 otherwise. EST requires
whole-number event ids, event windows starting in -50 to 0 and ending in
0 to 50, and an estimation window ending by day -1; events outside these
limits are written with a warning, since EST skips them.

## References

EventStudyTools. Instructions for the event study calculators.
<https://www.eventstudytools.com/instructions-axc>

## See also

[`es_read_arc()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_read_arc.md).

Other pipeline:
[`es_check_calendar()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_check_calendar.md),
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md),
[`es_event_time()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_event_time.md),
[`es_fit()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_fit.md),
[`es_read_arc()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_read_arc.md),
[`es_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test.md),
[`event_study()`](https://mikenguyen13.github.io/eventstudyfin/reference/event_study.md)

## Examples

``` r
ev <- sim_events[1:3, ]
r <- sim_returns[sim_returns$firm %in% ev$firm, ]
px <- data.frame(
  firm = r$firm, date = r$date,
  price = 100 * ave(1 + r$ret, r$firm, FUN = cumprod)
)
mk <- unique(sim_returns[c("date", "mkt")])
mk <- mk[order(mk$date), ]
# one index without an id column: named "market"
mk <- data.frame(date = mk$date, price = 50 * cumprod(1 + mk$mkt))
paths <- es_write_arc(file.path(tempdir(), "est_upload"), ev, px, mk,
  event_window = c(-5, 5), overwrite = TRUE
)
readLines(paths[["request"]])
#> [1] "1;F001;market;25.11.2016;all;-5;5;-11;240"
#> [2] "2;F002;market;05.02.2016;all;-5;5;-11;240"
#> [3] "3;F003;market;21.06.2016;all;-5;5;-11;240"
readLines(paths[["firm_data"]], n = 2)
#> [1] "F001;27.11.2015;99.7352761059415" "F001;30.11.2015;100.258419758459"
```
