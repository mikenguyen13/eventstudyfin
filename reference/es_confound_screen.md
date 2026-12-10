# Screen events for other Form 8-K events of the same firm

For each focal event, `es_confound_screen()` counts the event-driven
Form 8-K items of the same firm whose underlying event falls within
`window` of the event date. A firm that announces a merger in the same
week as a restatement or the departure of its chief executive has a
confounded event window. Since August 2004 most items must be filed
within four business days of the event, so the screen is a free,
rule-based record of what else happened to U.S. firms.

## Usage

``` r
es_confound_screen(
  events,
  filings,
  window = c(-1L, 1L),
  dating = c("event", "filing"),
  firm = "firm",
  event_date = "event_date",
  item = "item",
  report_date = "report_date",
  file_date = "file_date",
  filing = NULL,
  drivers = "Event-driven",
  calendar = NULL,
  items = eventstudyfin::es_8k_items,
  quiet = FALSE
)
```

## Arguments

- events:

  Data frame of focal events, with the firm and event date.

- filings:

  Data frame with one row per item of a Form 8-K filing.

- window:

  Two whole numbers: the days before and after the event date to screen,
  e.g. `c(-1, 1)`.

- dating:

  `"event"` or `"filing"`: the date that places an item.

- firm, event_date:

  Column names of the firm identifier (in both tables) and the event
  date in `events`.

- item, report_date, file_date:

  Column names in `filings` of the item code, the date of the earliest
  event reported on the cover page and the filing date.

- filing:

  Optional column, in both tables, with a filing identifier such as the
  accession number.

- drivers:

  Values of `items$driver` that count as confounds.

- calendar:

  Optional vector of trading dates, to count `window` in trading days.

- items:

  Item classification, by default
  [es_8k_items](https://mikenguyen13.github.io/eventstudyfin/reference/es_8k_items.md).

- quiet:

  If `TRUE`, no message about items dated by filing date.

## Value

`events` as a tibble with two columns added: `confound_n`, the number of
items in the window, and `confound_items`, their distinct codes (`NA`
when there are none).

## Dating

The cover page of each Form 8-K reports the date of the earliest event
reported, and the filing can follow up to four business days later.
`dating = "event"` (default) places each item at that event date, which
is when the news could first move the price. `dating = "filing"` uses
the filing date and misses items whose filing arrived after the window
closed. Items without an event date fall back to the filing date when
`file_date` is a column of `filings`.

Windows count calendar days, or trading days when `calendar` is given.
Dates that are not trading days then move to the next trading day, as in
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md).

## Which items count

Items whose `driver` in `items` is one of `drivers`. When the focal
events are themselves 8-K items, give `filing` so that the items of the
focal event's own filing are not counted as confounds.

## References

Bochkay, K., Chychyla, R., Joffre, A., & Krupa, J. (2026). Capturing
firm economic events. *Management Science*.
[doi:10.1287/mnsc.2024.06088](https://doi.org/10.1287/mnsc.2024.06088)

## See also

Other form 8-K:
[`es_8k_items`](https://mikenguyen13.github.io/eventstudyfin/reference/es_8k_items.md),
[`es_event_count()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_event_count.md)

## Examples

``` r
filings <- data.frame(
  firm = c("A", "A", "B"),
  report_date = as.Date(c("2021-03-01", "2021-03-01", "2021-03-02")),
  file_date = as.Date(c("2021-03-04", "2021-03-04", "2021-03-02")),
  item = c("5.02", "9.01", "1.01")
)
events <- data.frame(firm = c("A", "B", "C"), event_date = as.Date("2021-03-02"))
es_confound_screen(events, filings)
#> # A tibble: 3 × 4
#>   firm  event_date confound_n confound_items
#>   <chr> <date>          <int> <chr>         
#> 1 A     2021-03-02          1 5.02          
#> 2 B     2021-03-02          1 1.01          
#> 3 C     2021-03-02          0 NA            
es_confound_screen(events, filings, dating = "filing")
#> # A tibble: 3 × 4
#>   firm  event_date confound_n confound_items
#>   <chr> <date>          <int> <chr>         
#> 1 A     2021-03-02          0 NA            
#> 2 B     2021-03-02          1 1.01          
#> 3 C     2021-03-02          0 NA            
```
