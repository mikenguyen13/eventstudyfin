# Daily adjusted prices and returns from a Vietnamese price table

Reads the `prices` table of a backend and returns `firm`, `date`,
`adj_close` (close times the adjustment factor) and the simple return
`ret`, computed as in
[`es_source_vn()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_vn.md).
Use it to build stock universes, market capitalisation and inputs for
[`es_build_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_build_factors.md).

## Usage

``` r
vn_prices(backend, columns = vn_columns(), indices = FALSE)
```

## Arguments

- backend:

  A backend from
  [`vn_files()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_backends.md),
  [`vn_s3()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_backends.md)
  or
  [`vn_datacore()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_backends.md).

- columns:

  Column mapping from
  [`vn_columns()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_columns.md).

- indices:

  Keep index symbols
  ([`vn_index_symbols()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_index_symbols.md))?

## Value

A tibble.

## See also

Other data sources:
[`es_build_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_build_factors.md),
[`es_cache_dir()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cache_dir.md),
[`es_convert_currency()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_convert_currency.md),
[`es_events_earnings`](https://mikenguyen13.github.io/eventstudyfin/reference/es_events_earnings.md),
[`es_french_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_french_factors.md),
[`es_lag_returns()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_lag_returns.md),
[`es_market_return()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_market_return.md),
[`es_rf_from_yield()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_rf_from_yield.md),
[`es_source_crsp()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_crsp.md),
[`es_source_vn()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_vn.md),
[`es_source_yahoo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_yahoo.md),
[`es_spread_changes()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_spread_changes.md),
[`vn_backends`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_backends.md),
[`vn_columns()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_columns.md),
[`vn_example_files()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_example_files.md),
[`vn_index_symbols()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_index_symbols.md),
[`vn_limit_hits()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_limit_hits.md)

## Examples

``` r
head(vn_prices(vn_files(vn_example_files())))
#> # A tibble: 6 × 4
#>   firm  date       adj_close      ret
#>   <chr> <date>         <dbl>    <dbl>
#> 1 S01   2021-01-05      20.0 -0.0199 
#> 2 S01   2021-01-06      19.1 -0.0441 
#> 3 S01   2021-01-07      19.7  0.0351 
#> 4 S01   2021-01-08      19.8  0.00329
#> 5 S01   2021-01-11      19.4 -0.0197 
#> 6 S01   2021-01-12      19.4  0.00129
```
