# Lagged and leading returns for markets that close at different times

Adds, for each column, the return of its previous (`k = 1`) or next
(`k = -1`) trading session as a new column, so models can use it as a
regressor. Each column is shifted over its own non-missing dates, so a
world index closed on a local trading day still gives the right previous
session. Apply it to the date-level data (`market_data`) before
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md),
then name the new columns as factor roles.

## Usage

``` r
es_lag_returns(data, cols, k = 1, date = "date")
```

## Arguments

- data:

  Date-level data frame, e.g. the `market_data` of
  [`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md).

- cols:

  Columns to shift.

- k:

  Sessions to shift: positive for lags, negative for leads; several
  values add several columns.

- date:

  Date column.

## Value

`data` with columns `<col>_lag<k>` and `<col>_lead<k>`.

## References

Dimson, E. (1979). Risk measurement when shares are subject to
infrequent trading. *Journal of Financial Economics*, 7(2), 197-226.

## See also

Other data sources:
[`es_aqr_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aqr_factors.md),
[`es_build_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_build_factors.md),
[`es_cache_dir()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cache_dir.md),
[`es_columns()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_columns.md),
[`es_convert_currency()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_convert_currency.md),
[`es_cz_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cz_factors.md),
[`es_edgar_filings()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_edgar_filings.md),
[`es_event_types()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_event_types.md),
[`es_events_earnings`](https://mikenguyen13.github.io/eventstudyfin/reference/es_events_earnings.md),
[`es_example_files()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_example_files.md),
[`es_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_factors.md),
[`es_french_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_french_factors.md),
[`es_jkp_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_jkp_factors.md),
[`es_market_return()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_market_return.md),
[`es_read()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_read.md),
[`es_rf_from_yield()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_rf_from_yield.md),
[`es_source_crsp()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_crsp.md),
[`es_source_files()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_files.md),
[`es_source_prices()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_prices.md),
[`es_source_tables()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_tables.md),
[`es_source_yahoo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_yahoo.md),
[`es_spread_changes()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_spread_changes.md)

## Examples

``` r
md <- data.frame(date = as.Date("2024-01-01") + 0:4, world = c(0.01, NA, 0.02, -0.01, 0.00))
es_lag_returns(md, "world", k = c(1, -1))
#>         date world world_lag1 world_lead1
#> 1 2024-01-01  0.01         NA        0.02
#> 2 2024-01-02    NA       0.01        0.02
#> 3 2024-01-03  0.02       0.01       -0.01
#> 4 2024-01-04 -0.01       0.02        0.00
#> 5 2024-01-05  0.00      -0.01          NA
```
