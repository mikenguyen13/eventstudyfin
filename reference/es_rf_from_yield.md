# Risk-free rate from a bond yield

Converts an annual yield, such as a one-year government bond or treasury
bill yield, to the per-period risk-free rate that excess returns need:
\\(1 + y)^{1/n} - 1\\ for an annually compounded yield, or \\y / n\\ for
a simple (money-market) yield, with \\n\\ periods per year. With
`dates`, the latest yield on or before each date is used, so holidays
and missing quotes leave no gaps.

## Usage

``` r
es_rf_from_yield(
  yields,
  date = "date",
  yield = "yield",
  periods = 252,
  compounding = c("annual", "simple"),
  percent = FALSE,
  dates = NULL
)
```

## Arguments

- yields:

  Data frame with a date column and a yield column.

- date, yield:

  Column names.

- periods:

  Periods per year: 252 trading days (default), about 250 for markets
  with more holidays such as Vietnam, 12 for monthly returns.

- compounding:

  `"annual"` (default) or `"simple"`.

- percent:

  Are yields in percent (`5` for 5%)? Default `FALSE`, decimals.

- dates:

  Optional dates to return the rate on, e.g. the trading days of the
  return data.

## Value

A tibble with `date` and `rf`, for `market_data` or `factors` with
`rf = "rf"` in
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md),
or the `rf` argument of
[`es_build_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_build_factors.md).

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
[`es_lag_returns()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_lag_returns.md),
[`es_market_return()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_market_return.md),
[`es_read()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_read.md),
[`es_source_crsp()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_crsp.md),
[`es_source_files()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_files.md),
[`es_source_prices()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_prices.md),
[`es_source_tables()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_tables.md),
[`es_source_yahoo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_yahoo.md),
[`es_spread_changes()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_spread_changes.md)

## Examples

``` r
y <- data.frame(date = as.Date(c("2024-01-02", "2024-01-05")), yield = c(0.05, 0.051))
es_rf_from_yield(y)
#> # A tibble: 2 × 2
#>   date             rf
#>   <date>        <dbl>
#> 1 2024-01-02 0.000194
#> 2 2024-01-05 0.000197
es_rf_from_yield(y, dates = as.Date("2024-01-02") + 0:4)
#> # A tibble: 5 × 2
#>   date             rf
#>   <date>        <dbl>
#> 1 2024-01-02 0.000194
#> 2 2024-01-03 0.000194
#> 3 2024-01-04 0.000194
#> 4 2024-01-05 0.000197
#> 5 2024-01-06 0.000197
```
