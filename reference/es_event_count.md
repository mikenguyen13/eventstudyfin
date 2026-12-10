# Count event-driven and disclosure-driven Form 8-K items

`es_event_count()` turns a Form 8-K filing index into the trailing
counts of Bochkay, Chychyla, Joffre and Krupa (2026): for each firm and
quarter, the number of event-driven items and of disclosure-driven items
the firm filed over the last four quarters. A rule ties each
event-driven item to an event, such as a material agreement, an
impairment or the departure of an officer, so the count measures how
much the firm's economics changed. Bochkay et al. call it Event8K and
use it to separate disclosure choices from the changes in the firm that
drive them. Disclosure-driven items (2.02, 7.01, 8.01) are largely filed
at the firm's discretion. Item 9.01 only carries exhibits and is not
counted.

## Usage

``` r
es_event_count(
  filings,
  firm = "firm",
  date = "file_date",
  item = "item",
  quarters = 4L,
  lag = 0L,
  panel = NULL,
  period = "period_end",
  filing = NULL,
  start = NULL,
  end = NULL,
  items = eventstudyfin::es_8k_items
)
```

## Arguments

- filings:

  Data frame with one row per item of a Form 8-K filing.

- firm, date, item:

  Column names in `filings` of the firm identifier, the date that places
  an item in a quarter (the filing date, as in Bochkay et al.) and the
  item code.

- quarters:

  Number of quarters in the window.

- lag:

  Number of quarters between the end of the window and the end of the
  period.

- panel:

  Optional data frame of the firm-periods to count for, such as a
  Compustat firm-quarter panel, with the `firm` column and a period end
  date. Its columns are kept. By default, every calendar quarter from
  each firm's first item to its last.

- period:

  Column of `panel` with the period end date.

- filing:

  Optional column of `filings` with a filing identifier, such as the
  accession number.

- start, end:

  First and last date the index covers. Default: the first day of the
  month of the earliest date and the last day of the month of the latest
  date in `filings`.

- items:

  Item classification: a data frame with columns `item` and `driver`,
  where `"Event-driven"` and `"Disclosure-driven"` rows are counted.
  Defaults to
  [es_8k_items](https://mikenguyen13.github.io/eventstudyfin/reference/es_8k_items.md).
  Edit a copy to change the coding, for example to move Item 8.01 into
  the event-driven group.

## Value

A tibble with the firm column, `period_end` (or the columns of `panel`),
`event_items` (Event8K) and `disclosure_items`.

## Timing

The count for a period ending on date \\e\\ covers items dated after
\\e\\ minus \\3(q + l)\\ months and up to \\e\\ minus \\3l\\ months,
where \\q\\ is `quarters` and \\l\\ is `lag`. With the defaults it is
the twelve months that end with the quarter, the quarter's own filings
included. Set `lag = 1` when the count must be known before the quarter
begins, for example as a control for an outcome measured during the
quarter. Fiscal quarters work the same way: pass them as `panel`.

Counts are `NA` when the window reaches outside the span the index
covers (`start` to `end`), so a short index does not pass for a quiet
firm.

## Preparing the index

One row per item of each filing, as in the item list of the EDGAR filing
header. Item codes may be strings (`"2.02"`, `"Item 2.02"`) or numbers
(`2.02`). Codes not in `items`, such as the numbered items of filings
before 23 August 2004, are ignored with a warning. Decide before
counting whether amendments (8-K/A) should count, and drop them if not.
With `filing`, an item listed twice in one filing counts once.

## References

Bochkay, K., Chychyla, R., Joffre, A., & Krupa, J. (2026). Capturing
firm economic events. *Management Science*.
[doi:10.1287/mnsc.2024.06088](https://doi.org/10.1287/mnsc.2024.06088)

## See also

Other form 8-K:
[`es_8k_items`](https://mikenguyen13.github.io/eventstudyfin/reference/es_8k_items.md),
[`es_confound_screen()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_confound_screen.md)

## Examples

``` r
filings <- data.frame(
  firm = c("A", "A", "A", "A", "B", "B"),
  file_date = as.Date(c(
    "2019-02-04", "2019-05-02", "2019-05-02", "2019-11-20", "2019-08-01", "2020-03-02"
  )),
  item = c("5.02", "2.02", "9.01", "1.01", "8.01", "2.05")
)
# The index starts in 2019, so windows that begin earlier are NA
es_event_count(filings)
#> # A tibble: 7 × 4
#>   firm  period_end event_items disclosure_items
#>   <chr> <date>           <int>            <int>
#> 1 A     2019-03-31          NA               NA
#> 2 A     2019-06-30          NA               NA
#> 3 A     2019-09-30          NA               NA
#> 4 A     2019-12-31          NA               NA
#> 5 B     2019-09-30          NA               NA
#> 6 B     2019-12-31          NA               NA
#> 7 B     2020-03-31           1                1
# An index that covers 2018 onwards
es_event_count(filings, start = as.Date("2018-01-01"))
#> # A tibble: 7 × 4
#>   firm  period_end event_items disclosure_items
#>   <chr> <date>           <int>            <int>
#> 1 A     2019-03-31           1                0
#> 2 A     2019-06-30           1                1
#> 3 A     2019-09-30           1                1
#> 4 A     2019-12-31           2                1
#> 5 B     2019-09-30           0                1
#> 6 B     2019-12-31           0                1
#> 7 B     2020-03-31           1                1

# Known before each quarter begins, for a Compustat-style panel
panel <- data.frame(firm = c("A", "B"), period_end = as.Date(c("2020-03-31", "2020-06-30")))
es_event_count(filings, panel = panel, lag = 1, start = as.Date("2018-01-01"))
#> # A tibble: 2 × 4
#>   firm  period_end event_items disclosure_items
#>   <chr> <date>           <int>            <int>
#> 1 A     2020-03-31           2                1
#> 2 B     2020-06-30           1                1
```
