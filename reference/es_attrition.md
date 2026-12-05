# Sample attrition table

Counts how many events each screen removed, in the order the rules run,
for the "sample construction" table most papers report: events in the
input, each drop reason (firm not found, non-trading date, overlap,
insufficient estimation data, thin trading, missing event-window
returns, model could not be fitted), and the final sample.

## Usage

``` r
es_attrition(x)
```

## Arguments

- x:

  An `es_data`, `es_fit`, `event_study` or `es_compare` object.

## Value

A tibble with `step`, `n_dropped` and `n_remaining`.

## See also

Other reporting:
[`es_advise()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_advise.md),
[`es_compare()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_compare.md),
[`es_export()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_export.md),
[`es_report()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_report.md),
[`es_table()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_table.md),
[`es_windows()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_windows.md)

## Examples

``` r
d <- es_data(sim_returns, sim_events, market = "mkt", max_zero_returns = 0.01)
es_attrition(d)
#> # A tibble: 2 × 3
#>   step            n_dropped n_remaining
#>   <chr>               <int>       <int>
#> 1 Events in input        NA          40
#> 2 Final sample           NA          40
```
